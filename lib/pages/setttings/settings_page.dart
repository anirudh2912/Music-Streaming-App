import 'package:flutter/material.dart';
import 'package:websonix/components/premium_button_appbar.dart';
import 'package:websonix/pages/Settings/about.dart';
import 'package:websonix/pages/Settings/account.dart';
import 'package:websonix/pages/Settings/contentdispaly.dart';
import 'package:websonix/pages/Settings/datasaving.dart';
import 'package:websonix/pages/Settings/mediaquality.dart';
import 'package:websonix/pages/Settings/playback.dart';
import 'package:websonix/pages/Settings/privacyandsocial.dart';
import 'package:websonix/pages/settings/notification_settings_screen.dart';
import 'package:websonix/pages/superListenerScreen.dart';
import 'package:provider/provider.dart';
import '../../providers/music_player_provider.dart';
import '../../components/music_player_bar.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MusicPlayerProvider>(
      builder: (context, musicPlayer, child) {
        return Scaffold(
          backgroundColor: const Color(0xFF2F2E2E),
          appBar: AppBar(
            backgroundColor: const Color(0xFF2F2E2E),
            title: const Text(
              'Settings',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
            actions: [
              Text(
                'Free Account',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 14,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SafeArea(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: Column(
                      children: [
                        // Premium Button
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SuperlistenerScreen(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              minimumSize: const Size(double.infinity, 44),
                            ),
                            child: const Text(
                              'Go Premium',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),

                        // Menu Items
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => AccountScreen(),));
                          },
                          icon: Icons.person_outline,
                          title: 'Account',
                          subtitle: 'Username',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => ContentDisplayScreen(),));
                          },
                          icon: Icons.play_arrow,
                          title: 'Content and Display',
                          subtitle: 'Username',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => PlaybackSettingsScreen(),));
                          },
                          icon: Icons.play_circle_outline,
                          title: 'Playback',
                          subtitle: 'Autoplay',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => PrivacyAndSocialPage(),));
                          },
                          icon: Icons.lock_outline,
                          title: 'Privacy and Social',
                          subtitle: 'Recently played artist',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationSettingsScreen()));
                          },
                          icon: Icons.notifications_none,
                          title: 'Notifications',
                          subtitle: 'Manage app notifications',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => DataSavingOfflineScreen(),));
                          },
                          icon: Icons.signal_cellular_alt_outlined,
                          title: 'Data Saving',
                          subtitle: 'Make songs available offline',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                          },
                          icon: Icons.devices,
                          title: 'Apps and Devices',
                          subtitle: 'tuenix connect control',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => MediaQualityScreen(),));
                          },
                          icon: Icons.equalizer,
                          title: 'Media Quality',
                          subtitle: 'Wifi streaming quality',
                        ),
                        _buildSettingsItem(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => AboutScreen(),));
                          },
                          icon: Icons.info_outline,
                          title: 'About',
                          subtitle: 'Privacy Policy',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              // Music Player Bar
              if (musicPlayer.currentSongName != null &&
                  musicPlayer.currentUsername != null &&
                  musicPlayer.currentImageUrl != null &&
                  musicPlayer.currentMusicFileUrl != null)
                MusicPlayerBar(
                  lyrics: musicPlayer.lyrics!,
                  songName: musicPlayer.currentSongName!,
                  artistName: musicPlayer.currentUsername!,
                  imageUrl: musicPlayer.currentImageUrl!,
                  musicFileUrl: musicPlayer.currentMusicFileUrl!,
                  audioPlayer: musicPlayer.audioPlayer,
                  songId: musicPlayer.currentSongId,
                  username: musicPlayer.currentUsername!,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSettingsItem({
    VoidCallback? onTap,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: 32),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
