import 'package:flutter/material.dart';
import 'package:websonix/pages/Aidj/ai_dj_mood_selection.dart'; // Import MoodSelectionScreen

class AiDjScreen extends StatelessWidget {
  const AiDjScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100), // Top color from Figma
              Color(0xFF000000), // Bottom color from Figma
            ],
          ),
        ),
        child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('lib/assets/dj.png'),
            SizedBox(height: 20),
            Text(
              'AI DJ',
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900),
            ),
            Text(
              'Your mood your DJ',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
            Text(
              'Tell your mood and your favourite dj is set to play',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MoodSelectionScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFEC8136), // Updated to Figma orange
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                'Got It',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}