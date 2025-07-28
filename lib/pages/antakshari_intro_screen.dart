import 'package:flutter/material.dart';
import 'antakshari_home_screen.dart';

class AntakshariIntroScreen extends StatelessWidget {
  const AntakshariIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Image
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Image.asset(
                    'lib/assets/antakshari_intro.png',
                    width: 300,
                  ),
                ),

                const SizedBox(height: 30),

                // Heading
                const Text(
                  'WELCOME TO A\nWORLD OF MUSIC',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),

                const SizedBox(height: 15),

                // Subheading
                const Text(
                  'Unlock the Secrets of Music! 🎧\nAre You a True Audiophile?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 40),

                // Next Button
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => AntakshariScreen()),
                    );
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFEC8136), // orange background
                    padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 12.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50.0), // optional: rounded corners
                    ),
                  ),
                  child: const Text(
                    'Next',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
