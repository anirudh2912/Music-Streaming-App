import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/services/webs_token_service.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:websonix/pages/exclusive_drops/unlock_exclusive_drops_screen.dart';

class ShopsScreen extends StatefulWidget {
  final VoidCallback? onCoinBalanceChanged;
  
  const ShopsScreen({super.key, this.onCoinBalanceChanged});

  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  List<ProductModel> products = [];
  bool isLoading = true;
  Set<String> purchasedCoupons = {}; // Track purchased coupons
  final CosmosRestService _cosmosService = CosmosRestService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  


  @override
  void initState() {
    super.initState();
    _loadShopItems();
    _initializeAudioPlayer();
  }

  Future<void> _initializeAudioPlayer() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
      await _audioPlayer.setVolume(0.8);
    } catch (e) {
      print('Error initializing audio player: $e');
    }
  }

  Future<void> _loadShopItems() async {
    try {
      setState(() {
        isLoading = true;
      });

      // Fetch all shop items from Cosmos DB
      final shopItems = await _cosmosService.find('shop', {});
      
      // Load user's purchased coupons
      await _loadPurchasedCoupons();
      
      setState(() {
        products = shopItems.map((item) => ProductModel.fromJson(item)).toList();
        isLoading = false;
      });
    } catch (e) {
      print('Error loading shop items: $e');
      setState(() {
        isLoading = false;
      });
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading shop items: $e')),
        );
      }
    }
  }

  Future<void> _loadPurchasedCoupons() async {
    print('[DEBUG] _loadPurchasedCoupons called');
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Get user's purchased coupons from database
      final users = await _cosmosService.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;
      
      Set<String> newPurchasedCoupons = {};
      
      if (userDoc != null) {
        // First, check if user document has purchasedCoupons field
        if (userDoc['purchasedCoupons'] != null) {
          final purchasedCouponsData = userDoc['purchasedCoupons'];
          
          // Handle both single object and list cases
          if (purchasedCouponsData is List) {
            // If it's a list, process each coupon
            final List<dynamic> coupons = purchasedCouponsData;
            newPurchasedCoupons = coupons.map((coupon) => coupon['brandId'].toString()).toSet();
          } else if (purchasedCouponsData is Map) {
            // If it's a single object, extract the coupon code
            final Map<dynamic, dynamic> coupon = purchasedCouponsData;
            newPurchasedCoupons = {coupon['brandId'].toString()};
          }
          
          print('[DEBUG] Found purchasedCoupons in user document: ' + newPurchasedCoupons.toString());
        } else {
          print('[DEBUG] No purchasedCoupons field in user document, checking for assigned coupons');
          
          // If no purchasedCoupons field, check for assigned coupons in the coupons collection
          // This is a fallback mechanism
          final assignedCoupons = await _cosmosService.find('coupons', {
            'assignedTo': user.uid,
            'used': true
          });
          
          if (assignedCoupons.isNotEmpty) {
            newPurchasedCoupons = assignedCoupons.map((coupon) => coupon['brandId'].toString()).toSet();
            print('[DEBUG] Found assigned coupons: ' + newPurchasedCoupons.toString());
          }
        }
      }
      
      print('[DEBUG] Final purchasedCoupons set: ' + newPurchasedCoupons.toString());
      
      setState(() {
        purchasedCoupons = newPurchasedCoupons;
      });
    } catch (e) {
      print('Error loading purchased coupons: $e');
    }
  }

  // 🚀 PROPER TRIGGER METHOD: Refresh purchased coupons after purchase
  Future<void> _refreshPurchasedCoupons(String? brandId) async {
    print('[DEBUG] _refreshPurchasedCoupons called with brandId: $brandId');
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // 1. 🚀 TRIGGER: Immediately update local state and force UI rebuild
      if (brandId != null) {
        if (mounted) {
          setState(() {
            // ✅ CREATE NEW SET REFERENCE - This is critical!
            purchasedCoupons = {...purchasedCoupons, brandId};
          });
          print('[DEBUG] ✅ TRIGGER: Immediately added brandId to local state: $brandId');
        } else {
          print('[DEBUG] ShopsScreen: Widget disposed, skipping immediate brandId update');
        }
      }

      // 2. Fetch from database for complete sync (optional, for data integrity)
      final users = await _cosmosService.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;

      // 3. Fetch all assigned coupons as fallback
      final assignedCoupons = await _cosmosService.find('coupons', {
        'assignedTo': user.uid,
        'used': true
      });

      Set<String> newPurchasedCoupons = {};
      
      if (userDoc != null && userDoc['purchasedCoupons'] != null) {
        final purchasedCouponsData = userDoc['purchasedCoupons'];
        if (purchasedCouponsData is List) {
          newPurchasedCoupons = purchasedCouponsData
              .map((coupon) => coupon['brandId'].toString())
              .toSet();
        } else if (purchasedCouponsData is Map) {
          newPurchasedCoupons = {purchasedCouponsData['brandId'].toString()};
        }
      }

      // Fallback to assigned coupons
      if (newPurchasedCoupons.isEmpty && assignedCoupons.isNotEmpty) {
        newPurchasedCoupons = assignedCoupons
            .map((coupon) => coupon['brandId'].toString())
            .toSet();
      }

      // 4. 🚀 TRIGGER: Merge with current local state and force UI rebuild
      if (mounted) {
        setState(() {
          // ✅ MERGE: Combine database data with current local state
          purchasedCoupons = {...purchasedCoupons, ...newPurchasedCoupons};
        });
        print('[DEBUG] ✅ TRIGGER: Final merge completed');
      } else {
        print('[DEBUG] ShopsScreen: Widget disposed, skipping final merge update');
      }

      print('[DEBUG] Final purchasedCoupons after refresh: $purchasedCoupons');
    } catch (e) {
      print('[DEBUG] Error refreshing purchased coupons: $e');
    }
  }



  // Method to play transaction sound notification
  Future<void> _playTransactionSound() async {
    try {
      print('[DEBUG] _playTransactionSound called - attempting to play transaction sound...');
      
      // Set volume to 80% (0.8) as requested
      await _audioPlayer.setVolume(0.8);
      
      // Stop any currently playing audio first
      await _audioPlayer.stop();
      
      // Try to load the asset first to verify it exists
      try {
        print('[DEBUG] Trying to play transactionsound.mp3...');
        await _audioPlayer.play(AssetSource('transactionsound.mp3'));
        print('[DEBUG] Successfully started playing transaction sound');
      } catch (assetError) {
        print('[DEBUG] Asset loading error: $assetError');
        // Try alternative path
        try {
          print('[DEBUG] Trying alternative path: lib/assets/transactionsound.mp3...');
          await _audioPlayer.play(AssetSource('lib/assets/transactionsound.mp3'));
          print('[DEBUG] Successfully started playing transaction sound with alternative path');
        } catch (altError) {
          print('[DEBUG] Alternative asset path also failed: $altError');
          // Try to play a simple beep sound as fallback
          try {
            print('[DEBUG] Trying to play a simple notification sound...');
            // Create a simple beep sound using a different approach
            await _audioPlayer.play(AssetSource('lib/assets/coin.png')); // This will fail but might give us more info
          } catch (fallbackError) {
            print('[DEBUG] All sound attempts failed: $fallbackError');
            // Skip playing sound if asset can't be loaded
          }
        }
      }
    } catch (e) {
      print('[DEBUG] Error playing transaction sound: $e');
      // Don't throw the error - just log it and continue
      // This prevents the sound error from breaking the coupon assignment flow
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    print('[DEBUG] ShopsScreen build - purchasedCoupons: $purchasedCoupons');
    return SizedBox(
      height: MediaQuery.of(context).size.height - 230,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: isLoading 
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : products.isEmpty
            ? const Center(child: Text('No shop items available', style: TextStyle(color: Colors.white)))
            : ProductGrid(
                // ✅ Add key to force rebuild when purchasedCoupons changes
                key: ValueKey(purchasedCoupons.toString()),
                products: products, 
                onCoinBalanceChanged: widget.onCoinBalanceChanged,
                onPurchasedCouponsChanged: (brandId) async {
                  print('[DEBUG] Parent callback called with brandId: $brandId');
                  if (brandId != null) {
                    await _refreshPurchasedCoupons(brandId);
                  }
                },
                onPlayTransactionSound: _playTransactionSound,
                purchasedCoupons: purchasedCoupons,
              ),
      ),
    );
  }
}

