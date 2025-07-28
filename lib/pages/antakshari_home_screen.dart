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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),

              /// Optional Tab (can uncomment if needed)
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

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      "Join Room",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildButton("Join", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SetupRoomScreen(action: "join"),
                        ),
                      );
                    }),
                    const SizedBox(height: 30),

                    /// Divider with & symbol
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(color: Colors.white24, thickness: 1),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12.0),
                          child: Text("&", style: TextStyle(color: Colors.white60, fontSize: 18)),
                        ),
                        const Expanded(
                          child: Divider(color: Colors.white24, thickness: 1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    const Text(
                      "Create your Room",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildButton("Next", () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SetupRoomScreen(action: "create"),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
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
          color: selected ? Color(0xFFEC8136) : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Color(0xFFEC8136)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Color(0xFFEC8136),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: 150,
      height: 45,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFEC8136),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          elevation: 4,
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
