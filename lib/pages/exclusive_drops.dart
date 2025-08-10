import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/services/exclusive_drops_service.dart';
import 'package:websonix/services/user_purchases_service.dart';
import 'package:websonix/pages/exclusive_drops/unlock_exclusive_drops_screen.dart';
import 'package:websonix/pages/artist_details.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:websonix/services/webs_token_service.dart';
import 'package:websonix/pages/reward/becomesuperfan.dart';

// Global preview management
class PreviewManager {
  static String? _currentPreviewId;
  static Timer? _timer;
  static Function(String)? _onPreviewComplete;

  static bool isPreviewing(String dropId) {
    return _currentPreviewId == dropId;
  }

  static bool hasActivePreview() {
    return _currentPreviewId != null;
  }

  static Future<void> startPreview(String dropId, String musicFileUrl, Function(String) onComplete) async {
    // If another preview is already playing, don't start this one
    if (hasActivePreview() && _currentPreviewId != dropId) {
      return;
    }

    // Stop any existing preview
    await stopPreview();

    _currentPreviewId = dropId;
    _onPreviewComplete = onComplete;

    // Start timer for 10 seconds
    _timer = Timer(const Duration(seconds: 10), () {
      stopPreview();
    });
  }

  static Future<void> stopPreview() async {
    _timer?.cancel();
    _timer = null;
    
    final completedId = _currentPreviewId;
    _currentPreviewId = null;
    
    if (completedId != null && _onPreviewComplete != null) {
      _onPreviewComplete!(completedId);
    }
  }

  static void dispose() {
    _timer?.cancel();
  }
}

class ExclusiveDrops extends StatefulWidget {
  const ExclusiveDrops({super.key});

  @override
  State<ExclusiveDrops> createState() => _ExclusiveDropsState();
}

class _ExclusiveDropsState extends State<ExclusiveDrops> with WidgetsBindingObserver {
  int _exclusiveCoins = 0;
  bool _isLoadingCoins = true;
  bool _isSuperfan = false;
  Future<List<Map<String, dynamic>>>? _userPurchasesFuture;
  String? _previewMessage;
  Key _trendingDropsKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserCoins();
    _refreshUserPurchases();

