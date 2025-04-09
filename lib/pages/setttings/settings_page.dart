import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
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
      body: SafeArea(
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: Column(
            children: [
             
            
              // Premium Button
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: OutlinedButton(
                  onPressed: () {},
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
                icon: Icons.person_outline,
                title: 'Account',
                subtitle: 'Username',
              ),
              _buildSettingsItem(
                icon: Icons.play_arrow,
                title: 'Content and Display',
                subtitle: 'Username',
              ),
              _buildSettingsItem(
                icon: Icons.play_circle_outline,
                title: 'Playback',
                subtitle: 'Autoplay',
              ),
              _buildSettingsItem(
                icon: Icons.lock_outline,
                title: 'Privacy and Social',
                subtitle: 'Recently played artist',
              ),
              _buildSettingsItem(
                icon: Icons.notifications_none,
                title: 'Notification',
                subtitle: 'Push+Email',
              ),
              _buildSettingsItem(
                icon: Icons.devices,
                title: 'Apps and Devices',
                subtitle: 'Spotify connect control',
              ),
              _buildSettingsItem(
                icon: Icons.equalizer,
                title: 'Media Quality',
                subtitle: 'Wifi streaming quality',
              ),
              _buildSettingsItem(
                icon: Icons.info_outline,
                title: 'About',
                subtitle: 'Privacy Policy',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      onTap: () {},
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
