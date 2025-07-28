import 'package:flutter/material.dart';

class PlaybackSettingsScreen extends StatefulWidget {
  const PlaybackSettingsScreen({super.key});

  @override
  State<PlaybackSettingsScreen> createState() => _PlaybackSettingsScreenState();
}

class _PlaybackSettingsScreenState extends State<PlaybackSettingsScreen> {
  // Settings states
  bool gaplessPlayback = true;
  bool automix = true;
  double crossfadeValue = 0.5;
  bool autoplay = true;
  bool monoAudio = true;
  bool deviceBroadcast = true;
  bool equalizer = true;
  bool volumeControl = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromRGBO(47, 46, 46, 1),
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Color.fromRGBO(26, 25, 25, 1),

        title: const Text(
          'Playback',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Track transition',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SettingsSwitchTile(
            title: 'Gapless playback',
            subtitle:
                'Remove any gaps or pauses that may occur in between tracks.',
            value: gaplessPlayback,
            onChanged: (value) {
              setState(() {
                gaplessPlayback = value;
              });
            },
          ),
          SettingsSwitchTile(
            title: 'Automix',
            subtitle:
                'Allow seamless transition between songs in certain playlists.',
            value: automix,
            onChanged: (value) {
              setState(() {
                automix = value;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Crossfade',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Adjust the length of fading and overlap in between tracks',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('0s', style: TextStyle(color: Colors.grey)),
                    Expanded(
                      child: Slider(
                        value: crossfadeValue,
                        onChanged: (value) {
                          setState(() {
                            crossfadeValue = value;
                          });
                        },
                        activeColor: Colors.white,
                        inactiveColor: Colors.grey,
                      ),
                    ),
                    const Text('12s', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ),
          const Divider(color: Colors.grey, height: 32),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Listening Controls',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SettingsSwitchTile(
            title: 'Autoplay',
            subtitle:
                'Similar content will play when what you\'re listening to ends.',
            value: autoplay,
            onChanged: (value) {
              setState(() {
                autoplay = value;
              });
            },
          ),
          SettingsSwitchTile(
            title: 'Mono audio',
            subtitle: 'Left and right speakers play the same audio.',
            value: monoAudio,
            onChanged: (value) {
              setState(() {
                monoAudio = value;
              });
            },
          ),
          SettingsSwitchTile(
            title: 'Device broadcast Status',
            subtitle:
                'Allow other apps on your devices to show what you\'re listening to.',
            value: deviceBroadcast,
            onChanged: (value) {
              setState(() {
                deviceBroadcast = value;
              });
            },
          ),
          SettingsSwitchTile(
            title: 'Equalizer',
            subtitle:
                'Adjust different frequencies to enhance your audio experience.',
            value: equalizer,
            onChanged: (value) {
              setState(() {
                equalizer = value;
              });
            },
          ),
          SettingsSwitchTile(
            title: 'Volume Control',
            subtitle: 'Sets the same loudness level for all tracks.',
            value: volumeControl,
            onChanged: (value) {
              setState(() {
                volumeControl = value;
              });
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class SettingsSwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const SettingsSwitchTile({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
}
