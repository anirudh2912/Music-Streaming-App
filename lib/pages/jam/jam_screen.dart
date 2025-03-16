import 'package:flutter/material.dart';
import 'package:websonix/pages/jam/jam_room_screen.dart';

class JamScreen extends StatelessWidget {
  const JamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1134), // Dark purple background
      body: Column(
        children: [
          // Top circle pattern
          Container(
            height: MediaQuery.of(context).size.height * 0.3,
            child: _buildCirclePattern(),
          ),

          // Spacer
          const Spacer(),

          // Text content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30.0),
            child: Column(
              children: [
                const Text(
                  "Start a Jam",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  "Listen songs together",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 30),
                Text(
                  "Invite your friends and add song together in real time from anywhere they live.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Spacer
          const Spacer(),

          // Bottom button
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 80.0, vertical: 40.0),
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (context) => JamRoomScreen()));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF38B8), // Bright pink
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text(
                "Got it!",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          // Bottom blurred people silhouettes - represented as a dark container
          Container(
            height: 60,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  const Color(0xFF1A1134),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Method to create the circle pattern
  Widget _buildCirclePattern() {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
      ),
      itemCount: 8, // 4x4 grid
      itemBuilder: (context, index) {
        // Specific pattern of larger and smaller circles
        bool isLarger = index == 0 || index == 2 || index == 5 || index == 7;

        return Center(
          child: Container(
            width: isLarger ? 70.0 : 40.0,
            height: isLarger ? 70.0 : 40.0,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}

// To use this screen, you can simply call:
// Navigator.push(context, MaterialPageRoute(builder: (context) => StartAJamScreen()));