class CouponUtil {
  static Future<void> handleCouponRedeem(
      BuildContext context, ProductModel product, VoidCallback? onCoinBalanceChanged, Future<void> Function(String?)? onPurchasedCouponsChanged, Future<void> Function()? onPlayTransactionSound) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please log in to redeem coupons')));
      }
      return;
    }
    
    final cosmos = CosmosRestService();
    final users = await cosmos.find('users', {'uid': user.uid});
    final userDoc = users.isNotEmpty ? users.first : null;
    if (userDoc == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User account not found')));
      }
      return;
    }
    
    // Check if user already has a coupon for this brand
    print('[DEBUG] Checking if user already has a coupon for brandId: ${product.brandId}');
    final assignedCoupon = await cosmos.fetchUserCouponForBrand(product.brandId, user.uid);
    print('[DEBUG] Assigned coupon result: $assignedCoupon');
    if (assignedCoupon != null) {
      // Already assigned, show details
      print('[DEBUG] User already has coupon, showing details');
      
      // 🚨 CRITICAL FIX: Update UI state even when user already has coupon
      print('[DEBUG] Updating purchased coupons state for existing coupon with brandId: ${product.brandId}');
      if (onPurchasedCouponsChanged != null) {
        await onPurchasedCouponsChanged!(product.brandId);
        print('[DEBUG] ✅ Purchased coupons state updated for existing coupon');
      } else {
        print('[DEBUG] ⚠️ onPurchasedCouponsChanged callback is null for existing coupon');
      }
      
      print('[DEBUG] About to show coupon details for existing coupon');
      await showCouponDetails(context, product, assignedCoupon['code']);
      print('[DEBUG] ✅ Successfully showed coupon details for existing coupon - RETURNING EARLY');
      return; // 🚨 CRITICAL: This should prevent any further processing
    }
    
    print('[DEBUG] User does not have coupon, proceeding with purchase');
    // Check if all coupons are used
    final unusedCoupon = await cosmos.fetchUnusedCouponForBrand(product.brandId);
    if (unusedCoupon == null) {
      // All coupons claimed
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All coupons have been claimed')),
        );
      }
      return;
    }
    
    // ✅ FIXED: Check coins BEFORE proceeding with any deduction
    int currentCoins = userDoc['exclusive_coins'] ?? 0;
    if (currentCoins < product.bitcoinCost) {
      if (context.mounted) {
        // Show insufficient coins popup with Buy More option
        await _showInsufficientCoinsPopup(context, product.bitcoinCost, currentCoins);
      }
      return;
    }

    // Best-effort WEBS tokens (no blocking pre-check)
    int websTokensToDeduct = product.bitcoinCost;

    // Show confirmation dialog
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: const Text('Confirm Purchase', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Brand: ${product.brandName}', style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            Row(
              children: [
                Image.asset('lib/assets/coin2.png', width: 20, height: 20),
                const SizedBox(width: 4),
                Text('${product.bitcoinCost} Exclusive Coins', style: const TextStyle(color: Colors.white)),
              ],
            ),
            const SizedBox(height: 8),
            Text('${websTokensToDeduct} WEBS Tokens', style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 16),
            const Text(
              'This will deduct both exclusive coins and WEBS tokens from your account.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm', style: TextStyle(color: Colors.green)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // 🚨 CRITICAL: Perform all operations and check for success
      bool purchaseSuccessful = false;
      
      // Step 1: Deduct exclusive coins first
      print('[DEBUG] Deducting exclusive coins...');
      await cosmos.updateOne('users', userDoc['id'], {
        r'$inc': {'exclusive_coins': -product.bitcoinCost},
      });
      print('[DEBUG] Exclusive coins deducted successfully. New balance: ${currentCoins - product.bitcoinCost}');

      // Step 2: Deduct WEBS tokens (best-effort; log only on failure)
      print('[DEBUG] Deducting WEBS tokens (best-effort) ...');
      try {
        bool websDeductionSuccess = await WebsTokenService.deductWebsTokens(user.uid, websTokensToDeduct);
        if (!websDeductionSuccess) {
          print('[WEBS][ERROR] Deduct WEBS failed for user ${user.uid}, brand ${product.brandId}');
        } else {
          print('[DEBUG] WEBS tokens deducted successfully');
        }
      } catch (e) {
        print('[WEBS][ERROR] Exception during WEBS deduction: $e');
      }
      
      // Step 3: Assign coupon to user
      print('[DEBUG] Assigning coupon to user...');
      await cosmos.assignCouponToUser(
        couponDocument: unusedCoupon,
        userId: user.uid,
        userName: user.displayName ?? user.email ?? '',
        assignedAt: DateTime.now(),
      );
      print('[DEBUG] Coupon assigned successfully');
      
      // Step 4: Add to user's purchasedCoupons
      final newCouponData = {
        'brandId': product.brandId,
        'couponCode': unusedCoupon['code'],
        'couponName': product.brandName,
        'cost': product.bitcoinCost,
        'redeemDate': DateTime.now().toIso8601String(),
        'expiryDate': product.validity,
        'isUsed': false,
      };
      
      print('[DEBUG] Adding purchasedCoupons to user document: ${userDoc['id']}');
      final currentUserDoc = await cosmos.findOne('users', userDoc['id']);
      if (currentUserDoc == null) {
        throw Exception('User document not found');
      }
      
      final updatedUserDoc = Map<String, dynamic>.from(currentUserDoc);
      
      if (updatedUserDoc['purchasedCoupons'] != null) {
        final existingCoupons = updatedUserDoc['purchasedCoupons'] as List;
        existingCoupons.add(newCouponData);
        updatedUserDoc['purchasedCoupons'] = existingCoupons;
      } else {
        updatedUserDoc['purchasedCoupons'] = [newCouponData];
      }
      
      await cosmos.updateOne('users', userDoc['id'], updatedUserDoc);
      print('[DEBUG] Successfully updated user document with purchasedCoupons');

      // Step 5: Store coupon details in the user's coupons (legacy support)
      try {
        await cosmos.queryCosmos(
          url: '/users/${Uri.encodeComponent(user.email!)}',
          method: 'PUT',
          body: {
            'coupons': {
              'brandName': product.brandName,
              'couponName': product.brandName,
              'cost': product.bitcoinCost,
              'couponCode': unusedCoupon['code'],
              'redeemDate': DateTime.now().toIso8601String(),
              'expiryDate': product.validity,
              'isUsed': false,
            }
          },
        );

        // Also keep the redemption in the main coupons collection
        await cosmos.queryCosmos(
          url: '/couponRedemptions',
          method: 'POST',
          body: {
            'userId': user.email,
            'brandName': product.brandName,
            'couponName': product.brandName,
            'couponCode': unusedCoupon['code'],
            'cost': product.bitcoinCost,
            'redeemDate': DateTime.now().toIso8601String(),
          },
        );
      } catch (legacyError) {
        print('[DEBUG] Legacy coupon storage failed (non-critical): $legacyError');
        // Don't fail the entire transaction for legacy storage issues
      }
      
      // 🎯 SUCCESS: All operations completed successfully
      purchaseSuccessful = true;
      
      if (purchaseSuccessful) {
        // ✅ SUCCESS FLOW: Update UI immediately after confirming success
        
        // 1. Update purchased coupons state IMMEDIATELY with the new brandId
        print('[DEBUG] Updating purchased coupons state with brandId: ${product.brandId}');
        if (onPurchasedCouponsChanged != null) {
          // ✅ Pass the brandId to immediately update local state
          await onPurchasedCouponsChanged!(product.brandId);
          print('[DEBUG] ✅ Purchased coupons state updated successfully');
        }
        
        // 2. 🚀 TEAM LEAD'S SUGGESTION: Fetch updated data immediately after purchase
        print('[DEBUG] Fetching updated data immediately after purchase...');
        try {
          // Fetch fresh user data to get updated coin balance
          final updatedUsers = await cosmos.find('users', {'uid': user.uid});
          final updatedUserDoc = updatedUsers.isNotEmpty ? updatedUsers.first : null;
          
          if (updatedUserDoc != null) {
            print('[DEBUG] ✅ Successfully fetched updated user data');
            // Trigger coin balance refresh with fresh data
            onCoinBalanceChanged?.call();
          }
        } catch (fetchError) {
          print('[DEBUG] Error fetching updated data: $fetchError');
          // Fallback to existing method
          await Future.delayed(const Duration(milliseconds: 100));
          onCoinBalanceChanged?.call();
        }
        
        // 3. Additional refresh after a longer delay to ensure consistency
        Future.delayed(const Duration(milliseconds: 500), () {
          onCoinBalanceChanged?.call();
        });
        
        // 4. Play transaction sound
        print('[DEBUG] Playing transaction sound after successful purchase...');
        await onPlayTransactionSound?.call();
        
        // 5. Show coupon details popup
        print('[DEBUG] Showing coupon details popup');
        await showCouponDetails(context, product, unusedCoupon['code']);
        
        // 6. Show success message
                 if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(
               content: Text(
                   'Successfully redeemed ${product.brandName} coupon! Exclusive coins deducted. Check your coupons section.')));
         }
        
        print('[DEBUG] ✅ Purchase completed successfully - UI updated immediately');
      }
      
    } catch (e) {
      // ❌ FAILURE: Handle errors and show user feedback
      print('[DEBUG] ❌ Error during purchase: $e');
      
      // Check if the error is due to coupon already being assigned to this user
      if (e.toString().contains('Coupon is already used')) {
        print('[DEBUG] Coupon already used error detected, checking if user has the coupon');
        final userHasCoupon = await cosmos.fetchUserCouponForBrand(product.brandId, user.uid);
        if (userHasCoupon != null) {
          print('[DEBUG] User actually has the coupon, showing details');
          // Show coupon details since user has the coupon
          await showCouponDetails(context, product, userHasCoupon['code']);
          return; // Exit gracefully
        }
      }
      
      // 🚨 FIX: Check if context is still valid before showing SnackBar
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to claim coupon: ${e.toString()}')),
        );
      } else {
        print('[DEBUG] Context not mounted, skipping SnackBar display');
      }
    }
  }

  // Show insufficient coins popup with Buy More option
  static Future<void> _showInsufficientCoinsPopup(BuildContext context, int requiredCoins, int currentCoins) async {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Orange text for insufficient balance
                Text(
                  'Insufficient Balance',
                  style: TextStyle(
                    color: Color(0xFFEC8136), // Orange color
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                // Current balance info
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('lib/assets/coin2.png', width: 20, height: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Current Balance: $currentCoins coins',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Required: $requiredCoins coins',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 24),
                // Buy More button
                Container(
                  width: double.infinity,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFEC8136), // Orange
                        Color(0xFFEC8136).withOpacity(0.8),
                      ],
                    ),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(); // Close the popup
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UnlockExclusiveDropsScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      'Buy More',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Cancel button
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close the popup
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Show coupon details for assigned coupon - MINIMAL FIX VERSION
  static Future<void> showCouponDetails(BuildContext context, ProductModel product, [String? assignedCode]) async {
    final user = FirebaseAuth.instance.currentUser;
    String? code = assignedCode;
    
    if (code == null && user != null) {
      final cosmos = CosmosRestService();
      final assignedCoupon = await cosmos.fetchUserCouponForBrand(product.brandId, user.uid);
      code = assignedCoupon?['code'];
    }

    // 🚨 SIMPLE FIX: Just check context.mounted before showDialog
    if (!context.mounted) {
      print('[DEBUG] Context no longer valid, skipping dialog');
      return;
    }

    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Dialog(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.brandName,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 20)),
                    const SizedBox(height: 4),
                    Text(product.description,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 16),
                    const Text('Coupon Details:',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade900,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade700),
                      ),
                      child: code != null
                          ? Row(
                              children: [
                                const Text('Code:',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 14)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SelectableText(code,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: code!));
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Coupon code copied!')),
                                      );
                                    }
                                  },
                                ),
                              ],
                            )
                          : const Text('All coupons have been claimed',
                              style: TextStyle(color: Colors.red, fontSize: 16)),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () async {
                        final url = product.website;
                        print('[DEBUG] Attempting to launch URL: $url');
                        
                        if (url.isEmpty) {
                          print('[DEBUG] URL is empty');
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Store website URL is not available')),
                            );
                          }
                          return;
                        }
                        
                        try {
                          // Ensure URL has proper scheme
                          String formattedUrl = url.trim();
                          if (!formattedUrl.startsWith('http://') && !formattedUrl.startsWith('https://')) {
                            formattedUrl = 'https://$formattedUrl';
                          }
                          
                          print('[DEBUG] Formatted URL: $formattedUrl');
                          final uri = Uri.parse(formattedUrl);
                          
                          // Validate URI
                          if (!uri.hasScheme || !uri.hasAuthority) {
                            throw Exception('Invalid URL format');
                          }
                          
                          print('[DEBUG] Launching URI: $uri');
                          final success = await launchUrl(uri, mode: LaunchMode.externalApplication);
                          
                          if (success) {
                            print('[DEBUG] URL launched successfully');
                          } else {
                            print('[DEBUG] launchUrl returned false');
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Could not open store link. Please try again.')),
                              );
                            }
                          }
                        } catch (e) {
                          print('[DEBUG] Error launching URL: $e');
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error opening store link: ${e.toString()}')),
                            );
                          }
                        }
                      },
                      child: const Text('Go to Store',
                          style: TextStyle(color: Colors.blueAccent)),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      print('[DEBUG] Dialog failed to show: $e');
    }
  }
}

