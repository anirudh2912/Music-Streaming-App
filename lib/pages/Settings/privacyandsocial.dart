import 'package:flutter/material.dart';

class PrivacyAndSocialPage extends StatefulWidget {
  const PrivacyAndSocialPage({super.key});

  @override
  State<PrivacyAndSocialPage> createState() => _PrivacyAndSocialPageState();
}

class _PrivacyAndSocialPageState extends State<PrivacyAndSocialPage> {
  bool recentlyPlayed = true;
  bool listeningActivity = false;
  bool privateSession = true;
  bool followersVisibility = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromRGBO(47, 46, 46, 1),
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Color.fromRGBO(26, 25, 25, 1),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Privacy and Social',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        elevation: 0,
      ),
      body: ListView(
        children: [
          _buildSection(
            title: 'Listening activity',
            children: [
              _buildSwitchTile(
                title: 'Recently played artist',
                subtitle:
                    'People can see who you recently listened to on your profile.',
                value: recentlyPlayed,
                onChanged: (val) => setState(() => recentlyPlayed = val),
              ),
              _buildSwitchTile(
                title: 'Listening activity',
                subtitle:
                    'Your followers can see what you\'re listening to in real time.',
                value: listeningActivity,
                onChanged: (val) => setState(() => listeningActivity = val),
              ),
              _buildSwitchTile(
                title: 'Private Session',
                subtitle:
                    'Temporarily hides your listening activity from your followers.',
                value: privateSession,
                onChanged: (val) => setState(() => privateSession = val),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                child: Text(
                  'Private session automatically ends after 6 hours.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ),
            ],
          ),
          _buildSection(
            title: 'Profile visibility',
            children: [
              _buildSwitchTile(
                title: 'Followers and Following',
                subtitle:
                    'On your profile, people can see who\'s following you and who you\'re following.',
                value: followersVisibility,
                onChanged: (val) => setState(() => followersVisibility = val),
              ),
              ListTile(
                title: Text(
                  'Blocked users',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  'Manage who you\'re blocked from viewing your profile.',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white,
                  size: 16,
                ),
                onTap: () {},
              ),
            ],
          ),
          _buildSection(
            title: 'Social features',
            children: [
              ListTile(
                title: Text(
                  'Jam access with Bluetooth',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  'Use Bluetooth to connect to nearby devices and listen along with others.',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
                trailing: ElevatedButton(
                  onPressed: () {},
                  child: Text('Learn How'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEC8136),
                    foregroundColor: Colors.white,
                    shape: StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),

          Center(
            child: Text(
              'View more options on the Account privacy page on this web.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.7,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.white,
              activeTrackColor: const Color(0xFFEC8136),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12.0,
                  horizontal: 14,
                ),
                child: Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              ...children,
            ],
          ),
        ),
        Divider(color: Colors.grey.shade800),
      ],
    );
  }
}
