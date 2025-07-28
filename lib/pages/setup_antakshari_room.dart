import 'package:flutter/material.dart';
import 'package:websonix/pages/join_antakshari_room.dart';
import 'package:websonix/pages/create_antakshari_room.dart';

class SetupRoomScreen extends StatefulWidget {
  final String action;

  const SetupRoomScreen({super.key, required this.action});

  @override
  State<SetupRoomScreen> createState() => _SetupRoomScreenState();
}

class _SetupRoomScreenState extends State<SetupRoomScreen> {
  int selectedAvatarIndex = 0;
  String selectedRoomType = "Public";
  bool isCreatingRoom = false;
  bool isJoiningRoom = false;

  @override
  Future<void> _createMusicRoom() async {
    setState(() => isCreatingRoom = true);
    try {
      if (mounted) {
        if (widget.action == "join") {
          // Logic for joining a room
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => JoinRoomScreen(
                accessType: selectedRoomType.toLowerCase(),
                selectedAvatarIndex: selectedAvatarIndex,
              ),
            ),
          );
        } else if (selectedRoomType.toLowerCase() == "public") {
          // Logic for creating a public room
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateRoomScreen(
                accessType: "public",
                selectedAvatarIndex: selectedAvatarIndex,
              ),
            ),
          );
        } else if (selectedRoomType.toLowerCase() == "private") {
          // Logic for creating a private room
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateRoomScreen(
                accessType: "private",
                selectedAvatarIndex: selectedAvatarIndex,
              ),
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  Future<void> _joinMusicRoom() async {
    setState(() => isJoiningRoom = true);
    try {
      if (mounted && selectedRoomType.toLowerCase() == "public") {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => JoinRoomScreen(
              accessType: "public",
              selectedAvatarIndex: selectedAvatarIndex,
            ),
          ),
        );
      }
    } catch (e) {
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Choose Avatar",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  /// Avatar Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 8,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () => setState(() => selectedAvatarIndex = index),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: selectedAvatarIndex == index
                                  ? Color(0xFFEC8136)
                                  : Colors.transparent,
                              width: 3,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Image.asset(
                              'lib/assets/avatar${index + 1}.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 30),
                  const Text(
                    "Select the type of Room",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildRadioOption("Private"),
                  const SizedBox(height: 8),
                  _buildRadioOption("Public"),

                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isCreatingRoom ? null : _createMusicRoom,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEC8136),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        "Enter Room",
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRadioOption(String label) {
    final bool isSelected = selectedRoomType == label;
    return GestureDetector(
      onTap: () => setState(() {
        selectedRoomType = label;
      }),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? const Color(0xFFEC8136) : Colors.white,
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
                        color: Color(0xFFEC8136),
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
}