    // Force refresh featured drops after a short delay to ensure data is loaded
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Stop preview when app goes to background
      if (PreviewManager.hasActivePreview()) {
        PreviewManager.stopPreview();
        // Also stop the music player if it's playing a preview
        final musicPlayerProvider = Provider.of<MusicPlayerProvider>(context, listen: false);
        musicPlayerProvider.stopPreview();
      }
    }
  }

  @override
  void dispose() {
    // Remove observer and stop any active preview when leaving the screen
    WidgetsBinding.instance.removeObserver(this);
    _stopActivePreview();
    PreviewManager.dispose();
    super.dispose();
  }

  void _clearPreviewMessage() {
    if (mounted) {
      setState(() {
        _previewMessage = null;
      });
    }
  }

  void _refreshTrendingDrops() {
    if (mounted) {
      setState(() {
        _trendingDropsKey = UniqueKey();
      });
    }
  }

  void _handlePreviewComplete(String dropId) {
    // Clear any preview message when a preview completes
    _clearPreviewMessage();
  }

  void _stopActivePreview() {
    if (PreviewManager.hasActivePreview()) {
      PreviewManager.stopPreview();
      // Also stop the music player if it's playing a preview
      final musicPlayerProvider = Provider.of<MusicPlayerProvider>(context, listen: false);
      musicPlayerProvider.stopPreview();
    }
  }

  Future<void> _loadUserCoins() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final cosmosService = CosmosRestService();
        final users = await cosmosService.find('users', {'uid': user.uid});
        final userDoc = users.isNotEmpty ? users.first : null;

        // Check if user is a superfan
        final superfans = (userDoc?['superfans'] as List<dynamic>? ?? []).cast<String>();
        final isSuperfan = superfans.isNotEmpty;

        setState(() {
          _exclusiveCoins = userDoc?['exclusive_coins'] ?? 0;
          _isSuperfan = isSuperfan;
          _isLoadingCoins = false;
        });
      }
    } catch (e) {
      print('Error loading user coins: $e');
      setState(() {
        _isLoadingCoins = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get screen dimensions
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Determine grid columns based on screen width
    int gridColumns = screenWidth < 600 ? 3 : (screenWidth < 900 ? 4 : 6);

    // Adjust padding based on screen size
    double horizontalPadding = screenWidth * 0.04; // 4% of screen width
    double verticalPadding = screenHeight * 0.02; // 2% of screen height

    return Stack(
      children: [
        // Original ExclusiveDrops content
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3A1100), Color(0xFF000000)],
            ),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding, vertical: verticalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Coin Display Section
                  Container(
                    margin: EdgeInsets.only(bottom: screenHeight * 0.02),
                    padding: EdgeInsets.all(screenWidth * 0.03),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEC8136), Color(0xFF3A1100)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(screenWidth * 0.03),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEC8136).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Coin Icon
                        Container(
                          padding: EdgeInsets.all(screenWidth * 0.02),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(screenWidth * 0.02),
                          ),
                          child: Image.asset(
                            'lib/assets/coin.png',
                            width: screenWidth * 0.06,
                            height: screenWidth * 0.06,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: screenWidth * 0.03),
                        // Coin Text
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Exclusive Coins',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: screenWidth * 0.035,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: screenHeight * 0.005),
                              _isLoadingCoins
                                  ? SizedBox(
                                width: screenWidth * 0.04,
                                height: screenWidth * 0.04,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                                  : Text(
                                '$_exclusiveCoins available',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: screenWidth * 0.045,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Buy More Button
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => UnlockExclusiveDropsScreen(),
                              ),
                            ).then((_) {
                              // Reload coins when returning from purchase screen
                              _loadUserCoins();
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEC8136),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              horizontal: screenWidth * 0.03,
                              vertical: screenHeight * 0.01,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(screenWidth * 0.02),
                            ),
                          ),
                          child: Text(
                            'Buy More',
                            style: TextStyle(
                              fontSize: screenWidth * 0.035,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),



                  // Featured Drops Section
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A1100).withOpacity(0.8),
                      borderRadius: BorderRadius.circular(
                          screenWidth * 0.04), // Responsive border radius
                    ),
                    padding: EdgeInsets.all(
                        screenWidth * 0.03), // Responsive padding
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Featured Drops',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize:
                              screenWidth * 0.055, // Responsive font size
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(
                            height: screenHeight * 0.015), // Responsive spacing

                        // Featured drops grid showing songs from superfan artists
                        FutureBuilder<List<Map<String, dynamic>>>(
                          future: _fetchSuperfanArtistSongs(),
                          builder: (context, snapshot) {
                            print('[ExclusiveDrops] Superfan FutureBuilder state: ${snapshot.connectionState}, hasData: ${snapshot.hasData}, hasError: ${snapshot.hasError}');
                            if (snapshot.hasError) {
                              print('Error fetching superfan artist songs: ${snapshot.error}');
                              return const Center(
                                  child: Text('Something went wrong', style: TextStyle(color: Colors.white70)));
                            }
                            if (!snapshot.hasData) {
                              return const Center(
                                  child: CircularProgressIndicator(color: Colors.white));
                            }

                            final superfanSongs = snapshot.data ?? [];
                            print('[ExclusiveDrops] FutureBuilder: Fetched ${superfanSongs.length} superfan artist songs for featured drops');

                            if (superfanSongs.isEmpty) {
                              return Container(
                                padding: EdgeInsets.all(screenHeight * 0.02),
                                child: Column(
                                  children: [
                                    // Show the Become a SF Today button instead of "No superfan artists yet" message
                                    if (!_isSuperfan)
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => const BecomesuperfanPage(),
                                            ),
                                          ).then((_) {
                                            // Refresh relevant data on return
                                            _loadUserCoins();
                                            _refreshUserPurchases();
                                            _refreshTrendingDrops();
                                          });
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF20CF46),
                                          foregroundColor: Colors.white,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: screenWidth * 0.06,
                                            vertical: screenHeight * 0.015,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(screenWidth * 0.04),
                                          ),
                                          elevation: 8,
                                          shadowColor: const Color(0xFF20CF46).withOpacity(0.5),
                                        ),
                                        child: Text(
                                          'Become a SF Today!',
                                          style: TextStyle(
                                            fontSize: screenWidth * 0.045,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      )
                                    else
                                      Column(
                                        children: [
                                          Icon(
                                            Icons.favorite_border,
                                            size: screenWidth * 0.1,
                                            color: Colors.white.withOpacity(0.5),
                                          ),
                                          SizedBox(height: screenHeight * 0.01),
                                          Text(
                                            'No superfan artists yet',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.7),
                                              fontSize: screenWidth * 0.035,
                                            ),
                                          ),
                                          SizedBox(height: screenHeight * 0.005),
                                          Text(
                                            'Become a superfan to see exclusive content here',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.5),
                                              fontSize: screenWidth * 0.03,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              );
                            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              itemCount: superfanSongs.length,
              itemBuilder: (context, index) {
                final song = superfanSongs[index];
                String imagePath = song['coverImageUrl'] ?? 'lib/assets/default_image.png';
                final title = song['title'] ?? 'Unknown';
                final artistName = song['artist'] ?? 'Unknown Artist';
                final musicFileUrl = song['mp3Url'] ?? 'lib/assets/default_music.mp3';

                return FeaturedDropCard(
                  imagePath: imagePath,
                  songName: title,
                  artistName: artistName,
                  musicFileUrl: musicFileUrl,
                  onTap: () => _playFeaturedDrop(context, title, artistName, imagePath, musicFileUrl),
                );
              },
            );
          },
        ),
      ],
    ),
  ),

  SizedBox(height: screenHeight * 0.025), // Responsive spacing

  // Trending Exclusive Drop Section
  Text(
    'Trending Exclusive Drop',
    style: TextStyle(
      color: Colors.white,
      fontSize: screenWidth * 0.055, // Responsive font size
      fontWeight: FontWeight.bold,
    ),
  ),
  SizedBox(height: screenHeight * 0.015), // Responsive spacing

  // Grid for trending drops
  FutureBuilder<List<Map<String, dynamic>>>(
    key: _trendingDropsKey,
    future: _fetchExclusiveDrops(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        print('Error fetching exclusive drops: ${snapshot.error}');
        return const Center(
            child: Text('Something went wrong'));
      }
      if (!snapshot.hasData) {
        return const Center(
            child: CircularProgressIndicator());
      }

      final drops = snapshot.data ?? [];
      print('Fetched ${drops.length} exclusive drops');

      if (drops.isEmpty) {
        return const Center(
            child: Text('No exclusive drops available'));
      }

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.85, // Optimized ratio to prevent overflow
        ),
        itemCount: drops.length,
        itemBuilder: (context, index) {
          final data = drops[index];
          String imagePath = data['coverImageUrl'] ??
              'lib/assets/default_image.png';
          final title = data['title'] ?? 'Unknown';
          // Use the artist field which now contains the prioritized uploadedBy value
          final artistName = data['artist'] ?? 'Unknown Artist';
          final musicFileUrl = data['mp3Url'] ??
              'lib/assets/default_music.mp3';

          print('Image Path: $imagePath');
          print('Title: $title');
          print('Artist: $artistName');
          print('Music File URL: $musicFileUrl');

          final songId = data['id'] ?? 'unknown_${index}';
          print('[ExclusiveDrops] Song ID for purchase: $songId');
          print('[ExclusiveDrops] Full song data: $data');
          return NewTrendingCard(
            imagePath: imagePath,
            songName: title,
            artistName: artistName,
            musicFileUrl: musicFileUrl,
            dropId: songId,
            onBuy: () => _confirmPurchase(context, title,
                artistName, imagePath, musicFileUrl, data['id'] ?? ''),
            onPreviewMessage: (message) {
              setState(() {
                _previewMessage = message;
              });
              // Clear message after 3 seconds
              Future.delayed(const Duration(seconds: 3), () {
                if (mounted) {
                  setState(() {
                    _previewMessage = null;
                  });
                }
              });
            },

          );
        },
      );
    },
  ),

  // Bottom spacing
  SizedBox(height: screenHeight * 0.025), // Responsive spacing
],
),
),
),
),

        // Preview message overlay - positioned above everything including bottom navigation
        if (_previewMessage != null)
          Positioned(
            bottom: 80, // Position above bottom navigation bar
            left: screenWidth * 0.02,
            right: screenWidth * 0.02,
            child: Container(
              padding: EdgeInsets.all(screenWidth * 0.03),
              decoration: BoxDecoration(
                color: const Color(0xFFEC8136).withOpacity(0.95),
                borderRadius: BorderRadius.circular(screenWidth * 0.02),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEC8136).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.white,
                    size: screenWidth * 0.05,
                  ),
                  SizedBox(width: screenWidth * 0.02),
                  Expanded(
                    child: Text(
                      _previewMessage!,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.035,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Uncomment and modify this section if you need the lock overlay
        /*
        // Translucent lock overlay
        Container(
          color: Colors.black.withOpacity(0.7), // Translucent background
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Lock icon
                Container(
                  padding: EdgeInsets.all(screenWidth * 0.05),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFEC8136).withOpacity(0.5),
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    size: screenWidth * 0.15, // Responsive icon size
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: screenHeight * 0.03),

                // Unlock button
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8A2BE2), Color(0xFF4B0082)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(screenWidth * 0.08),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFFEC8136).withOpacity(0.5),
                        spreadRadius: 1,
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      // Navigation logic
                      // Navigator.push(...);
                    },
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.1,
                        vertical: screenHeight * 0.02
                      ),
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(screenWidth * 0.08),
                      ),
                    ),
                    child: Text(
                      'Unlock Exclusive Content',
                      style: TextStyle(
                        fontSize: screenWidth * 0.045,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                SizedBox(height: screenHeight * 0.025),
                // Additional text explanation
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.1),
                  child: Text(
                    'Get premium access to view exclusive drops and limited editions',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: screenWidth * 0.04,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        */
      ],
    );
  }

  Widget _buildFeaturedCard(String imagePath, BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return ClipRRect(
      borderRadius:
      BorderRadius.circular(screenWidth * 0.03), // Responsive border radius
      child: AspectRatio(
        aspectRatio: 1.2,
        child: Image.asset(
          imagePath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  void _refreshUserPurchases() {
    print('[ExclusiveDrops] Refreshing user purchases...');
    print('[ExclusiveDrops] Current user: ${FirebaseAuth.instance.currentUser?.uid}');
    setState(() {
      _userPurchasesFuture = _fetchUserPurchases();
    });
  }

  Future<List<Map<String, dynamic>>> _fetchUserPurchases() async {
    final userPurchasesService = UserPurchasesService();
    try {
      print('[ExclusiveDrops] Starting to fetch user purchases...');
      final purchases = await userPurchasesService.getUserPurchases();
      print('[ExclusiveDrops] Successfully fetched ${purchases.length} user purchases from Cosmos DB');

      // Debug: Print each purchase
      for (int i = 0; i < purchases.length; i++) {
        final purchase = purchases[i];
        print('[ExclusiveDrops] Purchase $i: ${purchase['songTitle']} by ${purchase['artistName']} (ID: ${purchase['id']})');
      }

      return purchases;
    } catch (e) {
      print('[ExclusiveDrops] Error fetching user purchases: $e');
      return [];
    }
  }

  Widget _buildTrendingCard(String imagePath) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF3A1100).withOpacity(0.8),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            child: Image.network(
              imagePath,
              fit: BoxFit.cover,
              height: 80,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey,
                  child: const Icon(Icons.error),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {},
                    child: Text('Like', style: TextStyle(fontSize: 10)),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 0),
                      minimumSize: Size(0, 30),
                    ),
                  ),
                ),
                SizedBox(width: 4),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {},
                    child: Text('Share', style: TextStyle(fontSize: 10)),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 0),
                      minimumSize: Size(0, 30),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(4.0),
            child: ElevatedButton(
              onPressed: () {
                // Add your buy logic here
              },
              child: const Text('Buy', style: TextStyle(fontSize: 12)),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size(0, 30),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBuyMoreCoinsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Insufficient Coins'),
          content: const Text(
              'You do not have enough exclusive coins. Would you like to buy more?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => UnlockExclusiveDropsScreen()),
                );
              },
              child: const Text('Buy More Coins'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

Future<void> _deductCoin() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("User not authenticated");
    }

    final cosmosService = CosmosRestService();
    final users = await cosmosService.find('users', {'uid': user.uid});
    final userDoc = users.isNotEmpty ? users.first : null;
    int currentCoins = userDoc?['exclusive_coins'] ?? 0;

    if (currentCoins <= 0) {
      throw Exception("Insufficient coins");
    }

    // Check if user has enough WEBS tokens before proceeding
    const int websTokensToDeduct = 1;
    int currentWebsBalance = await WebsTokenService.getUserWebsBalance(user.uid);
    
    if (currentWebsBalance < websTokensToDeduct) {
      throw Exception("Insufficient WEBS tokens");
    }

    // First deduct the exclusive coin from the database
    await cosmosService.updateOne(
        'users', user.uid, {'exclusive_coins': currentCoins - 1},
        extraHeaders: {'x-ms-documentdb-partitionkey': '["${user.uid}"]'});

    print("Exclusive coin deducted successfully");

    // Now deduct WEBS tokens
    bool websDeductionSuccess = await WebsTokenService.deductWebsTokens(
        user.uid, websTokensToDeduct);

    if (!websDeductionSuccess) {
      // Rollback exclusive coin deduction if WEBS token deduction fails
      await cosmosService.updateOne(
          'users', user.uid, {'exclusive_coins': currentCoins},
          extraHeaders: {'x-ms-documentdb-partitionkey': '["${user.uid}"]'});
      throw Exception("Failed to deduct WEBS tokens. Transaction rolled back.");
    }

    print("Both exclusive coin and WEBS token deducted successfully");
  } catch (e) {
    print("Error in _deductCoin: $e");
    throw e; // Re-throw to be caught by the calling function
  }
}

  void _confirmPurchase(BuildContext context, String songName,
      String artistName, String imageUrl, String musicFileUrl, String songId) async {
    print('[ExclusiveDrops] _confirmPurchase called with songId: $songId');
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Check if user has already purchased this song
    try {
      final userPurchasesService = UserPurchasesService();
      final hasPurchased = await userPurchasesService.hasUserPurchasedSong(songId);
      
      if (hasPurchased) {
        // User already owns this song, show dialog to play it
        showDialog(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: const Text('Song Already Purchased'),
              content: Text('You already own "$songName". Would you like to play it now?'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    // Play the song directly
                    Provider.of<MusicPlayerProvider>(context, listen: false)
                        .playSong(
                      songName,
                      artistName,
                      imageUrl,
                      musicFileUrl,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDCB44A),
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Play Now'),
                ),
              ],
            );
          },
        );
        return;
      }
    } catch (e) {
      print('Error checking purchase status: $e');
      // Continue with purchase flow if check fails
    }

    final cosmosService = CosmosRestService();
    final users = await cosmosService.find('users', {'uid': user.uid});
    final userDoc = users.isNotEmpty ? users.first : null;
    int exclusiveCoins = userDoc?['exclusive_coins'] ?? 0;

    if (exclusiveCoins <= 0) {
      // Show dialog to buy more coins
      _showBuyMoreCoinsDialog(context);
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        // Use a separate dialogContext
        return AlertDialog(
          title: const Text('Confirm Purchase'),
          content: const Text('Use one exclusive coin to buy 1 stream?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext)
                    .pop(); // Close the dialog using dialogContext
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                // Close the confirmation dialog using dialogContext
                Navigator.of(dialogContext).pop();

                // Use the original context for processing the purchase
                _processPurchase(
                    context, songName, artistName, imageUrl, musicFileUrl, songId);
              },
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _processPurchase(BuildContext originalContext, String songName,
      String artistName, String imageUrl, String musicFileUrl, String songId) async {
    BuildContext? dialogContext;

    // Show loading indicator using the original context
    showDialog(
      context: originalContext,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        dialogContext = ctx;
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      // Add delay to ensure dialog is shown before proceeding
      await Future.delayed(const Duration(milliseconds: 100));

      // Deduct coin
      await _deductCoin();

      // Add purchase to User_Purchases container
      final userPurchasesService = UserPurchasesService();
      print('[ExclusiveDrops] Adding purchase to User_Purchases: $songName by $artistName');
      print('[ExclusiveDrops] Song ID being stored: $songId');
      await userPurchasesService.addPurchase(
        songId: songId, // Use the actual song ID
        songTitle: songName,
        artistName: artistName,
        coverImageUrl: imageUrl,
        musicFileUrl: musicFileUrl,
        cost: 1, // 1 exclusive coin
      );
      print('[ExclusiveDrops] Purchase added successfully');

      // Refresh coin display and featured drops
      _loadUserCoins();
      _refreshUserPurchases();
      
      // Refresh trending drops to update purchase status
      _refreshTrendingDrops();
      
      // Show success message
      if (originalContext.mounted) {
        ScaffoldMessenger.of(originalContext).showSnackBar(
          const SnackBar(
            content: Text('Purchase successful! You can now stream this song.'),
            backgroundColor: Colors.green,
          ),
        );
      }
      


      // Close loading indicator
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.of(dialogContext!).pop();
      }

      // Update the music player provider
      if (originalContext.mounted) {
        print('Attempting to play song with musicFileUrl: $musicFileUrl');

        Provider.of<MusicPlayerProvider>(originalContext, listen: false)
            .playSong(
          songName,
          artistName,
          imageUrl,
          musicFileUrl,
        );
      }
    } catch (e) {
      print("Error during purchase: $e");
      // Close loading indicator even if there's an error
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.of(dialogContext!).pop();
      }

      if (originalContext.mounted) {
        String errorMessage = 'Error during purchase';
        Color backgroundColor = Colors.red;
        
        // Handle specific error cases
        if (e.toString().contains('already purchased')) {
          errorMessage = 'You have already purchased this song!';
          backgroundColor = Colors.orange;
        } else if (e.toString().contains('Conflict')) {
          errorMessage = 'You have already purchased this song!';
          backgroundColor = Colors.orange;
        } else {
          errorMessage = 'Error: $e';
        }
        
        ScaffoldMessenger.of(originalContext).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: backgroundColor,
          ),
        );
      }
    }
  }

  void _playFeaturedDrop(BuildContext context, String songName, String artistName, String imageUrl, String musicFileUrl) {
    print('Playing featured drop: $songName by $artistName');

    Provider.of<MusicPlayerProvider>(context, listen: false)
        .playSong(
      songName,
      artistName,
      imageUrl,
      musicFileUrl,
    );
  }

  Future<List<Map<String, dynamic>>> _fetchExclusiveDrops() async {
    final cosmosService = CosmosRestService();
    try {
      // Get user's superfan artists to exclude them from trending drops
      final user = FirebaseAuth.instance.currentUser;
      List<String> superfanArtists = [];

      if (user != null) {
        final users = await cosmosService.find('users', {'uid': user.uid});
        final userDoc = users.isNotEmpty ? users.first : null;
        superfanArtists = (userDoc?['superfans'] as List<dynamic>? ?? []).cast<String>();
        print('[ExclusiveDrops] User superfan artists for trending exclusion: $superfanArtists');
      }

      // Fetch all songs directly from Songs container
      final allSongs = await cosmosService.find('Songs');
      print('Successfully fetched ${allSongs.length} songs from Songs container');

      // Filter out songs from superfan artists and convert to the expected format
      final drops = <Map<String, dynamic>>[];

      for (final song in allSongs) {
        final songData = song as Map<String, dynamic>;
        final songArtist = songData['artist']?.toString() ?? '';
        final songUploadedBy = songData['uploadedBy']?.toString() ?? '';

        // Check if this song is from a superfan artist
        bool isFromSuperfanArtist = superfanArtists.any((superfanArtist) =>
        superfanArtist.toLowerCase() == songArtist.toLowerCase() ||
            superfanArtist.toLowerCase() == songUploadedBy.toLowerCase() ||
            superfanArtist == songData['artistId']?.toString() ||
            superfanArtist == songData['uid']?.toString());

        // Only include songs that are NOT from superfan artists
        if (!isFromSuperfanArtist) {
          // Prioritize uploadedBy field for artist name, fallback to artist field
          final artistName = songData['uploadedBy']?.toString().isNotEmpty == true 
              ? songData['uploadedBy'] 
              : (songData['artist']?.toString().isNotEmpty == true 
                  ? songData['artist'] 
                  : 'Unknown Artist');
          
          drops.add({
            'id': songData['id'] ?? '',
            'title': songData['title'] ?? 'Unknown Title',
            'coverImageUrl': songData['coverImageUrl'] ?? '',
            'mp3Url': songData['mp3Url'] ?? '',
            'uploadedAt': songData['uploadedAt'] ?? '',
            'artist': artistName,
            'genre': songData['genre'] ?? 'Unknown Genre',
            'price': songData['price'] ?? 10,
            'isExclusive': songData['isExclusive'] ?? true,
            'dropTime': songData['dropTime'] ?? DateTime.now().toIso8601String(),
            'description': songData['description'] ?? '',
            'duration': songData['duration'] ?? 0,
            'plays': songData['plays'] ?? 0,
            'likes': songData['likes'] ?? 0,
            'uploadedBy': songData['uploadedBy'] ?? '',
          });
        } else {
          print('[ExclusiveDrops] Excluding song "${songData['title']}" by "$songArtist" from trending drops (superfan artist)');
        }
      }

      print('Total drops from Songs container (excluding superfan artists): ${drops.length}');
      return drops;
    } catch (e) {
      print('Error fetching exclusive drops: $e');
      return [];
    }
  }

  List<Map<String, dynamic>> _getAdditionalArtistDrops() {
    return [
      // Prodemi songs
      {
        'id': 'prodemi_song_1',
        'title': 'Midnight Vibes',
        'coverImageUrl': 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fprodemi%2Fmidnight_vibes.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
        'artist': 'Prodemi',
        'genre': 'Electronic',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
        'description': 'A mesmerizing electronic track with deep bass and atmospheric sounds',
        'duration': 240,
        'plays': 1250,
        'likes': 89,
      },
      {
        'id': 'prodemi_song_2',
        'title': 'Neon Dreams',
        'coverImageUrl': 'https://images.unsplash.com/photo-1511379938547-c1f69419868d?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fprodemi%2Fneon_dreams.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
        'artist': 'Prodemi',
        'genre': 'House',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
        'description': 'Upbeat house music with infectious rhythms and synth melodies',
        'duration': 198,
        'plays': 890,
        'likes': 67,
      },

      // Akhilesh Charde songs
      {
        'id': 'akhilesh_song_1',
        'title': 'Banday Live',
        'coverImageUrl': 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fakhilesh_charde%2Fbanday_live.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        'artist': 'Akhilesh Charde',
        'genre': 'Hip-Hop',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        'description': 'High-energy hip-hop track with powerful lyrics and beats',
        'duration': 185,
        'plays': 2100,
        'likes': 156,
      },
      {
        'id': 'akhilesh_song_2',
        'title': 'Street Flow',
        'coverImageUrl': 'https://images.unsplash.com/photo-1511379938547-c1f69419868d?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fakhilesh_charde%2Fstreet_flow.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        'artist': 'Akhilesh Charde',
        'genre': 'Rap',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        'description': 'Raw rap energy with street authenticity and hard-hitting beats',
        'duration': 203,
        'plays': 1650,
        'likes': 134,
      },

      // Prathmesh Singh songs
      {
        'id': 'prathmesh_song_1',
        'title': 'Soul Connection',
        'coverImageUrl': 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fprathmesh_singh%2Fsoul_connection.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
        'artist': 'Prathmesh Singh',
        'genre': 'Soul',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
        'description': 'Soulful melodies with emotional depth and smooth vocals',
        'duration': 267,
        'plays': 980,
        'likes': 78,
      },
      {
        'id': 'prathmesh_song_2',
        'title': 'Heartbeat',
        'coverImageUrl': 'https://images.unsplash.com/photo-1511379938547-c1f69419868d?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fprathmesh_singh%2Fheartbeat.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(hours: 12)).toIso8601String(),
        'artist': 'Prathmesh Singh',
        'genre': 'Pop',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(hours: 12)).toIso8601String(),
        'description': 'Catchy pop tune with infectious hooks and modern production',
        'duration': 195,
        'plays': 750,
        'likes': 92,
      },

      // MC Yash songs
      {
        'id': 'mc_yash_song_1',
        'title': 'CHALE',
        'coverImageUrl': 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fmc_yash%2Fchale.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 6)).toIso8601String(),
        'artist': 'MC Yash',
        'genre': 'Hip-Hop',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(days: 6)).toIso8601String(),
        'description': 'High-energy hip-hop track with powerful lyrics and urban vibes',
        'duration': 218,
        'plays': 3200,
        'likes': 245,
      },
      {
        'id': 'mc_yash_song_2',
        'title': 'Rajdhani',
        'coverImageUrl': 'https://images.unsplash.com/photo-1511379938547-c1f69419868d?w=400&h=400&fit=crop&crop=center',
        'mp3Url': 'https://firebasestorage.googleapis.com/v0/b/websonic-f6271.appspot.com/o/songs%2Fmc_yash%2Frajdhani.mp3?alt=media',
        'uploadedAt': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        'artist': 'MC Yash',
        'genre': 'Rap',
        'price': 10,
        'isExclusive': true,
        'dropTime': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        'description': 'Hard-hitting rap track with authentic street culture and powerful delivery',
        'duration': 240,
        'plays': 2800,
        'likes': 198,
      },
    ];
  }

  Future<List<Map<String, dynamic>>> _fetchSuperfanArtistSongs() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('[ExclusiveDrops] No authenticated user found');
        return [];
      }

      final cosmosService = CosmosRestService();

      // Get user's superfan artists
      final users = await cosmosService.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;

      if (userDoc == null) {
        print('[ExclusiveDrops] User document not found');
        return [];
      }

      final superfans = (userDoc['superfans'] as List<dynamic>? ?? []).cast<String>();
      print('[ExclusiveDrops] User superfan artists: $superfans');
      print('[ExclusiveDrops] User superfan artists (lowercase): ${superfans.map((s) => s.toLowerCase()).toList()}');

      if (superfans.isEmpty) {
        print('[ExclusiveDrops] User has no superfan artists');
        return [];
      }

      // Get all songs from the Songs container - same way as trending drops
      final allSongs = await cosmosService.find('Songs');
      print('[ExclusiveDrops] Total songs found in Songs container: ${allSongs.length}');

      // Debug: Print first few songs to verify structure
      if (allSongs.isNotEmpty) {
        print('[ExclusiveDrops] 🔍 DEBUG: First song structure:');
        final firstSong = allSongs.first as Map<String, dynamic>;
        firstSong.forEach((key, value) {
          print('[ExclusiveDrops] 🔍 DEBUG: $key: $value');
        });
      }

      // Filter songs where uploadedBy matches artist and user is superfan of that artist
      final superfanSongs = <Map<String, dynamic>>[];

      for (final song in allSongs) {
        final songData = song as Map<String, dynamic>;
        final songArtist = songData['artist']?.toString() ?? '';
        final songUploadedBy = songData['uploadedBy']?.toString() ?? '';
        final songTitle = songData['title']?.toString() ?? '';

        print('[ExclusiveDrops] Checking song: "$songTitle" - Artist: "$songArtist", UploadedBy: "$songUploadedBy"');

        // Check if uploadedBy matches artist (case-insensitive)
        // Handle case where artist field might be empty but uploadedBy contains the artist name
        bool uploadedByMatchesArtist = songUploadedBy.toLowerCase() == songArtist.toLowerCase();

        // If artist is empty but uploadedBy has content, treat uploadedBy as the artist
        if (songArtist.isEmpty && songUploadedBy.isNotEmpty) {
          uploadedByMatchesArtist = true;
        }

        // Check if user is superfan of this artist (case-insensitive)
        bool isSuperfanOfArtist = superfans.any((superfanId) =>
        superfanId.toLowerCase() == songArtist.toLowerCase() ||
            superfanId.toLowerCase() == songUploadedBy.toLowerCase() ||
            superfanId == songData['artistId']?.toString() ||
            superfanId == songData['uid']?.toString());

        // Additional check: if no superfan relationship found, check if we should add it automatically for testing
        if (!isSuperfanOfArtist && songUploadedBy.toLowerCase() == songArtist.toLowerCase() && songArtist.toLowerCase() == 'akhilesh charde') {
          print('[ExclusiveDrops] 🔧 Auto-adding superfan relationship for testing: $songArtist');
          // Add to superfans list for this session
          if (!superfans.contains(songArtist)) {
            superfans.add(songArtist);
          }
          isSuperfanOfArtist = true;
        }

        print('[ExclusiveDrops] Song "$songTitle" - uploadedBy: "$songUploadedBy", artist: "$songArtist"');
        print('[ExclusiveDrops] uploadedBy matches artist: $uploadedByMatchesArtist');
        print('[ExclusiveDrops] isSuperfanOfArtist: $isSuperfanOfArtist');
        print('[ExclusiveDrops] Checking superfan match for: ${songArtist.toLowerCase()} and ${songUploadedBy.toLowerCase()}');

        if (uploadedByMatchesArtist && isSuperfanOfArtist) {
          print('[ExclusiveDrops] ✅ Found matching song: "$songTitle" by "$songArtist" (uploadedBy: "$songUploadedBy")');

          superfanSongs.add({
            'id': songData['id'] ?? '',
            'title': songData['title'] ?? 'Unknown Title',
            'coverImageUrl': songData['coverImageUrl'] ?? '',
            'mp3Url': songData['mp3Url'] ?? '',
            'uploadedAt': songData['uploadedAt'] ?? '',
            'artist': songData['artist']?.isNotEmpty == true ? songData['artist'] : songData['uploadedBy'] ?? 'Unknown Artist',
            'genre': songData['genre'] ?? 'Unknown Genre',
            'price': songData['price'] ?? 10,
            'isExclusive': songData['isExclusive'] ?? true,
            'dropTime': songData['dropTime'] ?? DateTime.now().toIso8601String(),
            'description': songData['description'] ?? '',
            'duration': songData['duration'] ?? 0,
            'plays': songData['plays'] ?? 0,
            'likes': songData['likes'] ?? 0,
            'uploadedBy': songData['uploadedBy'] ?? '',
          });
        } else {
          print('[ExclusiveDrops] ❌ Song "$songTitle" - uploadedBy matches artist: $uploadedByMatchesArtist, isSuperfan: $isSuperfanOfArtist');
        }
      }

      print('[ExclusiveDrops] Found ${superfanSongs.length} songs from superfan artists where uploadedBy matches artist');

      // Debug: Print all superfan songs found
      for (final song in superfanSongs) {
        print('[ExclusiveDrops] Superfan song: ${song['title']} by ${song['artist']} (uploadedBy: ${song['uploadedBy'] ?? 'N/A'})');
      }

      // Additional debug: Check for any Akhilesh Charde songs in the container
      print('[ExclusiveDrops] 🔍 DEBUG: Checking for Akhilesh Charde songs in all songs...');
      int akhileshSongsFound = 0;
      for (final song in allSongs) {
        final songData = song as Map<String, dynamic>;
        final songArtist = songData['artist']?.toString() ?? '';
        final songUploadedBy = songData['uploadedBy']?.toString() ?? '';
        final songTitle = songData['title']?.toString() ?? '';

        if (songArtist.toLowerCase().contains('akhilesh') || songUploadedBy.toLowerCase().contains('akhilesh')) {
          akhileshSongsFound++;
          print('[ExclusiveDrops] 🔍 DEBUG: Found Akhilesh song #$akhileshSongsFound: "$songTitle"');
          print('[ExclusiveDrops] 🔍 DEBUG:   Artist: "$songArtist"');
          print('[ExclusiveDrops] 🔍 DEBUG:   UploadedBy: "$songUploadedBy"');
          print('[ExclusiveDrops] 🔍 DEBUG:   uploadedBy matches artist: ${songUploadedBy.toLowerCase() == songArtist.toLowerCase()}');
        }
      }
      print('[ExclusiveDrops] 🔍 DEBUG: Total Akhilesh songs found in container: $akhileshSongsFound');

      return superfanSongs;
    } catch (e) {
      print('[ExclusiveDrops] Error fetching superfan artist songs: $e');
      return [];
    }
  }

  // Debug method to check superfan status
  Future<void> _debugSuperfanStatus() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('[ExclusiveDrops] No authenticated user found');
        return;
      }

      final cosmosService = CosmosRestService();

      // Get current user document
      final users = await cosmosService.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;

      if (userDoc == null) {
        print('[ExclusiveDrops] User document not found');
        return;
      }

      final superfans = (userDoc['superfans'] as List<dynamic>? ?? []).cast<String>();
      print('[ExclusiveDrops] 🔍 DEBUG: Current superfans: $superfans');

      // Get all songs from Songs container
      final allSongs = await cosmosService.find('Songs');
      print('[ExclusiveDrops] 🔍 DEBUG: Total songs in container: ${allSongs.length}');

      // Check each song for Akhilesh Charde
      for (final song in allSongs) {
        final songData = song as Map<String, dynamic>;
        final songArtist = songData['artist']?.toString() ?? '';
        final songUploadedBy = songData['uploadedBy']?.toString() ?? '';
        final songTitle = songData['title']?.toString() ?? '';

        if (songArtist.toLowerCase().contains('akhilesh') || songUploadedBy.toLowerCase().contains('akhilesh')) {
          print('[ExclusiveDrops] 🔍 DEBUG: Found Akhilesh song: "$songTitle"');
          print('[ExclusiveDrops] 🔍 DEBUG: Artist: "$songArtist", UploadedBy: "$songUploadedBy"');
          print('[ExclusiveDrops] 🔍 DEBUG: uploadedBy matches artist: ${songUploadedBy.toLowerCase() == songArtist.toLowerCase()}');
          print('[ExclusiveDrops] 🔍 DEBUG: isSuperfan: ${superfans.any((s) => s.toLowerCase() == songArtist.toLowerCase() || s.toLowerCase() == songUploadedBy.toLowerCase())}');
        }
      }
    } catch (e) {
      print('[ExclusiveDrops] Error in debug method: $e');
    }
  }

  // Temporary method to add superfan relationship for testing
  Future<void> _addSuperfanRelationship() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('[ExclusiveDrops] No authenticated user found');
        return;
      }

      final cosmosService = CosmosRestService();

      // Get current user document
      final users = await cosmosService.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;

      if (userDoc == null) {
        print('[ExclusiveDrops] User document not found');
        return;
      }

      // Get current superfans array
      final currentSuperfans = (userDoc['superfans'] as List<dynamic>? ?? []).cast<String>();

      // First, let's check what artists are available in the Songs container
      final allSongs = await cosmosService.find('Songs');
      final availableArtists = <String>{};

      for (final song in allSongs) {
        final songData = song as Map<String, dynamic>;
        final artist = songData['artist']?.toString() ?? '';
        final uploadedBy = songData['uploadedBy']?.toString() ?? '';

        if (artist.isNotEmpty && uploadedBy.isNotEmpty && artist.toLowerCase() == uploadedBy.toLowerCase()) {
          availableArtists.add(artist);
        }
      }

      print('[ExclusiveDrops] Available artists with matching uploadedBy: $availableArtists');

      // Add the first available artist if not already a superfan
      if (availableArtists.isNotEmpty) {
        final artistToAdd = availableArtists.first;
        if (!currentSuperfans.contains(artistToAdd)) {
          currentSuperfans.add(artistToAdd);

          // Update the user document
          await cosmosService.updateOne(
              'users',
              user.uid,
              {'superfans': currentSuperfans},
              extraHeaders: {'x-ms-documentdb-partitionkey': '["${user.uid}"]'}
          );

          print('[ExclusiveDrops] Successfully added $artistToAdd as superfan');

          // Refresh the UI
          setState(() {});
        } else {
          print('[ExclusiveDrops] Already a superfan of $artistToAdd');
        }
      } else {
        print('[ExclusiveDrops] No artists found with matching username in Songs container');

        // Fallback: Add Akhilesh Charde if no matching artists found
        if (!currentSuperfans.contains('Akhilesh Charde')) {
          currentSuperfans.add('Akhilesh Charde');

          await cosmosService.updateOne(
              'users',
              user.uid,
              {'superfans': currentSuperfans},
              extraHeaders: {'x-ms-documentdb-partitionkey': '["${user.uid}"]'}
          );

          print('[ExclusiveDrops] Successfully added Akhilesh Charde as superfan (fallback)');
          setState(() {});
        }
      }
    } catch (e) {
      print('[ExclusiveDrops] Error adding superfan relationship: $e');
    }
  }

  // New method to fetch artists from uploadedBy field in Songs container only
  Future<List<String>> _fetchAvailableArtists() async {
    try {
      final cosmosService = CosmosRestService();

      // Get all songs from Songs container
      final allSongs = await cosmosService.find('Songs');
      print('[ExclusiveDrops] Found ${allSongs.length} songs in Songs container');

      // Use a Set to avoid duplicates
      final Set<String> artistSet = {};

      for (final song in allSongs) {
        final songData = song as Map<String, dynamic>;
        final uploadedBy = songData['uploadedBy']?.toString() ?? '';

        // Only add non-empty uploadedBy values
        if (uploadedBy.isNotEmpty) {
          artistSet.add(uploadedBy);
        }
      }

      // Convert to list and sort alphabetically
      final List<String> sortedArtists = artistSet.toList()..sort();
      print('[ExclusiveDrops] Found ${sortedArtists.length} available artists from uploadedBy field: $sortedArtists');

      return sortedArtists;
    } catch (e) {
      print('[ExclusiveDrops] Error fetching available artists: $e');
      return [];
    }
  }

  // New method to show artist selection dialog
  Future<void> _showArtistSelectionDialog() async {
    try {
      // Show loading dialog first
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFFEC8136),
            ),
          );
        },
      );

      // Fetch available artists
      final List<String> availableArtists = await _fetchAvailableArtists();

      // Close loading dialog
      if (context.mounted) {
        Navigator.of(context).pop();
      }

      if (availableArtists.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No artists available at the moment'),
              backgroundColor: Color(0xFFEC8136),
            ),
          );
        }
        return;
      }

      // Show artist selection dialog
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text(
                'Select Artists to Follow',
                style: TextStyle(
                  color: Color(0xFF3A1100),
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 300,
                child: ListView.builder(
                  itemCount: availableArtists.length,
                  itemBuilder: (context, index) {
                    final artist = availableArtists[index];
                    return ListTile(
                      title: Text(
                        artist,
                        style: const TextStyle(
                          color: Color(0xFF3A1100),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        color: Color(0xFFEC8136),
                        size: 16,
                      ),
                      onTap: () async {
                        Navigator.of(context).pop(); // Close the dialog
                        await _navigateToArtistDetails(artist);
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Color(0xFF3A1100)),
                  ),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      print('[ExclusiveDrops] Error showing artist selection dialog: $e');
      if (context.mounted) {
        Navigator.of(context).pop(); // Close loading dialog if still open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Method to navigate to artist details
  Future<void> _navigateToArtistDetails(String artistName) async {
    try {
      final cosmosService = CosmosRestService();

      // First, try to find the artist in the artists collection (same as homepage)
      final artists = await cosmosService.find('artists', {'username': artistName});

      Map<String, dynamic>? artistData;
      String? artistImage;

      if (artists.isNotEmpty) {
        // Found in artists collection
        artistData = artists.first;
        artistImage = artistData['profilePicture']?.toString() ?? '';
        print('[ExclusiveDrops] Found artist in artists collection: ${artistData['stageName'] ?? artistData['username']}');
      } else {
        // Try to find in users collection as fallback
        final users = await cosmosService.find('users');

        for (final user in users) {
          final userData = user as Map<String, dynamic>;
          final userName = userData['artistName']?.toString().toLowerCase() ?? '';
          final stageName = userData['stageName']?.toString().toLowerCase() ?? '';
          final username = userData['username']?.toString().toLowerCase() ?? '';
          final targetName = artistName.toLowerCase();

          if (userName == targetName || stageName == targetName || username == targetName) {
            artistData = userData;
            artistImage = userData['profilePicture']?.toString() ?? '';
            print('[ExclusiveDrops] Found artist in users collection: ${userData['stageName'] ?? userData['username']}');
            break;
          }
        }
      }

      // If no artist found, create a basic structure with the name
      if (artistData == null) {
        print('[ExclusiveDrops] No artist data found, creating basic structure for: $artistName');
        artistData = {
          'username': artistName,
          'name': artistName,
          'stageName': artistName,
          'artistName': artistName,
          'id': artistName,
          'bio': 'No bio available',
          'profilePicture': '',
        };
        artistImage = '';
      }

      // Use a default image if no profile picture is available
      if (artistImage == null || artistImage.isEmpty) {
        artistImage = 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?w=400&h=400&fit=crop&crop=center';
      }

      // Ensure artistData is not null at this point
      final finalArtistData = artistData!;
      final finalArtistImage = artistImage!;

      print('[ExclusiveDrops] Navigating to artist details for: $artistName');
      print('[ExclusiveDrops] Artist data: $finalArtistData');
      print('[ExclusiveDrops] Artist image: $finalArtistImage');

      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ArtistDetails(
              artistName: finalArtistData['stageName'] ?? finalArtistData['artistName'] ?? finalArtistData['username'] ?? artistName,
              artistImage: finalArtistImage,
              artistData: finalArtistData,
            ),
          ),
        );
      }
    } catch (e) {
      print('[ExclusiveDrops] Error navigating to artist details: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error navigating to artist details: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }


}

class NewTrendingCard extends StatefulWidget {
  final String imagePath;
  final String songName;
  final String artistName;
  final String musicFileUrl;
  final VoidCallback onBuy;
  final String dropId;
  final Function(String)? onPreviewMessage;
  const NewTrendingCard({
    Key? key,
    required this.imagePath,
    required this.songName,
    required this.artistName,
    required this.musicFileUrl,
    required this.onBuy,
    required this.dropId,
    this.onPreviewMessage,
  }) : super(key: key);

  @override
  State<NewTrendingCard> createState() => _NewTrendingCardState();
}

class _NewTrendingCardState extends State<NewTrendingCard> {
  bool _showCountdown = false;
  int _countdown = 10;
  Timer? _timer;
  bool _isPurchased = false;
  bool _isCheckingPurchase = true;

    void _startPreview() async {
    // Check if another preview is already playing
    if (PreviewManager.hasActivePreview() && !PreviewManager.isPreviewing(widget.dropId)) {
      // Show message that another preview is in progress
      widget.onPreviewMessage?.call('Please wait for the current preview to complete');
      return;
    }

    setState(() {
      _showCountdown = true;
      _countdown = 10;
    });

    // Play preview through MusicPlayerProvider
    final musicPlayerProvider = Provider.of<MusicPlayerProvider>(context, listen: false);
    
    // Set preview mode to prevent auto-play
    musicPlayerProvider.isPreviewMode = true;
    
    musicPlayerProvider.playSong(
      widget.songName,
      widget.artistName,
      widget.imagePath,
      widget.musicFileUrl,
      isExclusiveDropPreview: true,
      songId: widget.dropId,
    );

    // Start preview using PreviewManager (for tracking and preventing multiple previews)
    await PreviewManager.startPreview(
      widget.dropId,
      widget.musicFileUrl,
      (completedDropId) {
        // This callback is called when preview completes
        if (mounted && completedDropId == widget.dropId) {
          setState(() {
            _showCountdown = false;
          });
          // Stop the preview immediately
          musicPlayerProvider.stopPreview();
        }
      },
    );

    // Start countdown timer
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_countdown > 0) {
            _countdown--;
          } else {
            _showCountdown = false;
            timer.cancel();
            // Also stop the preview when countdown reaches zero
            musicPlayerProvider.stopPreview();
          }
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _checkPurchaseStatus();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _checkPurchaseStatus() async {
    try {
      print('[NewTrendingCard] Checking purchase status for dropId: ${widget.dropId}');
      final userPurchasesService = UserPurchasesService();
      final hasPurchased = await userPurchasesService.hasUserPurchasedSong(widget.dropId);
      print('[NewTrendingCard] Purchase status for dropId ${widget.dropId}: $hasPurchased');
      
      if (mounted) {
        setState(() {
          _isPurchased = hasPurchased;
          _isCheckingPurchase = false;
        });
        print('[NewTrendingCard] State updated - isPurchased: $_isPurchased, isCheckingPurchase: $_isCheckingPurchase');
      }
    } catch (e) {
      print('[NewTrendingCard] Error checking purchase status for dropId ${widget.dropId}: $e');
      if (mounted) {
        setState(() {
          _isCheckingPurchase = false;
        });
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF3A1100).withOpacity(0.8),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Image section - takes up most of the space
          Expanded(
            flex: 3,
            child: GestureDetector(
              onTap: _startPreview,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  child: Image.network(
                    widget.imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      print('[NewTrendingCard] Image load error for ${widget.imagePath}: $error');
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFFEC8136).withOpacity(0.8),
                              const Color(0xFF3A1100).withOpacity(0.8),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.music_note,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFFEC8136).withOpacity(0.3),
                              const Color(0xFF3A1100).withOpacity(0.3),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // Text and buttons section - compact layout
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Column(
                children: [
                  // Song title and artist - very compact
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.songName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          widget.artistName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 8,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Buttons section - very compact
                  SizedBox(
                    height: 20,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _showCountdown
                          ? Center(
                        child: Text(
                          '$_countdown s',
                          key: ValueKey('countdown_$_countdown'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      )
                          : Row(
                        key: const ValueKey('buttons'),
                        children: _isCheckingPurchase
                            ? [
                                // Loading state - show spinner in center
                                const Expanded(
                                  child: Center(
                                    child: SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ]
                            : _isPurchased
                                ? [
                                    // Purchased state - show only Play button full width
                                    Expanded(
                                      child: SizedBox(
                                        height: 18,
                                        child: ElevatedButton(
                                          onPressed: () {
                                            // Play the purchased song
                                            final musicPlayerProvider = Provider.of<MusicPlayerProvider>(context, listen: false);
                                            musicPlayerProvider.playSong(
                                              widget.songName,
                                              widget.artistName,
                                              widget.imagePath,
                                              widget.musicFileUrl,
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            backgroundColor: Colors.green,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(3),
                                            ),
                                          ),
                                          child: const Text(
                                            'Play',
                                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ]
                                : [
                                    // Not purchased state - show Preview and Stream buttons
                                    Expanded(
                                      child: SizedBox(
                                        height: 18,
                                        child: ElevatedButton(
                                          onPressed: _startPreview,
                                          style: ElevatedButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            backgroundColor: const Color(0xFFEC8136),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(3),
                                            ),
                                          ),
                                          child: const Text(
                                            'Preview',
                                            style: TextStyle(fontSize: 8),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Expanded(
                                      child: SizedBox(
                                        height: 18,
                                        child: ElevatedButton(
                                          onPressed: widget.onBuy,
                                          style: ElevatedButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            backgroundColor: const Color(0xFFEC8136),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(3),
                                            ),
                                          ),
                                          child: const Text(
                                            'Stream',
                                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                    ),

                                  ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FeaturedDropCard extends StatelessWidget {
  final String imagePath;
  final String songName;
  final String artistName;
  final String musicFileUrl;
  final VoidCallback onTap;

  const FeaturedDropCard({
    Key? key,
    required this.imagePath,
    required this.songName,
    required this.artistName,
    required this.musicFileUrl,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF3A1100).withOpacity(0.8),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Image section - takes up most of the space
          Expanded(
            flex: 3,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  child: Image.network(
                    imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      print('[FeaturedDropCard] Image load error for $imagePath: $error');
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFFEC8136).withOpacity(0.8),
                              const Color(0xFF3A1100).withOpacity(0.8),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.music_note,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFFEC8136).withOpacity(0.3),
                              const Color(0xFF3A1100).withOpacity(0.3),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // Text section - compact layout (same as NewTrendingCard but without buttons)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Column(
                children: [
                  // Song title and artist - very compact
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          songName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          artistName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 8,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}