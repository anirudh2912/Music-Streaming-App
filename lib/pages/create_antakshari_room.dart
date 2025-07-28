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
    if (_roomController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter a room name')),
      );
      return;
    }

    setState(() => isCreatingRoom = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("User not logged in");
      }

      // Generate unique room ID
      final roomId = DateTime.now().millisecondsSinceEpoch.toString();
      
      // Prepare room data (removed partitionKey field since it's not needed)
      final roomData = {
        'id': roomId,
        'name': _roomController.text.trim(),
        'creatorName': user.displayName ?? 'Anonymous',
        'creatorId': user.uid,
        'creatorAvatarIndex': widget.selectedAvatarIndex,
        'isActive': true,
        'participantCount': 1,
        'createdAt': DateTime.now().toIso8601String(),
        'waitingParticipants': <Map<String, dynamic>>[],
        'joinedParticipants': <Map<String, dynamic>>[
          {
            'uid': user.uid,
            'name': user.displayName ?? 'Anonymous',
            'avatarIndex': widget.selectedAvatarIndex,
          }
        ],
        'gameStarted': false,
        'gameEndTime': null,
        'currentActiveUser': '',
        'playerScores': <String, dynamic>{},
        'currentRoundStartTime': null,
        'accessType': widget.accessType,
      };

      print('[anta][DEBUG] Creating Antakshari room with ID: $roomId');
      print('[anta][DEBUG] Room data: ${roomData.toString()}');

      // Insert into Cosmos DB (partition key will be handled automatically by the service)
      try {
        final roomDoc = await _cosmosService.insertOne(
          'voice_chat_rooms',
          roomData,
        );
        
        print('[anta][DEBUG] ✅ Room created successfully in Cosmos DB');
        print('[anta][DEBUG] CosmosDB response: ${roomDoc.toString()}');
        
      } catch (dbError) {
        print('[anta][ERROR] Failed to create room in Cosmos DB: $dbError');
        throw Exception('Failed to create room in database: $dbError');
      }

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

      print('[anta][DEBUG] Attempting to join Stream call with ID: $roomId');

      // Join the call
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        print('[anta][DEBUG] ✅ Successfully joined Stream call');
        
        // Navigate to VoiceChatView as the host
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => VoiceChatView(
              call: call,
              roomId: roomId,
              roomName: _roomController.text.trim(),
              isCreator: true,
              accessType: widget.accessType,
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
        print('[anta][ERROR] Failed to join Stream call: ${joinResult.toString()}');
        
        // If Stream call fails, we should clean up the database entry
        try {
          await _cosmosService.deleteOne('voice_chat_rooms', roomId);
          print('[anta][DEBUG] Cleaned up room from database due to Stream call failure');
        } catch (cleanupError) {
          print('[anta][ERROR] Failed to cleanup room: $cleanupError');
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to join the call: ${joinResult.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('[anta][ERROR] Error creating room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating room: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isCreatingRoom = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Color(0xFF3A1100),
        title: const Text(
          "Create Antakshari Room",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: Padding(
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
                    color: Color(0xFFEC8136),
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
                  backgroundColor: Color(0xFFEC8136),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 5,
                  shadowColor: Color(0xFFEC8136).withOpacity(0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
