import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/services/webs_token_service.dart';

class ShopsScreen extends StatefulWidget {
  const ShopsScreen({super.key});

  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height - 230,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: ProductGrid(products: dummyProducts),
      ),
    );
  }
}

class CouponUtil {
  static Future<void> handleCouponRedeem(
      BuildContext context, ProductModel product) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to redeem coupons')));
      return;
    }

    // Show enhanced dialog with coupon details
    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.black,
            title: Text(
              '${product.brandName} Coupon',
              style: const TextStyle(color: Colors.white),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Do you want to redeem the ${product.name} coupon for ${product.bitcoinCost} coins?',
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Coupon Details:',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade900,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade700),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Coupon Code:',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.grey.shade600),
                          ),
                          child: SelectableText(
                            product.couponCode,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              letterSpacing: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Valid until: 31/12/2025',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Redeem this coupon on the official ${product.brandName} website or at any of their retail stores.',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child:
                    const Text('Cancel', style: TextStyle(color: Colors.white)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Redeem Now',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      // Get user's current exclusive coins
      final cosmos = CosmosRestService();
      final users = await cosmos.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;
      if (userDoc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User account not found')));
        return;
      }
      int currentCoins = userDoc['exclusive_coins'] ?? 0;

      // Check if user has enough exclusive coins
      if (currentCoins < product.bitcoinCost) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Not enough coins to redeem this coupon')));
        return;
      }

      // Check if user has enough WEBS tokens (using same amount as product cost)
      int websTokensToDeduct = product.bitcoinCost;
      int currentWebsBalance =
          await WebsTokenService.getUserWebsBalance(user.uid);

      if (currentWebsBalance < websTokensToDeduct) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Not enough WEBS tokens to redeem this coupon')));
        return;
      }

      // First deduct exclusive coins from database
      await cosmos.updateOne('users', user.uid, {
        'exclusive_coins': currentCoins - product.bitcoinCost,
      });

      print(
          '[ShopsScreen] Exclusive coins deducted successfully. New balance: ${currentCoins - product.bitcoinCost}');

      // Now deduct WEBS tokens
      bool websDeductionSuccess =
          await WebsTokenService.deductWebsTokens(user.uid, websTokensToDeduct);

      if (!websDeductionSuccess) {
        // Rollback exclusive coins deduction if WEBS token deduction fails
        await cosmos.updateOne('users', user.uid, {
          'exclusive_coins': currentCoins,
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Failed to deduct WEBS tokens. Transaction cancelled.')));
        return;
      }

      print('[ShopsScreen] WEBS tokens deducted successfully');

      // Store coupon details in the user's coupons
      await cosmos.queryCosmos(
        url: '/users/${Uri.encodeComponent(user.email!)}',
        method: 'PUT',
        body: {
          'coupons': {
            'brandName': product.brandName,
            'couponName': product.name,
            'cost': product.bitcoinCost,
            'couponCode': product.couponCode,
            'redeemDate': DateTime.now().toIso8601String(),
            'expiryDate': '31/12/2025',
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
          'couponName': product.name,
          'couponCode': product.couponCode,
          'cost': product.bitcoinCost,
          'redeemDate': DateTime.now().toIso8601String(),
        },
      );

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'Successfully redeemed ${product.brandName} coupon! Both exclusive coins and WEBS tokens deducted. Check your coupons section.')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }
}

// Reusable Product Grid Component
class ProductGrid extends StatelessWidget {
  final List<ProductModel> products;

  const ProductGrid({
    super.key,
    required this.products,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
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
      itemCount: products.length,
      itemBuilder: (context, index) {
        return ProductCard(product: products[index]);
      },
    );
  }
}

class ProductCard extends StatelessWidget {
  final ProductModel product;

  const ProductCard({
    super.key,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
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
                    child: Image.asset(
                      product.imageUrl,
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
                      '${product.discountPercentage}% Off',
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
                // Add brand name display
                Text(
                  product.brandName,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  product.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 8),
                // Coupon Cost Button
                InkWell(
                  onTap: () => CouponUtil.handleCouponRedeem(context, product),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.grey.shade700),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset('lib/assets/coin2.png',
                            width: 20, height: 20),
                        const SizedBox(width: 4),
                        Text(
                          product.bitcoinCost.toString(),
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

// Updated Product Model with brand name and coupon code
class ProductModel {
  final String name;
  final String brandName;
  final String imageUrl;
  final int discountPercentage;
  final int bitcoinCost;
  final String couponCode;

  ProductModel({
    required this.name,
    required this.brandName,
    required this.imageUrl,
    required this.discountPercentage,
    required this.bitcoinCost,
    required this.couponCode,
  });
}

// Updated Dummy Product Data with hardcoded brand names and coupon codes
final List<ProductModel> dummyProducts = [
  ProductModel(
    name: 'Classic T-Shirt',
    brandName: 'Nike',
    imageUrl: 'lib/assets/tshirt1.png',
    discountPercentage: 20,
    bitcoinCost: 10,
    couponCode: 'NIKE-20OFF2025',
  ),
  ProductModel(
    name: 'Graphic T-Shirt',
    brandName: 'Adidas',
    imageUrl: 'lib/assets/tshirt2.png',
    discountPercentage: 15,
    bitcoinCost: 12,
    couponCode: 'ADIDAS-15DEAL',
  ),
  ProductModel(
    name: 'V-Neck T-Shirt',
    brandName: 'Puma',
    imageUrl: 'lib/assets/tshirt3.png',
    discountPercentage: 25,
    bitcoinCost: 8,
    couponCode: 'PUMA-SAVE25',
  ),
  ProductModel(
    name: 'Polo Shirt',
    brandName: 'Lacoste',
    imageUrl: 'lib/assets/tshirt1.png',
    discountPercentage: 10,
    bitcoinCost: 15,
    couponCode: 'LACOSTE-POLO10',
  ),
  ProductModel(
    name: 'Long Sleeve',
    brandName: 'Under Armour',
    imageUrl: 'lib/assets/tshirt2.png',
    discountPercentage: 30,
    bitcoinCost: 9,
    couponCode: 'UA-SLEEVE30',
  ),
  ProductModel(
    name: 'Casual Shirt',
    brandName: 'H&M',
    imageUrl: 'lib/assets/tshirt3.png',
    discountPercentage: 20,
    bitcoinCost: 11,
    couponCode: 'HM-CASUAL20',
  ),
];
