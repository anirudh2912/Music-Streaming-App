import 'package:flutter/material.dart';
import 'package:websonix/pages/exclusive_drops.dart';
import 'package:websonix/pages/homepage.dart';
import '../pages/artist_details.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';
import '../components/music_player_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/services/user_purchases_service.dart';
import 'package:websonix/pages/exclusive_drops/unlock_exclusive_drops_screen.dart';
import 'package:websonix/services/webs_token_service.dart';

class TabbedHomepage extends StatefulWidget {
  const TabbedHomepage({super.key});

  @override
  State<TabbedHomepage> createState() => _TabbedHomepageState();
}

class _TabbedHomepageState extends State<TabbedHomepage> {
  int _selectedTabIndex = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 16), // Add spacing from top
              // Custom Tab Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _buildTab(0, 'All'),
                    const SizedBox(width: 8),
                    _buildTab(1, 'Music'),
                    const SizedBox(width: 8),
                    _buildTab(2, 'Exclusive Drops'),
                  ],
                ),
              ),
              // Tab Content (Existing Homepage Content)
              Expanded(
                child: _getTabContent(),
              ),

              Consumer<MusicPlayerProvider>(
                builder: (context, musicPlayer, _) {
                  if (musicPlayer.currentSongName != null &&
                      musicPlayer.currentUsername != null &&
                      musicPlayer.currentImageUrl != null &&
                      musicPlayer.currentMusicFileUrl != null) {
                    return Padding(
                      padding: EdgeInsets.only(left: 0, right: 0, bottom: 0),
                      child: MusicPlayerBar(
                        lyrics: musicPlayer.lyrics!,
                        songName: musicPlayer.currentSongName!,
                        artistName: musicPlayer.currentUsername!,
                        imageUrl: musicPlayer.currentImageUrl!,
                        musicFileUrl: musicPlayer.currentMusicFileUrl!,
                        audioPlayer: musicPlayer.audioPlayer,
                        songId: musicPlayer.currentSongId,
                        username: musicPlayer.currentUsername!,
                        isExclusiveDropPreview:
                            musicPlayer.isExclusiveDropPreview,
                        onBuyBundle: musicPlayer.exclusiveDropSongId != null
                            ? () => _handleExclusiveDropPurchase(context)
                            : null,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Custom tab widget
  Widget _buildTab(int index, String label) {
    final bool isSelected = _selectedTabIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEC8136) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? null
              : Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  // Get content for the selected tab
  Widget _getTabContent() {
    if (_selectedTabIndex == 0) {
      // All tab content
      return Homepage();
    } else if (_selectedTabIndex == 1) {
      // Music tab content
      return Homepage();
    } else if (_selectedTabIndex == 2) {
      return ExclusiveDrops();
    }
    return Homepage();
  }

  // Handle exclusive drop purchase from music player
  void _handleExclusiveDropPurchase(BuildContext context) async {
    final musicPlayer =
        Provider.of<MusicPlayerProvider>(context, listen: false);

    if (musicPlayer.exclusiveDropSongId == null) {
      return;
    }

    final songName = musicPlayer.currentSongName!;
    final artistName = musicPlayer.currentUsername!;
    final imageUrl = musicPlayer.currentImageUrl!;
    final musicFileUrl = musicPlayer.currentMusicFileUrl!;
    final songId = musicPlayer.exclusiveDropSongId!;

    print(
        '[TabbedHomepage] _handleExclusiveDropPurchase called with songId: $songId');

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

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
        return AlertDialog(
          title: const Text('Confirm Purchase'),
          content: const Text('Use one exclusive coin to buy 1 stream?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _processPurchase(context, songName, artistName, imageUrl,
                    musicFileUrl, songId);
              },
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }

  void _showBuyMoreCoinsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Insufficient Coins'),
          content: const Text(
              'You don\'t have enough exclusive coins. Would you like to buy more?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Navigate to UnlockExclusiveDropsScreen to buy coins
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UnlockExclusiveDropsScreen(),
                  ),
                );
              },
              child: const Text('Buy Coins'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _processPurchase(
      BuildContext context,
      String songName,
      String artistName,
      String imageUrl,
      String musicFileUrl,
      String songId) async {
    BuildContext? dialogContext;

    // Show loading indicator
    showDialog(
      context: context,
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
      print(
          '[TabbedHomepage] Adding purchase to User_Purchases: $songName by $artistName');
      await userPurchasesService.addPurchase(
        songId: songId,
        songTitle: songName,
        artistName: artistName,
        coverImageUrl: imageUrl,
        musicFileUrl: musicFileUrl,
        cost: 1, // 1 exclusive coin
      );
      print('[TabbedHomepage] Purchase added successfully');

      // Close loading indicator
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.of(dialogContext!).pop();
      }

      // Update the music player provider to play the full song
      if (context.mounted) {
        print('Attempting to play full song with musicFileUrl: $musicFileUrl');

        Provider.of<MusicPlayerProvider>(context, listen: false).playSong(
          songName,
          artistName,
          imageUrl,
          musicFileUrl,
          isExclusiveDropPreview: false, // Now playing full song, not preview
        );
      }

      // Show success message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchase successful! Now playing full song.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print("Error during purchase: $e");
      // Close loading indicator even if there's an error
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.of(dialogContext!).pop();
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text('Error: $e'),
          ),
        );
      }
    }
  }

  Future<void> _deductCoin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final cosmosService = CosmosRestService();
    final users = await cosmosService.find('users', {'uid': user.uid});
    final userDoc = users.isNotEmpty ? users.first : null;

    if (userDoc != null) {
      int currentCoins = userDoc['exclusive_coins'] ?? 0;
      if (currentCoins > 0) {
        // Check if user has enough WEBS tokens before proceeding
        const int websTokensToDeduct = 1;
        int currentWebsBalance =
            await WebsTokenService.getUserWebsBalance(user.uid);

        if (currentWebsBalance < websTokensToDeduct) {
          print('[TabbedHomepage] Insufficient WEBS tokens');
          return;
        }

        // First deduct the exclusive coin
        await cosmosService.updateOne('users', userDoc['id'], {
          'exclusive_coins': currentCoins - 1,
        });
        print(
            '[TabbedHomepage] Exclusive coin deducted successfully. New balance: ${currentCoins - 1}');

        // Now deduct WEBS tokens
        bool websDeductionSuccess = await WebsTokenService.deductWebsTokens(
            user.uid, websTokensToDeduct);

        if (!websDeductionSuccess) {
          // Rollback exclusive coin deduction if WEBS token deduction fails
          await cosmosService.updateOne('users', userDoc['id'], {
            'exclusive_coins': currentCoins,
          });
          print(
              '[TabbedHomepage] Failed to deduct WEBS tokens. Transaction rolled back.');
        } else {
          print('[TabbedHomepage] WEBS token deducted successfully');
          print(
              '[TabbedHomepage] Both exclusive coin and WEBS token deducted successfully');
        }
      }
    }
  }
}