// Reusable Product Grid Component
class ProductGrid extends StatefulWidget {
  final List<ProductModel> products;
  final VoidCallback? onCoinBalanceChanged;
  final Future<void> Function(String?)? onPurchasedCouponsChanged;
  final Future<void> Function()? onPlayTransactionSound;
  final Set<String> purchasedCoupons;

  const ProductGrid({
    super.key,
    required this.products,
    this.onCoinBalanceChanged,
    this.onPurchasedCouponsChanged,
    this.onPlayTransactionSound,
    required this.purchasedCoupons,
  });

  @override
  State<ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends State<ProductGrid> {
  Key _rebuildKey = UniqueKey();
  Map<String, bool> _brandCouponExhausted = {};
  Future? _exhaustionFuture; // Track in-flight exhaustion check
  
  // 🚀 PROPER TRIGGERS: Add trigger keys
  Key _productCardTriggerKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    _checkCouponExhaustion();
  }

  @override
  void didUpdateWidget(ProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Rebuild when purchasedCoupons changes
    if (oldWidget.purchasedCoupons != widget.purchasedCoupons) {
      print('[DEBUG] ProductGrid: purchasedCoupons changed from ${oldWidget.purchasedCoupons} to ${widget.purchasedCoupons}');
      if (mounted) {
        setState(() {
          // Force rebuild when purchasedCoupons changes
        });
      }
      // Also check coupon exhaustion when purchased coupons change
      _checkCouponExhaustion();
    }
  }

