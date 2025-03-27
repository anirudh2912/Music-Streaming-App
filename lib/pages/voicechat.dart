import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'dart:async';
import 'dart:math';

class VoiceChatRoomScreen extends StatefulWidget {
  const VoiceChatRoomScreen({Key? key}) : super(key: key);

  @override
  State<VoiceChatRoomScreen> createState() => _VoiceChatRoomScreenState();
}

class _VoiceChatRoomScreenState extends State<VoiceChatRoomScreen> {
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;
  String? createdRoomId;

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  // Host creates a voice chat room.
  Future<void> _createVoiceChatRoom() async {
    if (_roomController.text.trim().isEmpty) return;
    setState(() => isCreatingRoom = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      // Create a room document in Firestore.
      final roomRef = await FirebaseFirestore.instance
          .collection('voice_chat_rooms')
          .add({
        'name': _roomController.text.trim(),
        'creatorName': user.displayName ?? 'Anonymous',
        'creatorId': user.uid,
        'isActive': true,
        'participantCount': 1, // Creator is the first participant
        'createdAt': FieldValue.serverTimestamp(),
        'participants': [user.uid], // Track participants
      });

      setState(() {
        createdRoomId = roomRef.id;
      });
      debugPrint('Room created with ID: ${roomRef.id}');

      // Use the Stream Video client.
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomRef.id,
      );

      // Set call options (audio only, no video).
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.enabled(), // Enable mic by default
        screenShare: stream_video.TrackOption.disabled(),
      );

