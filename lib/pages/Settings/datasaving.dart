import 'package:flutter/material.dart';

class DataSavingOfflineScreen extends StatefulWidget {
  const DataSavingOfflineScreen({super.key});

  @override
  State<DataSavingOfflineScreen> createState() =>
      _DataSavingOfflineScreenState();
}

class _DataSavingOfflineScreenState extends State<DataSavingOfflineScreen> {
  // Data Saver settings
  String dataSaverMode = "automatic"; // "off", "automatic", "on"

  // Download settings
  bool downloadsOverCellular = true;
  bool audioOnlyDownloadsForPodcasts = true;
  bool audioOnlyStreamingForPodcasts = true;

  // Storage values
  final int otherSpace = 863;
  final int webappDownloads = 28;
  final int audioCache = 13;
  final double freeSpace = 52.2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromRGBO(47, 46, 46, 1),
      appBar: AppBar(
        backgroundColor: Color.fromRGBO(26, 25, 25, 1),
        elevation: 0,
        title: const Text(
          'Data-saving and offline',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w400,
            fontSize: 16,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {Navigator.pop(context);
            // Handle back navigation
          },
        ),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 16),

          // Data Saver Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Data Saver',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose if you\'d like to optimize your data usage. "On" lowers streaming quality and disables other features that use a lot of data to save your premium.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 16),
                _buildRadioOption("automatic", "Automatic"),
                _buildRadioOption("off", "Off"),
                _buildRadioOption("on", "On"),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Downloads and streaming section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Downloads and streaming',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // Downloads over cellular
                _buildSwitchOption(
                  title: 'Downloads over cellular',
                  subtitle:
                      'Downloads start or continue when you\'re not connected to Wi-Fi',
                  value: downloadsOverCellular,
                  onChanged: (value) {
                    setState(() {
                      downloadsOverCellular = value;
                    });
                  },
                ),

                // Audio-only downloads for podcasts
                _buildSwitchOption(
                  title: 'Audio-only downloads for video podcasts',
                  subtitle:
                      'Only the audio part when you download video podcasts',
                  value: audioOnlyDownloadsForPodcasts,
                  onChanged: (value) {
                    setState(() {
                      audioOnlyDownloadsForPodcasts = value;
                    });
                  },
                ),

                // Audio-only streaming for podcasts
                _buildSwitchOption(
                  title: 'Audio-only streaming for video podcasts',
                  subtitle:
                      'Only the audio plays by default when you\'re not connected to Wi-Fi',
                  value: audioOnlyStreamingForPodcasts,
                  onChanged: (value) {
                    setState(() {
                      audioOnlyStreamingForPodcasts = value;
                    });
                  },
                ),

                const SizedBox(height: 10),

                // Note about video never streaming
                const Text(
                  'Video is never streamed when the WebRadio app is running in the background',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Storage section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Storage',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // Storage breakdown text
                const Text(
                  'Storage breakdown',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),

                const SizedBox(height: 12),

                // Storage indicator bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: 0.85,
                    backgroundColor: Colors.grey[800],
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFFEC8136),
                    ),
                    minHeight: 6,
                  ),
                ),

                const SizedBox(height: 16),

                // Storage breakdown items
                _buildStorageItem('Other space', '$otherSpace MB', Colors.grey),
                _buildStorageItem(
                  'WebRadio downloads',
                  '$webappDownloads MB',
                  Color(0xFFEC8136),
                ),
                _buildStorageItem(
                  'Audio cache',
                  '$audioCache MB',
                  Colors.purple,
                ),
                _buildStorageItem('Free', '$freeSpace MB', Colors.white),

                const SizedBox(height: 24),

                // Remove all downloads button

                // Clear cache button
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Remove all downloads section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Remove all downloads',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Remove all spotify content you\'re downloaded to free up space.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 20),
                        ElevatedButton(
                          onPressed: () {
                            // Handle remove action
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:  const Color(0xFFEC8136),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            minimumSize: const Size(90, 36),
                          ),
                          child: const Text(
                            'Remove',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Clear Cache section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Clear Cache',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Free up space by clearing you data.(Your downloads won\'t be removed.)',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 20),

                        ElevatedButton(
                          onPressed: () {
                            // Handle clear action
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:  const Color(0xFFEC8136),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            minimumSize: const Size(90, 36),
                          ),
                          child: const Text(
                            'Clear',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // Helper method to build radio options
  Widget _buildRadioOption(String value, String label) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
        Radio(
          value: value,
          groupValue: dataSaverMode,
          onChanged: (newValue) {
            setState(() {
              dataSaverMode = newValue.toString();
            });
          },
          activeColor: const Color(0xFFEC8136),
          fillColor: MaterialStateProperty.resolveWith<Color>((
            Set<MaterialState> states,
          ) {
            return const Color(0xFFEC8136);
          }),
        ),
      ],
    );
  }

  // Helper method to build switch options
  Widget _buildSwitchOption({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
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

  // Helper method to build storage item
  Widget _buildStorageItem(String label, String value, Color dotColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          Text(value, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }
}
