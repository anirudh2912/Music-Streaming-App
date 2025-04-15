import 'package:flutter/material.dart';
import 'package:websonix/pages/setup_antakshari_room.dart';

class AntakshariScreen extends StatefulWidget {
  const AntakshariScreen({super.key});

  @override
  State<AntakshariScreen> createState() => _AntakshariScreenState();
}

class _AntakshariScreenState extends State<AntakshariScreen> {
  bool isAntakshariSelected = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),

            // /// Tab Toggle
            // Row(
            //   mainAxisAlignment: MainAxisAlignment.center,
            //   children: [
            //     _buildTabButton("Antakshari", isAntakshariSelected, () {
            //       setState(() => isAntakshariSelected = true);
            //     }),
            //     const SizedBox(width: 16),
            //     _buildTabButton("Quiz", !isAntakshariSelected, () {
            //       setState(() => isAntakshariSelected = false);
            //     }),
            //   ],
            // ),

            const SizedBox(height: 60),

            /// Join & Create Room Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  _buildButton("Join a Room", () {
                    // Add join logic or navigate to join page
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SetupRoomScreen(action : "join"),
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                  _buildButton("Create a Room", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SetupRoomScreen(action : "create"),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        decoration: BoxDecoration(
          color: selected ? Colors.deepPurple : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.deepPurple),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.deepPurple,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
    );
  }
}
