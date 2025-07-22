import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart'
    as stream_video; // Your VoiceChatView screen // Your VoiceChatRoom screen
import 'package:websonix/pages/voicechat.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class CreateRoomScreen extends StatefulWidget {
  final String accessType;
  final int selectedAvatarIndex;

  const CreateRoomScreen(
      {super.key, required this.accessType, required this.selectedAvatarIndex});

  @override
  _CreateRoomScreenState createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  /// This function creates the room, joins the call, and navigates to the call screen.
  Future<void> _createVoiceChatRoom() async {
    if (_roomController.text.trim().isEmpty) return;
    setState(() => isCreatingRoom = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      final roomId = DateTime.now().millisecondsSinceEpoch.toString();
      final roomData = {
        'id': roomId,
        'name': _roomController.text.trim(),
        'creatorName': user.displayName ?? 'Anonymous',
        'creatorId': user.uid,
        'creatorAvatarIndex': widget.selectedAvatarIndex,
        'isActive': true,
        'participantCount': 1,
        'createdAt': DateTime.now().toIso8601String(),
        'waitingParticipants': [],
        'joinedParticipants': [
          {
            'uid': user.uid,
            'name': user.displayName ?? 'Anonymous',
            'avatarIndex': widget.selectedAvatarIndex,
          }
        ],
        'gameStarted': false,
        'gameEndTime': null,
        'currentActiveUser': '',
        'playerScores': {},
        'currentRoundStartTime': null,
        'accessType': widget.accessType,
      };
      print('[anta][DEBUG] Creating Antakshari room with:');
      print('[anta][DEBUG] Room data: ' + roomData.toString());
      final roomDoc = await _cosmosService.insertOne(
        'voice_chat_rooms',
        roomData,
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$roomId"]'},
      );
      print('[anta][DEBUG] CosmosDB response: ' + roomDoc.toString());
      // Use roomId directly instead of extracting from roomDoc

      // Create Stream client and call instance
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomId,
      );

      // Set up call options
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.disabled(),
        screenShare: stream_video.TrackOption.disabled(),
      );

      // Join the call
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        // Navigate to VoiceChatView as the host
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => VoiceChatView(
              call: call,
              roomId: roomId,
              roomName: _roomController.text.trim(),
              isCreator: true, // Indicate that the user is the creator
              accessType: widget.accessType, // Pass the accessType
              joinedParticipants: [
                {
                  'uid': user.uid,
                  'name': user.displayName ?? 'Anonymous',
                  'avatarIndex': widget.selectedAvatarIndex,
                }
              ],
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Failed to join the call: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          "Create Antakshari Room",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        child: Column(
          children: [
            TextField(
              controller: _roomController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Enter Room Name",
                hintStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: const Color(0xFF2A1B3D),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(
                  Icons.meeting_room_rounded,
                  color: Colors.deepPurple,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: isCreatingRoom ? null : _createVoiceChatRoom,
              icon: isCreatingRoom
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.add_circle_outline),
              label: const Text("Create Antakshari Room",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 5,
                shadowColor: Colors.deepPurple.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
