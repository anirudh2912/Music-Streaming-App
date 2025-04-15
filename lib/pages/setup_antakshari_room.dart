import 'package:flutter/material.dart';
import 'dart:async';
// import 'package:websonix/pages/voicechat.dart';
import 'package:websonix/pages/join_antakshari_room.dart';
import 'package:websonix/pages/create_antakshari_room.dart';
// import 'dart:math';

class SetupRoomScreen extends StatefulWidget {
  final String action;

  const SetupRoomScreen({super.key, required this.action});

  @override
  State<SetupRoomScreen> createState() => _SetupRoomScreenState();
}

class _SetupRoomScreenState extends State<SetupRoomScreen> {
  int selectedAvatarIndex = 0;
  String selectedRoomType = "Public";
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;
  bool isJoiningRoom = false;
  String? createdRoomId;

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _createMusicRoom() async {
    setState(() => isCreatingRoom = true); // Optional loading flag
    final accessType = selectedRoomType.toLowerCase();

    try {
      if (mounted && accessType == "public") {
        // Navigate to VoiceChatRoomScreen which has the _createVoiceChatRoom logic
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CreateRoomScreen(accessType: "public"),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error in createMusicRoom: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  Future<void> _joinMusicRoom() async {
    setState(() => isJoiningRoom = true); // Optional loading flag
    final accessType = selectedRoomType.toLowerCase();

    try {
      if (mounted && accessType == "public") {
        // Navigate to VoiceChatRoomScreen which has the _createVoiceChatRoom logic
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => JoinRoomScreen(accessType: "public"),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error in createMusicRoom: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => isJoiningRoom = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Choose Avatar",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              /// Avatar Grid
              GridView.builder(
                shrinkWrap: true,
                itemCount: 8,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      setState(() => selectedAvatarIndex = index);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: selectedAvatarIndex == index
                              ? Colors.deepPurple
                              : Colors.transparent,
                          width: 3,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: Image.asset(
                          'lib/assets/avatar.png', // Use actual avatar paths
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),
              const Text(
                "Select the type of Room",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              /// Private Option
              _buildRadioOption("Private"),
              const SizedBox(height: 8),

              /// Public Option
              _buildRadioOption("Public"),
              const SizedBox(height: 24),

              /// Create Room Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.action == "join"
                      ? _joinMusicRoom
                      : _createMusicRoom,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    "Next",
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              /// Bottom Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildOutlinedButton("Share room details", () {}),
                  _buildOutlinedButton("Copy link", () {}),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadioOption(String label) {
    final bool isSelected = selectedRoomType == label;
    return GestureDetector(
      onTap: () {
        setState(() => selectedRoomType = label);
      },
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.deepPurple : Colors.white,
                width: 2,
              ),
            ),
            child: isSelected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.deepPurple,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildOutlinedButton(String text, VoidCallback onPressed) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: onPressed,
      child: Text(
        text,
        style: const TextStyle(color: Colors.white),
      ),
    );
  }
}
