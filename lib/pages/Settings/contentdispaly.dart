import 'package:flutter/material.dart';

class ContentDisplayScreen extends StatefulWidget {
  const ContentDisplayScreen({super.key});

  @override
  State<ContentDisplayScreen> createState() => _ContentDisplayScreenState();
}

class _ContentDisplayScreenState extends State<ContentDisplayScreen> {
  // Settings states
  bool canvaEnabled = true;
  bool explicitContentAllowed = true;
  bool showUnplayableSongs = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromRGBO(47, 46, 46, 1),
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Color.fromRGBO(26, 25, 25, 1),
        title: const Text('Content and display',style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back,color: Colors.white,),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Content preferences',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          // Languages for music
          ListTile(
            title: const Text(
              'Languages for music',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
            subtitle: const Text(
              'Set your preferred language for music recommendations.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
            onTap: () {
              // Navigate to language selection screen
            },
          ),
          
          // Canvas setting
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Canvas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Display short, looping visuals on the Now playing view',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.7,
                  child: Switch(
                    value: canvaEnabled,
                    onChanged: (value) {
                      setState(() {
                        canvaEnabled = value;
                      });
                    },
                    activeColor: Colors.white,
                    activeTrackColor: const Color(0xFFEC8136),
                  ),
                ),
              ],
            ),
          ),
          
          // Allow explicit content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Allow explicit Content',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Explicit content (labeled with the E tag) is playable',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.7,
                  child: Switch(
                    value: explicitContentAllowed,
                    onChanged: (value) {
                      setState(() {
                        explicitContentAllowed = value;
                      });
                    },
                    activeColor: Colors.white,
                    activeTrackColor: const Color(0xFFEC8136),
                  ),
                ),
              ],
            ),
          ),
          
          // Show unplayable songs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Show unplayable Songs',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Songs that aren\'t available are still visible',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.7,
                  child: Switch(
                    value: showUnplayableSongs,
                    onChanged: (value) {
                      setState(() {
                        showUnplayableSongs = value;
                      });
                    },
                    activeColor: Colors.white,
                    activeTrackColor: const Color(0xFFEC8136),
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(color: Colors.grey, height: 24, thickness: 0.5),
          
          // Display preferences section
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Display preferences',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          // App language
          ListTile(
            title: const Text(
              'App language',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
            subtitle: const Text(
              'Set your default language for web/app, app, plus notification and emails.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
            onTap: () {
              // Navigate to app language selection screen
            },
          ),
          
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}