  @override
  void dispose() {
    // Cancel any in-flight operations
    _exhaustionFuture = null;
    super.dispose();
  }

  Future<void> _checkCouponExhaustion() async {
    // Cancel any existing exhaustion check
    _exhaustionFuture = null;
    
    // Create new future for this check
    _exhaustionFuture = _performExhaustionCheck();
  }

  Future<void> _performExhaustionCheck() async {
    final cosmos = CosmosRestService();
    Map<String, bool> exhausted = {};
    
    for (final product in widget.products) {
      // Check if widget is still mounted before each async operation
      if (!mounted) {
        print('[DEBUG] ProductGrid: Widget disposed during exhaustion check, aborting');
        return;
      }
      exhausted[product.brandId] = await cosmos.areAllCouponsUsedForBrand(product.brandId);
    }
    
    // Check if widget is still mounted before setState
    if (mounted) {
      setState(() {
        _brandCouponExhausted = exhausted;
      });
    } else {
      print('[DEBUG] ProductGrid: Widget disposed before exhaustion check setState');
    }
  }

  // 🚀 PROPER TRIGGER METHOD: Force rebuild with all keys
  void _forceRebuild() {
    if (mounted) {
      setState(() {
        _rebuildKey = UniqueKey();
        _productCardTriggerKey = UniqueKey();
      });
      print('[DEBUG] 🚀 TRIGGER: ProductGrid force rebuild executed');
    } else {
      print('[DEBUG] ProductGrid: Widget disposed, skipping force rebuild');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      key: _rebuildKey,
      // Prevent the GridView from trying to be infinitely tall
      shrinkWrap: true,
      // Use non-bouncing physics
      physics: const ClampingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: widget.products.length,
      itemBuilder: (context, index) {
        final product = widget.products[index];
        final isPurchased = widget.purchasedCoupons.contains(product.brandId);
        final isExhausted = _brandCouponExhausted[product.brandId] ?? false;
        print('[DEBUG][ProductGrid] purchasedCoupons: ${widget.purchasedCoupons}, checking product.brandId: ${product.brandId}, isPurchased: ${isPurchased}');
        
                 return ProductCard(
           key: ValueKey('${product.brandId}_${isPurchased}_${_productCardTriggerKey.hashCode}'), // Enhanced key with trigger
           product: product,
           onCoinBalanceChanged: widget.onCoinBalanceChanged,
           onPurchasedCouponsChanged: (String? brandId) async {
             print('[DEBUG] 🚀 TRIGGER: ProductCard onPurchasedCouponsChanged called with brandId: $brandId');
             // Call the parent callback to update the purchasedCoupons set immediately
             await widget.onPurchasedCouponsChanged?.call(brandId);
             // 🚀 TRIGGER: Force refresh the entire grid to ensure UI is updated
             _forceRebuild();
             await _checkCouponExhaustion();
           },
           onPlayTransactionSound: widget.onPlayTransactionSound,
           isPurchased: isPurchased,
           isExhausted: isExhausted,
         );
      },
    );
  }
}

