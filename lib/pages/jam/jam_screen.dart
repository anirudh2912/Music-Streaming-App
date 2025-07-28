import 'package:flutter/material.dart';
import 'package:websonix/pages/jam/jam_room_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:websonix/services/socket_service.dart';
import 'package:websonix/pages/jam/jam_centra.dart';

class JamScreen extends StatelessWidget {
  const JamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100), // Top color
              Color(0xFF000000), // Bottom color
            ],
          ),
        ),
        child: Column(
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
                  const Text(
                    "Invite your friends and add song together in real time from anywhere they live.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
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
                  // Get current user
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    // Generate room name based on user's name
                    final roomName = "${user.displayName ?? 'User'}'s Jam Room";

                    // Create and join room automatically
                    _createAndJoinRoom(context, roomName);
                  } else {
                    // Fallback if not logged in
                    Navigator.push(context,
                        MaterialPageRoute(builder: (context) => JamRoomScreen()));
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEC8136), // Orange from Figma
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
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xFF000000),
                  ],
                ),
              ),
            ),
          ],
        ),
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

  Future<void> _createAndJoinRoom(BuildContext context, String roomName) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(color: Color(0xFFFF38B8)),
        ),
      );

      // Create a timestamp for synchronization
      final currentTime = DateTime.now().millisecondsSinceEpoch;

      // Create a room document in Firestore with audio information
      final roomRef =
          await FirebaseFirestore.instance.collection('audio_rooms').add({
        'name': roomName,
        'hostName': user.displayName ?? 'Anonymous',
        'hostId': user.uid,
        'isActive': true,
        'viewerCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'audioUrl':
            'https://websonix.blob.core.windows.net/websonix/musicuploaded/undefined/songs/Millionaire.mp3',
        'audioStartTime': currentTime,
        'isPlaying': true,
        'currentPosition': 0,
        'lastUpdateTime': currentTime,
      });

      // Use the connected Stream Video client (but only for audio)
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomRef.id,
      );

      // Set call options for the host (enable microphone but disable camera)
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone:
            stream_video.TrackOption.enabled(), // Enable microphone for host
      );

      // Setup permission handler
      call.onPermissionRequest = (permissionRequest) {
        // Grant ALL permissions immediately
        call.grantPermissions(
          userId: permissionRequest.user.id,
          permissions: permissionRequest.permissions.toList(),
        );
      };

      final result = await call.getOrCreate();

      // Close loading dialog
      Navigator.pop(context);

      if (result.isSuccess) {
        await call.join();

        // Setup socket connection
        final socketService = SocketService();
        socketService.connect();
        socketService.joinRoom(
  role: 'listener',
  roomId: roomRef.id,
  name: FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous",
  userId: FirebaseAuth.instance.currentUser?.uid ?? '',
);

        // Navigate to AudioStreamView with the room name
        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AudioStreamView(
                audioCall: call,
                roomId: roomRef.id,
                isHost: true,
                roomName: roomName,
              ),
            ),
          );
        }
      } else {
        // Show error
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to create audio room')));
        }
      }
    } catch (e) {
      // Close loading dialog and show error
      Navigator.pop(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error creating room: $e')));
      }
    }
  }
}

// To use this screen, you can simply call:
// Navigator.push(context, MaterialPageRoute(builder: (context) => StartAJamScreen()));
