import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:websonix/pages/exclusive_drops.dart';
import 'package:websonix/pages/homepage.dart';
import '../pages/artist_details.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';
import '../components/music_player_bar.dart';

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
                  // Only show the player bar if a song is set and properly initialized
                  if (musicPlayer.currentSongName != null &&
                      musicPlayer.currentArtistName != null &&
                      musicPlayer.currentImageUrl != null &&
                      musicPlayer.currentMusicFileUrl != null) {
                    return Positioned(
                      left: 16,
                      right: 16,
                      bottom: 60,
                      child: MusicPlayerBar(
                        lyrics: musicPlayer.lyrics!,
                        songName: musicPlayer.currentSongName!,
                        artistName: musicPlayer.currentArtistName!,
                        imageUrl: musicPlayer.currentImageUrl!,
                        musicFileUrl: musicPlayer.currentMusicFileUrl!,
                        audioPlayer: musicPlayer.audioPlayer,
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
          color: isSelected ? const Color(0xFF1E1637) : Colors.transparent,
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
}
  