      // Join the call.
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        await call.goLive(); // Exit backstage mode.
        await call.setMicrophoneEnabled(enabled: false);
        await Future.delayed(const Duration(milliseconds: 500));
        await call.setMicrophoneEnabled(enabled: true);

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VoiceChatView(
                call: call,
                roomId: roomRef.id,
                roomName: _roomController.text.trim(),
              ),
            ),
          );
        }
      } else {
        debugPrint(
            'Failed to create voice chat room: ${joinResult.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Failed to create voice chat room: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error creating voice chat room: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Voice Chat Rooms")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .where('isActive', isEqualTo: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snapshot.data!.docs;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _roomController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Enter Room Name",
                    hintStyle: TextStyle(color: Colors.white70),
                    border: OutlineInputBorder(),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.deepPurple),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide:
                          BorderSide(color: Colors.deepPurple, width: 2),
                    ),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: isCreatingRoom ? null : _createVoiceChatRoom,
                icon: const Icon(Icons.add),
                label: isCreatingRoom
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text("Create Voice Chat Room"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  "Active Voice Chat Rooms",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: rooms.isEmpty
                    ? const Center(
                        child: Text(
                          "No active voice chat rooms.\nCreate one to get started!",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : ListView.builder(
                        itemCount: rooms.length,
                        itemBuilder: (context, index) {
                          final room =
                              rooms[index].data() as Map<String, dynamic>;
                          final roomId = rooms[index].id;
                          final participantCount =
                              room['participantCount'] ?? 0;

                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            color: const Color(0xFF2A1B3D),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              title: Text(
                                room['name'] ?? 'Unnamed Room',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    "Created by: ${room['creatorName']}",
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "$participantCount participant${participantCount == 1 ? '' : 's'}",
                                    style:
                                        const TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                              trailing: ElevatedButton(
                                // Participant joining an existing room
                                onPressed: () async {
                                  final user =
                                      FirebaseAuth.instance.currentUser;
                                  if (user == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'You must be logged in to join')),
                                    );
                                    return;
                                  }

                                  try {
                                    final client =
                                        stream_video.StreamVideo.instance;
                                    final currentUserId = client.currentUser.id;

                                    if (currentUserId.isEmpty) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Stream Video client not authenticated')),
                                      );
                                      return;
                                    }

                                    debugPrint(
                                        'Attempting to join room: $roomId with user: $currentUserId');

                                    final call = client.makeCall(
                                      callType: stream_video.StreamCallType.audioRoom(),
                                      id: roomId,
                                    );
                                    call.connectOptions =
                                        stream_video.CallConnectOptions(
                                      camera: stream_video.TrackOption.disabled(),
                                      microphone: stream_video.TrackOption.enabled(),
                                      screenShare: stream_video.TrackOption.disabled(),
                                    );

                                    final joinResult = await call.join();
                                    if (joinResult.isSuccess) {
                                      if (!call.hasPermission(stream_video.CallPermission.sendAudio)) {
                                        await call.requestPermissions([
                                          stream_video.CallPermission.sendAudio
                                        ]);
                                      }
                                      await call.setMicrophoneEnabled(enabled: true);
                                      debugPrint('Microphone enabled for joiner.');

                                      await FirebaseFirestore.instance
                                          .collection('voice_chat_rooms')
                                          .doc(roomId)
                                          .update({
                                        'participantCount': FieldValue.increment(1),
                                        'participants': FieldValue.arrayUnion([user.uid]),
                                      });

                                      if (mounted) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => VoiceChatView(
                                              call: call,
                                              roomId: roomId,
                                              roomName: room['name'] ?? 'Voice Chat',
                                            ),
                                          ),
                                        );
                                      }
                                    } else {
                                      debugPrint(
                                          'Failed to join voice chat: ${joinResult.toString()}');
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Failed to join voice chat: ${joinResult.toString()}'),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    debugPrint('Error joining voice chat: $e');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              'Error joining voice chat: $e')),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text("Join"),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class VoiceChatView extends StatefulWidget {
  final stream_video.Call call;
  final String roomId;
  final String roomName;

  const VoiceChatView({
    Key? key,
    required this.call,
    required this.roomId,
    required this.roomName,
  }) : super(key: key);

  @override
  State<VoiceChatView> createState() => _VoiceChatViewState();
}

class _VoiceChatViewState extends State<VoiceChatView> {
  bool isMicMuted = false;
  bool isSpeakerOn = true;
  final currentUser = FirebaseAuth.instance.currentUser;

  late StreamSubscription<stream_video.CallState> _callStateSubscription;

  // Timer for rotating letter feature
  late Timer rotationTimer;
  int activeParticipantIndex = 0;
  String currentRandomLetter = "";
  final String alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

  @override
  void initState() {
    super.initState();

    // Listen to call state changes.
    _callStateSubscription = widget.call.state.valueStream.listen((callState) {
      _onCallStateChanged();
    });

    // Start a periodic timer to update the active participant and generate a random letter every 10 seconds.
    rotationTimer = Timer.periodic(Duration(seconds: 10), (timer) {
      setState(() {
        final participants = widget.call.state.value.callParticipants;
        if (participants.isNotEmpty) {
          activeParticipantIndex = (activeParticipantIndex + 1) % participants.length;
          currentRandomLetter = alphabet[Random().nextInt(alphabet.length)];
        }
      });
    });

    // Reset microphone with delays.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.call.setMicrophoneEnabled(enabled: false);
      await Future.delayed(const Duration(milliseconds: 500));
      await widget.call.setMicrophoneEnabled(enabled: true);
    });

    // Automatically grant requested permissions.
    widget.call.onPermissionRequest = (permissionRequest) {
      widget.call.grantPermissions(
        userId: permissionRequest.user.id,
        permissions: permissionRequest.permissions.toList(),
      );
    };
  }

  void _onCallStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    // Cancel timer and subscription.
    rotationTimer.cancel();
    _callStateSubscription.cancel();
    _leaveRoom();
    super.dispose();
  }

  Future<void> _leaveRoom() async {
    try {
      await widget.call.leave();

      if (currentUser != null) {
        await FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .doc(widget.roomId)
            .update({
          'participantCount': FieldValue.increment(-1),
          'participants': FieldValue.arrayRemove([currentUser!.uid]),
        });

        final roomDoc = await FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .doc(widget.roomId)
            .get();

        if (roomDoc.exists) {
          final data = roomDoc.data();
          if (data != null &&
              (data['participantCount'] <= 0 || data['participants'].isEmpty)) {
            await FirebaseFirestore.instance
                .collection('voice_chat_rooms')
                .doc(widget.roomId)
                .update({'isActive': false});
          }
        }
      }
    } catch (e) {
      debugPrint('Error leaving voice chat: $e');
    }
  }

  void _toggleMicrophone() {
    setState(() {
      isMicMuted = !isMicMuted;
    });
    widget.call.setMicrophoneEnabled(enabled: !isMicMuted);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomName),
        backgroundColor: const Color(0xFF2A1B3D),
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app, color: Colors.white),
            onPressed: () {
              _leaveRoom();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: StreamBuilder<stream_video.CallState>(
        stream: widget.call.state.asStream(),
        builder: (context, snapshot) {
          final callState = snapshot.data ?? widget.call.state.value;
          final participants = callState.callParticipants;

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF2A1B3D),
                child: Column(
                  children: [
                    const Text(
                      "Voice Chat Room",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('voice_chat_rooms')
                          .doc(widget.roomId)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasData && snapshot.data != null) {
                          final data =
                              snapshot.data!.data() as Map<String, dynamic>?;
                          final participantCount =
                              data?['participantCount'] ?? 0;
                          return Text(
                            "$participantCount participant${participantCount == 1 ? '' : 's'} in the room",
                            style: const TextStyle(color: Colors.white70),
                          );
                        }
                        return const Text(
                          "Loading participants...",
                          style: TextStyle(color: Colors.white70),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: participants.isEmpty
                    ? const Center(
                        child: Text(
                          "No participants yet.\nWaiting for others to join...",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : ListView.builder(
                        itemCount: participants.length,
                        itemBuilder: (context, index) {
                          final participant = participants[index];
                          final isLocalUser = participant.userId ==
                              FirebaseAuth.instance.currentUser?.uid;
                          final isSpeaking = participant.audioLevel > 0.1;
                          final isAudioEnabled = participant.audioLevel > 0.0;
                          return Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2A1B3D),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSpeaking
                                    ? Colors.deepPurple
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: Stack(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.deepPurple.withOpacity(0.7),
                                    radius: 24,
                                    child: Text(
                                      (participant.name.isNotEmpty
                                          ? participant.name[0].toUpperCase()
                                          : participant.userId[0].toUpperCase()),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ),
                                  // Show the rotating random letter on the active participant.
                                  if (index == activeParticipantIndex)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.red,
                                        ),
                                        child: Text(
                                          currentRandomLetter,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    participant.name.isNotEmpty
                                        ? participant.name
                                        : participant.userId,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (isLocalUser)
                                    Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.deepPurple.withOpacity(0.5),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        "You",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Text(
                                isSpeaking ? "Speaking..." : "Silent",
                                style: TextStyle(
                                  color: isSpeaking
                                      ? Colors.greenAccent
                                      : Colors.white70,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isAudioEnabled ? Icons.mic : Icons.mic_off,
                                    color: isAudioEnabled ? Colors.white : Colors.red,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              // Bottom call controls remain unchanged.
              Container(
                padding: const EdgeInsets.all(24),
                color: const Color(0xFF1A0E2A),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    InkWell(
                      onTap: _toggleMicrophone,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isMicMuted ? Colors.red : Colors.deepPurple,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isMicMuted ? Icons.mic_off : Icons.mic,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isMicMuted ? "Unmute" : "Mute",
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSpeakerOn ? Colors.deepPurple : Colors.grey.shade700,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isSpeakerOn ? "Speaker On" : "Speaker Off",
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        _leaveRoom();
                        Navigator.of(context).pop();
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.call_end,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Leave",
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: isMicMuted ? const Icon(Icons.mic_off) : const Icon(Icons.mic),
        onPressed: () async {
          if (isMicMuted) {
            if (!widget.call.hasPermission(stream_video.CallPermission.sendAudio)) {
              await widget.call.requestPermissions([stream_video.CallPermission.sendAudio]);
            }
            await widget.call.setMicrophoneEnabled(enabled: true);
            setState(() {
              isMicMuted = false;
            });
          } else {
            await widget.call.setMicrophoneEnabled(enabled: false);
            setState(() {
              isMicMuted = true;
            });
          }
        },
      ),
    );
  }
}
