import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:websonix/pages/exclusive_drops/unlock_exclusive_drops_screen.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';

class ExclusiveDrops extends StatelessWidget {
  const ExclusiveDrops({super.key});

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
          color: const Color(0xFF14082B),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding, vertical: verticalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Featured Drops Section
                  Container(
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 58, 29, 104),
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
                        Row(
                          children: [
                            Expanded(
                              child: _buildFeaturedCard(
                                'lib/assets/chaleya.png',
                                context,
                              ),
                            ),
                            SizedBox(
                                width:
                                    screenWidth * 0.025), // Responsive spacing
                            Expanded(
                              child: _buildFeaturedCard(
                                'lib/assets/chaleya.png',
                                context,
                              ),
                            ),
                          ],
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
                  SizedBox(
                    height: 360, // Set a fixed height to prevent overflow
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('nfts')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          print('Error fetching data: ${snapshot.error}');
                          return const Center(
                              child: Text('Something went wrong'));
                        }
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        final docs = snapshot.data?.docs ?? [];
                        print('Fetched ${docs.length} documents');

                        if (docs.isEmpty) {
                          return const Center(
                              child: Text('No trending drops available'));
                        }

                        return GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 0.75,
                          ),
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final data =
                                docs[index].data() as Map<String, dynamic>;
                            String imagePath = data['metadata']['image'] ??
                                'lib/assets/default_image.png'; // Fetch image from metadata
                            final name = data['metadata']['name'] ??
                                'Unknown'; // Fetch name from metadata
                            final artistName = data['metadata']['artist'] ??
                                'Unknown Artist'; // Fetch artist from metadata
                            final musicFileUrl = data['musicFileUrl'] ??
                                'lib/assets/default_music.mp3'; // Fetch music file URL from properties

                            // Check for IPFS URL and replace it
                            if (imagePath.startsWith('ipfs://')) {
                              imagePath = imagePath.replaceFirst(
                                  'ipfs://', 'https://ipfs.io/ipfs/');
                            }

                            print('Image Path: $imagePath'); // Debugging line
                            print('Name: $name'); // Debugging line
                            print('Artist: $artistName'); // Debugging line
                            print(
                                'Music File URL: $musicFileUrl'); // Debugging line

                            return TrendingCard(
                              imagePath: imagePath,
                              name: name,
                              songName: name,
                              artistName: artistName,
                              musicFileUrl: musicFileUrl,
                              onBuy: () => _confirmPurchase(context, name,
                                  artistName, imagePath, musicFileUrl),
                            );
                          },
                        );
                      },
                    ),
                  ),

                  // Bottom spacing
                  SizedBox(height: screenHeight * 0.025), // Responsive spacing
                ],
              ),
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
                    color: Colors.purple.withOpacity(0.5),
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
                        color: Colors.purple.withOpacity(0.5),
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

  Widget _buildTrendingCard(String imagePath) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 58, 29, 104),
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

      final userDoc =
          FirebaseFirestore.instance.collection('users').doc(user.uid);

      // Using a transaction for more reliable updates
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentSnapshot snapshot = await transaction.get(userDoc);

        if (!snapshot.exists) {
          throw Exception("User document does not exist");
        }

        // Cast the data to Map<String, dynamic>
        Map<String, dynamic> userData = snapshot.data() as Map<String, dynamic>;
        int currentCoins = userData['exclusive_coins'] ?? 0;

        if (currentCoins <= 0) {
          throw Exception("Insufficient coins");
        }

        transaction.update(userDoc, {'exclusive_coins': currentCoins - 1});
      });

      print("Coin deducted successfully");
    } catch (e) {
      print("Error in _deductCoin: $e");
      throw e; // Re-throw to be caught by the calling function
    }
  }

  void _confirmPurchase(BuildContext context, String songName,
      String artistName, String imageUrl, String musicFileUrl) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc =
        FirebaseFirestore.instance.collection('users').doc(user.uid);
    final userData = await userDoc.get();
    int exclusiveCoins = userData.data()?['exclusive_coins'] ?? 0;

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
                    context, songName, artistName, imageUrl, musicFileUrl);
              },
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _processPurchase(BuildContext originalContext, String songName,
      String artistName, String imageUrl, String musicFileUrl) async {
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
        ScaffoldMessenger.of(originalContext).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class TrendingCard extends StatefulWidget {
  final String imagePath;
  final String name;
  final String songName;
  final String artistName;
  final String musicFileUrl;
  final VoidCallback onBuy;

  const TrendingCard({
    Key? key,
    required this.imagePath,
    required this.name,
    required this.songName,
    required this.artistName,
    required this.musicFileUrl,
    required this.onBuy,
  }) : super(key: key);

  @override
  State<TrendingCard> createState() => _TrendingCardState();
}

class _TrendingCardState extends State<TrendingCard> {
  bool _showCountdown = false;
  int _countdown = 10;
  Timer? _timer;
  AudioPlayer _audioPlayer = AudioPlayer();

void _startPreview() async {
  setState(() {
    _showCountdown = true;
    _countdown = 10;
  });

  // Play the song from the musicFileUrl using UrlSource
  await _audioPlayer.play(UrlSource(widget.musicFileUrl)); // Use UrlSource

  // Stop the song after 10 seconds
  Future.delayed(const Duration(seconds: 10), () {
    _audioPlayer.stop(); // Stop the song
    setState(() {
      _showCountdown = false; // Hide the countdown
    });
  });

  _timer?.cancel();
  _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
    setState(() {
      if (_countdown > 0) {
        _countdown--;
      } else {
        _showCountdown = false;
        timer.cancel();
      }
    });
  });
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

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 58, 29, 104),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Image.network(
              widget.imagePath,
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
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _showCountdown
                  ? Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        '$_countdown s',
                        key: const ValueKey('countdown'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Row(
                      key: const ValueKey('buttons'),
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          flex: 10, // 2 parts of available space
                          child: ElevatedButton(
                            onPressed: _startPreview,
                            child: const Text('Preview',
                                style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  horizontal:
                                      8), // Increased horizontal padding
                              minimumSize: Size(0, 30),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          flex: 7, // 1 part of available space
                          child: ElevatedButton(
                            onPressed: widget.onBuy,
                            child: const Text('Stream',
                                style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(horizontal: 0),
                              minimumSize: Size(0, 30),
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