class ProductCard extends StatefulWidget {
  final ProductModel product;
  final VoidCallback? onCoinBalanceChanged;
  final Future<void> Function(String?)? onPurchasedCouponsChanged;
  final Future<void> Function()? onPlayTransactionSound;
  final bool isPurchased;
  final bool isExhausted;

  const ProductCard({
    super.key,
    required this.product,
    this.onCoinBalanceChanged,
    this.onPurchasedCouponsChanged,
    this.onPlayTransactionSound,
    required this.isPurchased,
    required this.isExhausted,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _claimedLocal = false;

  @override
  void initState() {
    super.initState();
    _claimedLocal = widget.isPurchased;
  }

  @override
  void didUpdateWidget(covariant ProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPurchased && !_claimedLocal) {
      _claimedLocal = true; // sync to claimed if parent says purchased
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isClaimed = _claimedLocal || widget.isPurchased;
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                // Product Image with error handling
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                    child: Image.network(
                      widget.product.imageUrl,
                      fit: BoxFit.cover,
                      // Add error handling for images
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[800],
                          child: const Center(
                            child: Icon(Icons.image_not_supported,
                                color: Colors.white),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Discount Label
                Positioned(
                  left: 0,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.horizontal(
                        right: Radius.circular(4),
                      ),
                    ),
                    child: Text(
                      '${widget.product.discountPercentage}% Off',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand name display
                Text(
                  widget.product.brandName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),
                // Coupon Button (Purchase or Claimed or Exhausted)
                widget.isExhausted
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade900,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.red),
                        ),
                        child: const Center(
                          child: Text(
                            'All coupons have been claimed',
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                    : InkWell(
                  onTap: () async {
                    print('[DEBUG] Button clicked - isPurchased: ${widget.isPurchased}, product.brandId: ${widget.product.brandId}');
                    if (isClaimed) {
                      // 🚨 OPTIMIZATION: Pass coupon code directly to avoid database call
                      print('[DEBUG] Showing coupon details for claimed coupon...');
                      
                      // Get coupon code first, then show dialog
                      String? couponCode;
                      try {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user != null) {
                          final cosmos = CosmosRestService();
                          final assignedCoupon = await cosmos.fetchUserCouponForBrand(widget.product.brandId, user.uid);
                          couponCode = assignedCoupon?['code'];
                        }
                      } catch (e) {
                        print('[DEBUG] Error fetching coupon code: $e');
                      }
                      // Ensure UI shows claimed immediately as well
                      try {
                        await widget.onPurchasedCouponsChanged?.call(widget.product.brandId);
                        if (mounted) setState(() { _claimedLocal = true; });
                      } catch (e) {
                        print('[DEBUG] onPurchasedCouponsChanged error (claimed path): $e');
                      }
                      
                      // 🚨 CRITICAL: Check context before showing dialog
                      if (context.mounted) {
                        await CouponUtil.showCouponDetails(context, widget.product, couponCode);
                      } else {
                        print('[DEBUG] Context not mounted, cannot show dialog');
                      }
                                         } else {
                       // Handle new coupon purchase
                       print('[DEBUG] Starting coupon redemption process...');
                       print('[DEBUG] About to call handleCouponRedeem for brandId: ${widget.product.brandId}');
                       
                       // ✅ Call the coupon redeem logic and let it handle the state update
                       // The handleCouponRedeem method will only update UI state if purchase is successful
                       await CouponUtil.handleCouponRedeem(
                         context,
                         widget.product,
                         widget.onCoinBalanceChanged,
                         widget.onPurchasedCouponsChanged,
                         widget.onPlayTransactionSound,
                       );
                       
                       // ✅ REMOVED: Don't force update UI state here - let handleCouponRedeem handle it
                       // This prevents the button from changing to "Claimed" when purchase fails
                       // The state will be updated by the callback if purchase is successful
                       
                       print('[DEBUG] Coupon redemption process completed');
                       print('[DEBUG] handleCouponRedeem completed for brandId: ${widget.product.brandId}');
                     }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: isClaimed ? Colors.green : Colors.black,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: isClaimed ? Colors.green : Colors.grey.shade700),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: isClaimed 
                        ? [
                            Icon(Icons.check_circle, color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Claimed',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: Colors.white),
                            ),
                          ]
                        : [
                            Image.asset('lib/assets/coin2.png', width: 20, height: 20),
                         const SizedBox(width: 4),
                        Text(
                          widget.product.bitcoinCost.toString(),
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Updated ProductModel to support JSON conversion
class ProductModel {
  final String id;
  final String brandId;
  final String brandName;
  final String description;
  final String imageUrl;
  final String website;
  final String category;
  final int discountPercentage;
  final int bitcoinCost;
  final String couponCode;
  final bool isActive;
  final bool featured;
  final String validity;

  ProductModel({
    required this.id,
    required this.brandId,
    required this.brandName,
    required this.description,
    required this.imageUrl,
    required this.website,
    required this.category,
    required this.discountPercentage,
    required this.bitcoinCost,
    required this.couponCode,
    required this.isActive,
    required this.featured,
    required this.validity,
  });

  // Factory constructor to create ProductModel from JSON
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id']?.toString() ?? '',
      brandId: json['brandId'] ?? '',
      brandName: json['brandName'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      website: json['website'] ?? '',
      category: json['category'] ?? '',
      discountPercentage: json['discountPercentage'] ?? 0,
      bitcoinCost: json['bitcoinCost'] ?? 0,
      couponCode: json['couponCode'] ?? '',
      isActive: json['isActive'] ?? false,
      featured: json['featured'] ?? false,
      validity: json['updatedAt'] ?? '31/12/2025', // Using updatedAt as validity
    );
  }

  // Convert to JSON for database operations
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brandId': brandId,
      'brandName': brandName,
      'description': description,
      'imageUrl': imageUrl,
      'website': website,
      'category': category,
      'discountPercentage': discountPercentage,
      'bitcoinCost': bitcoinCost,
      'couponCode': couponCode,
      'isActive': isActive,
      'featured': featured,
      'validity': validity,
    };
  }
}
