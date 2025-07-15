import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:websonix/pages/voicechat.dart'; // Adjust path as needed
import 'package:websonix/services/cosmos_rest_service.dart'; // Updated import for CosmosRestService

class JoinAudioRoomLoadingScreen extends StatefulWidget {
  final String roomId;

  const JoinAudioRoomLoadingScreen({super.key, required this.roomId});

  @override
  State<JoinAudioRoomLoadingScreen> createState() =>
      _JoinAudioRoomLoadingScreenState();
}

class _JoinAudioRoomLoadingScreenState
    extends State<JoinAudioRoomLoadingScreen> {
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _joinAudioRoom();
  }

  Future<void> _joinAudioRoom() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not logged in')),
        );
        Navigator.of(context).pop();
        return;
      }

      // Fetch room details from Firestore
      final roomDoc =
          await _cosmosService.findOne('voice_chat_rooms', widget.roomId);

      if (roomDoc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Room does not exist')),
        );
        Navigator.of(context).pop();
        return;
      }

      final roomData = roomDoc['data'] as Map<String, dynamic>;
      final roomName = roomData['name'] ?? 'Antakshari';
      final accessType = roomData['accessType'] ?? 'public';

      final joinedParticipants = List<Map<String, dynamic>>.from(
        roomData['joinedParticipants'] ?? [],
      );

      // Create a call instance
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: widget.roomId,
      );

      // Set call options
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.enabled(),
        screenShare: stream_video.TrackOption.disabled(),
      );

      // Join the call
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        // Update Firestore participant data
        await _cosmosService.updateOne('voice_chat_rooms', widget.roomId, {
          'participantCount': (roomDoc['participantCount'] ?? 0) + 1,
          'participants': [...(roomDoc['participants'] ?? []), user.uid],
          'playerScores.${user.uid}': 0, // Initialize player score
        });

        // Navigate to VoiceChatView
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => VoiceChatView(
                call: call,
                roomId: widget.roomId,
                roomName: roomName,
                isCreator: roomData['creatorId'] == user.uid,
                accessType: accessType,
                joinedParticipants: joinedParticipants,
              ),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Failed to join the call: ${joinResult.toString()}')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining room: $e')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
            ),
            const SizedBox(height: 24),
            Text(
              'Joining Audio Room...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
