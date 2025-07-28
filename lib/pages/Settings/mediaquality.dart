import 'package:flutter/material.dart';

class MediaQualityScreen extends StatefulWidget {
  const MediaQualityScreen({super.key});

  @override
  State<MediaQualityScreen> createState() => _MediaQualityScreenState();
}

class _MediaQualityScreenState extends State<MediaQualityScreen> {
  // Audio Wi-Fi streaming quality
  String wifiAudioQuality = 'Automatic';

  // Audio Cellular streaming quality
  String cellularAudioQuality = 'Automatic';

  // Auto-adjust option
  bool autoAdjust = true;

  // Video Wi-Fi streaming quality
  String wifiVideoQuality = 'Automatic';

  // Video Cellular streaming quality
  String cellularVideoQuality = 'Automatic';

  // Download quality
  String downloadQuality = 'Automatic';

  // List of quality options
  final List<String> qualityOptions = [
    'Automatic',
    'Low',
    'Normal',
    'High',
    'Very High',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromRGBO(47, 46, 46, 1),

      appBar: AppBar(
        centerTitle: true,

        backgroundColor: Color.fromRGBO(26, 25, 25, 1),
        title: const Text(
          'Media quality',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Handle back navigation
            Navigator.pop(context);
          },
        ),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Audio Streaming quality',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // Wi-Fi audio streaming quality
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Wi-Fi streaming quality',
              style: TextStyle(color: Colors.white, fontSize: 16,fontWeight: FontWeight.w400),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              'Choose the quality of your audio streaming when you\'re connected to Wi-Fi.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
            ),
          ),
          QualityRadioGroup(
            currentValue: wifiAudioQuality,
            options: qualityOptions,
            onChanged: (value) {
              setState(() {
                wifiAudioQuality = value;
              });
            },
          ),

          // Cellular audio streaming quality
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Cellular streaming quality',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              'Choose the quality of your audio streaming when you\'re using cellular data.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
            ),
          ),
          QualityRadioGroup(
            currentValue: cellularAudioQuality,
            options: qualityOptions,
            onChanged: (value) {
              setState(() {
                cellularAudioQuality = value;
              });
            },
          ),

          // Auto-adjust option
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Auto-adjust',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your app will adjust streaming quality value based on your network bandwidth.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.75,
                  child: Switch(
                    
                    value: autoAdjust,
                    onChanged: (value) {
                      setState(() {
                        autoAdjust = value;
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

          // Video Streaming quality section
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Video Streaming quality',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              'Streaming at a higher video quality uses more data.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
            ),
          ),

          // Wi-Fi video streaming quality
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Wi-Fi streaming quality',
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              'Choose the quality of your video streaming when you\'re connected to Wi-Fi.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
            ),
          ),
          QualityRadioGroup(
            currentValue: wifiVideoQuality,
            options: qualityOptions,
            onChanged: (value) {
              setState(() {
                wifiVideoQuality = value;
              });
            },
          ),

          // Cellular video streaming quality
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Cellular streaming quality',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              'Choose the quality of your video streaming when you\'re using cellular data.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
            ),
          ),
          QualityRadioGroup(
            currentValue: cellularVideoQuality,
            options: qualityOptions,
            onChanged: (value) {
              setState(() {
                cellularVideoQuality = value;
              });
            },
          ),

          const Divider(color: Colors.grey, height: 24, thickness: 0.5),

          // Download quality section
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Download quality',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              'Higher quality downloads take up more space.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
            ),
          ),
          SizedBox(height: 5,),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Audio downloads',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight:FontWeight.w500 ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Text(
              'Choose the quality of all your audio downloads.',
              style: TextStyle(color: Colors.white, fontSize: 12,fontWeight: FontWeight.w400),
            ),
          ),
          QualityRadioGroup(
            currentValue: downloadQuality,
            options: qualityOptions,
            onChanged: (value) {
              setState(() {
                downloadQuality = value;
              });
            },
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class QualityRadioGroup extends StatelessWidget {
  final String currentValue;
  final List<String> options;
  final ValueChanged<String> onChanged;

  const QualityRadioGroup({
    super.key,
    required this.currentValue,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children:
          options.map((option) {
            return InkWell(
              onTap: () => onChanged(option),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    
                    Text(
                      option,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    Radio<String>(
                      value: option,
                      groupValue: currentValue,
                      onChanged: (value) => onChanged(value!),
                      activeColor: const Color(0xFFEC8136),
                    ),
                    
                  ],
                ),
              ),
            );
          }).toList(),
    );
  }
}
