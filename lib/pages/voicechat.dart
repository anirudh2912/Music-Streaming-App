import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'dart:async';
import 'dart:math';
import 'package:share_plus/share_plus.dart';

class VoiceChatRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final bool isCreator;
  final String accessType;

  const VoiceChatRoomScreen(
      {Key? key,
      required this.roomId,
      required this.roomName,
      required this.isCreator,
      required this.accessType})
      : super(key: key);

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

      // Create room document in Firestore.
      final roomRef =
          await FirebaseFirestore.instance.collection('voice_chat_rooms').add({
        'name': _roomController.text.trim(),
        'creatorName': user.displayName ?? 'Anonymous',
        'creatorId': user.uid,
        'isActive': true,
        'participantCount': 1, // Creator is the first participant
        'createdAt': FieldValue.serverTimestamp(),
        'waitingParticipants': [], // Initially empty
        'joinedParticipants': [
          {
            'uid': user.uid,
            'name': user.displayName ?? 'Anonymous',
          }
        ],
        'gameStarted': false,
        'gameEndTime': null,
        'currentActiveUser': '',
        'playerScores': {},
        'currentRoundStartTime': null,
        'accessType': widget.accessType,
      });

      // Create Stream client and call instance
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomRef.id,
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
        // Navigate to VoiceChatRoomScreen as the host
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => VoiceChatRoomScreen(
              roomId: roomRef.id,
              roomName: _roomController.text.trim(),
              isCreator: true, // Indicate that the user is the creator
              accessType: widget.accessType, // Pass the accessType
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

  // Function to show waiting participants
  void _showWaitingParticipants() async {
    final roomDoc = await FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId)
        .get();
    final data = roomDoc.data();
    final waitingParticipants =
        data?['waitingParticipants'] as List<dynamic>? ?? [];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Waiting Participants"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              itemCount: waitingParticipants.length,
              itemBuilder: (context, index) {
                final participant = waitingParticipants[index];
                return ListTile(
                  title: Text(participant['name']),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () => _approveParticipant(participant),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => _rejectParticipant(participant),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Close"),
            ),
          ],
        );
      },
    );
  }

  // Approve a waiting participant
  Future<void> _approveParticipant(Map<String, dynamic> participant) async {
    final roomRef = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId);
    try {
      // Update Firestore to remove from waiting and add to joined
      await roomRef.update({
        'waitingParticipants': FieldValue.arrayRemove([participant]),
        'joinedParticipants': FieldValue.arrayUnion([participant['uid']]),
        'participants': FieldValue.arrayUnion([participant['uid']]),
        'participantCount': FieldValue.increment(1),
      });

      // Create a call instance for the approved participant
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: widget.roomId,
      );

      // Set call options
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.disabled(),
        screenShare: stream_video.TrackOption.disabled(),
      );

      // Join the call for the approved participant
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        if (!call.hasPermission(stream_video.CallPermission.sendAudio)) {
          await call
              .requestPermissions([stream_video.CallPermission.sendAudio]);
          debugPrint('Requested sendAudio permission');
          await Future.delayed(Duration(milliseconds: 500)); // Wait for grant
          if (!call.hasPermission(stream_video.CallPermission.sendAudio)) {
            debugPrint('sendAudio permission not granted');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to get sendAudio permission')),
            );
          } else {
            debugPrint('sendAudio permission granted');
          }
        }
        await call.setMicrophoneEnabled(enabled: true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('Failed to join the call: ${joinResult.toString()}')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error approving participant: $e')));
    }
  }

  // Reject a waiting participant
  Future<void> _rejectParticipant(Map<String, dynamic> participant) async {
    final roomRef = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId);
    try {
      await roomRef.update({
        'waitingParticipants': FieldValue.arrayRemove([participant]),
      });
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rejected ${participant['name']}')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rejecting participant: $e')));
    }
  }

  // Generate the deep link for the voice chat room

  String _generateRoomLink() {
    return 'https://websonix.world/antakshari?roomId=${widget.roomId}';
  }

  // Share the voice chat room link
  Future<void> _shareLink() async {
    final link = _generateRoomLink();
    await Share.share(link);
  }

  // This Shows the initial antakshari rooms
  @override
  Widget build(BuildContext context) {
    print("Access Type: ${widget.accessType}"); // Debugging line
    // Calculate responsive values based on screen size
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallScreen = screenWidth < 360;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          "Antakshari Voice Rooms",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
            tooltip: 'Refresh',
          ),
          if (widget.accessType == 'public' &&
              widget.isCreator) // Show only to the host in public rooms
            IconButton(
              icon: const Icon(Icons.people), // People icon
              tooltip: 'Show Participants',
              onPressed: _showWaitingParticipants, // Show waiting participants
            ),
          // Share button for all users
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Room Link',
            onPressed: _shareLink, // Share the room link
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .where('isActive', isEqualTo: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
                  strokeWidth: 3,
                ),
              ),
            );
          }
          final rooms = snapshot.data!.docs;
          return Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      spreadRadius: 1,
                      blurRadius: 5,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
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
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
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
                      icon: const Icon(Icons.add_circle_outline),
                      label: isCreatingRoom
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text("Create Antakshari Room",
                              style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.headset_mic,
                      color: Colors.deepPurple,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Active Antakshari Rooms",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 16 : 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 8 : 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A1B3D),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${rooms.length} ${rooms.length == 1 ? 'Room' : 'Rooms'}",
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: rooms.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.mic_off_rounded,
                              size: 70,
                              color: Colors.white.withOpacity(0.3),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              "No active Antakshari rooms",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              "Create one to get started!",
                              style: TextStyle(color: Colors.white60),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                            horizontal: isSmallScreen ? 10 : 16),
                        itemCount: rooms.length,
                        itemBuilder: (context, index) {
                          final room =
                              rooms[index].data() as Map<String, dynamic>;
                          final roomId = rooms[index].id;
                          final participantCount =
                              room['participantCount'] ?? 0;
                          final gameStarted = room['gameStarted'] ?? false;
                          final creationTime = room['createdAt'] != null
                              ? (room['createdAt'] as Timestamp).toDate()
                              : DateTime.now();
                          final timeAgo = _getTimeAgo(creationTime);

                          // Calculate responsive values based on screen size
                          final double containerPadding =
                              isSmallScreen ? 12 : 16;
                          final double spacerHeight = isSmallScreen ? 10 : 12;
                          final double titleFontSize = isSmallScreen ? 16 : 18;

                          return Container(
                            margin: EdgeInsets.only(
                                bottom: isSmallScreen ? 12 : 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2A1B3D), Color(0xFF1A1A2A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: EdgeInsets.all(containerPadding),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.equalizer_rounded,
                                          color: Colors.deepPurple,
                                          size: isSmallScreen ? 22 : 24,
                                        ),
                                        SizedBox(width: isSmallScreen ? 8 : 10),
                                        Expanded(
                                          child: Text(
                                            room['name'] ?? 'Unnamed Room',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: titleFontSize,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal:
                                                  isSmallScreen ? 8 : 10,
                                              vertical: 5),
                                          decoration: BoxDecoration(
                                            color: Colors.deepPurple
                                                .withOpacity(0.2),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.person,
                                                color: Colors.deepPurple,
                                                size: isSmallScreen ? 14 : 16,
                                              ),
                                              SizedBox(
                                                  width: isSmallScreen ? 2 : 4),
                                              Text(
                                                participantCount.toString(),
                                                style: const TextStyle(
                                                  color: Colors.deepPurple,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: spacerHeight),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.person_outline_rounded,
                                          color: Colors.white60,
                                          size: isSmallScreen ? 14 : 16,
                                        ),
                                        SizedBox(width: isSmallScreen ? 4 : 6),
                                        Expanded(
                                          child: Text(
                                            "Created by: ${room['creatorName']}",
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: isSmallScreen ? 12 : 13,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        SizedBox(width: isSmallScreen ? 4 : 8),
                                        Icon(
                                          Icons.access_time_rounded,
                                          color: Colors.white60,
                                          size: isSmallScreen ? 12 : 14,
                                        ),
                                        SizedBox(width: isSmallScreen ? 2 : 4),
                                        Text(
                                          timeAgo,
                                          style: TextStyle(
                                            color: Colors.white60,
                                            fontSize: isSmallScreen ? 11 : 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: spacerHeight),
                                    // Game status indicator
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: gameStarted
                                            ? Colors.green.withOpacity(0.2)
                                            : Colors.orange.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        gameStarted
                                            ? "Game in progress"
                                            : "Waiting to start",
                                        style: TextStyle(
                                          color: gameStarted
                                              ? Colors.greenAccent
                                              : Colors.orangeAccent,
                                          fontSize: isSmallScreen ? 11 : 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: spacerHeight),
                                    // Participants section
                                    if (room['participants'] != null)
                                      Wrap(
                                        spacing: isSmallScreen ? 6 : 8,
                                        runSpacing: isSmallScreen ? 6 : 8,
                                        children: _generateParticipantAvatars(
                                          room['participants']
                                                  as List<dynamic>? ??
                                              [],
                                          isSmallScreen: isSmallScreen,
                                        ),
                                      ),
                                    SizedBox(height: spacerHeight),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        // Participant joining an existing room
                                        onPressed: _joiningRoomId == roomId
                                            ? null
                                            : () async {
                                                final user = FirebaseAuth
                                                    .instance.currentUser;
                                                if (user == null) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                          'You must be logged in to join'),
                                                      backgroundColor:
                                                          Colors.deepPurple,
                                                    ),
                                                  );
                                                  return;
                                                }

                                                try {
                                                  setState(() {
                                                    _joiningRoomId = roomId;
                                                  });

                                                  final client = stream_video
                                                      .StreamVideo.instance;
                                                  final currentUserId =
                                                      client.currentUser.id;

                                                  if (currentUserId.isEmpty) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                            'Stream Video client not authenticated'),
                                                        backgroundColor:
                                                            Colors.deepPurple,
                                                      ),
                                                    );
                                                    return;
                                                  }

                                                  debugPrint(
                                                      'Attempting to join room: $roomId with user: $currentUserId');

                                                  final call = client.makeCall(
                                                    callType: stream_video
                                                            .StreamCallType
                                                        .audioRoom(),
                                                    id: roomId,
                                                  );
                                                  call.connectOptions =
                                                      stream_video
                                                          .CallConnectOptions(
                                                    camera: stream_video
                                                        .TrackOption.disabled(),
                                                    microphone: stream_video
                                                        .TrackOption.enabled(),
                                                    screenShare: stream_video
                                                        .TrackOption.disabled(),
                                                  );

                                                  final joinResult =
                                                      await call.join();
                                                  if (joinResult.isSuccess) {
                                                    if (!call.hasPermission(
                                                        stream_video
                                                            .CallPermission
                                                            .sendAudio)) {
                                                      await call
                                                          .requestPermissions([
                                                        stream_video
                                                            .CallPermission
                                                            .sendAudio
                                                      ]);
                                                    }
                                                    await call
                                                        .setMicrophoneEnabled(
                                                            enabled: true);
                                                    debugPrint(
                                                        'Microphone enabled for joiner.');

                                                    // Update participant count and add to participants list
                                                    await FirebaseFirestore
                                                        .instance
                                                        .collection(
                                                            'voice_chat_rooms')
                                                        .doc(roomId)
                                                        .update({
                                                      'participantCount':
                                                          FieldValue.increment(
                                                              1),
                                                      'participants':
                                                          FieldValue.arrayUnion(
                                                              [user.uid]),
                                                      'playerScores.${user.uid}':
                                                          0, // Initialize player score
                                                    });

                                                    final roomSnapshot = await FirebaseFirestore.instance
                                                        .collection('voice_chat_rooms')
                                                        .doc(roomId)
                                                        .get();

                                                    final joinedParticipants = List<Map<String, dynamic>>.from(
                                                      roomSnapshot.data()?['joinedParticipants'] ?? [],
                                                    );

                                                    setState(() {
                                                      _joiningRoomId = null;
                                                    });

                                                    if (mounted) {
                                                      Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (context) =>
                                                              VoiceChatView(
                                                            call: call,
                                                            roomId: roomId,
                                                            roomName: room[
                                                                    'name'] ??
                                                                'Antakshari',
                                                            isCreator: room[
                                                                    'creatorId'] ==
                                                                user.uid,
                                                            accessType: room[
                                                                'accessType'],
                                                                joinedParticipants: joinedParticipants,
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  } else {
                                                    setState(() {
                                                      _joiningRoomId = null;
                                                    });
                                                    debugPrint(
                                                        'Failed to join voice chat: ${joinResult.toString()}');
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                            'Failed to join voice chat: ${joinResult.toString()}'),
                                                        backgroundColor:
                                                            Colors.deepPurple,
                                                      ),
                                                    );
                                                  }
                                                } catch (e) {
                                                  setState(() {
                                                    _joiningRoomId = null;
                                                  });
                                                  debugPrint(
                                                      'Error joining voice chat: $e');
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                          'Error joining voice chat: $e'),
                                                      backgroundColor:
                                                          Colors.deepPurple,
                                                    ),
                                                  );
                                                }
                                              },
                                        icon: _joiningRoomId == roomId
                                            ? SizedBox(
                                                width: isSmallScreen ? 14 : 16,
                                                height: isSmallScreen ? 14 : 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth:
                                                      isSmallScreen ? 1.5 : 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(Colors.white),
                                                ),
                                              )
                                            : Icon(Icons.headset_mic,
                                                size: isSmallScreen ? 18 : 20),
                                        label: Text(
                                          _joiningRoomId == roomId
                                              ? "Joining..."
                                              : "Join",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: isSmallScreen ? 13 : 14,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.deepPurple,
                                          foregroundColor: Colors.white,
                                          padding: EdgeInsets.symmetric(
                                              vertical:
                                                  isSmallScreen ? 10 : 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          elevation: 2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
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

// Helper method to generate participant avatars
  List<Widget> _generateParticipantAvatars(List<dynamic> participants,
      {bool isSmallScreen = false}) {
    const int maxDisplayed = 5;
    final List<Widget> avatars = [];

    final double avatarSize = isSmallScreen ? 30 : 36;
    final double fontSize = isSmallScreen ? 14 : 16;
    final double plusFontSize = isSmallScreen ? 10 : 12;

    for (int i = 0; i < participants.length && i < maxDisplayed; i++) {
      avatars.add(
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            color: _getPurpleShades(i),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 2),
          ),
          child: Center(
            child: Text(
              participants[i].toString().substring(0, 1).toUpperCase(),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: fontSize,
              ),
            ),
          ),
        ),
      );
    }

    if (participants.length > maxDisplayed) {
      avatars.add(
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 2),
          ),
          child: Center(
            child: Text(
              "+${participants.length - maxDisplayed}",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: plusFontSize,
              ),
            ),
          ),
        ),
      );
    }

    return avatars;
  }

// Helper method to get different shades of purple for participant avatars
  Color _getPurpleShades(int index) {
    final List<Color> purpleShades = [
      const Color(0xFF5C7AEA),
      const Color(0xFF3E9278),
      const Color(0xFFBA6560),
      const Color(0xFF9376E0),
      const Color(0xFFE17055),
      const Color(0xFFEFB46C),
      const Color(0xFF26A9B5),
    ];

    return purpleShades[index % purpleShades.length];
  }

// Helper method to format time ago
  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'just now';
    }
  }

// You'll need to add this variable to your class
  String? _joiningRoomId;
}

class VoiceChatView extends StatefulWidget {
  final stream_video.Call call;
  final String roomId;
  final String roomName;
  final bool isCreator;
  final String accessType;
  final List<Map<String, dynamic>> joinedParticipants;


  const VoiceChatView({
    Key? key,
    required this.call,
    required this.roomId,
    required this.roomName,
    required this.isCreator,
    required this.accessType,    
    required this.joinedParticipants
  }) : super(key: key);

  @override
  State<VoiceChatView> createState() => _VoiceChatViewState();
}

class _VoiceChatViewState extends State<VoiceChatView> {
  bool isMicMuted = false;
  bool isSpeakerOn = true;
  final currentUser = FirebaseAuth.instance.currentUser;

  late StreamSubscription<stream_video.CallState> _callStateSubscription;
  late StreamSubscription<DocumentSnapshot> _roomStateSubscription;

  // Game state variables
  String currentRandomLetter = "";
  bool isGameStarted = false;
  int activeParticipantIndex = 0;
  final String alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
  DateTime? gameEndTime;
  String activeUserId = "";
  String activeUserName = "";
  bool hasVoted = false;
  int myScore = 0;
  Map<String, dynamic> playerScores = {};

  // Game timers
  Timer? gameTimer;
  Timer? letterRotationTimer;

  int remainingGameSeconds = 5 * 60; // 5 minutes in seconds
  int remainingRoundSeconds = 40; // 40 seconds for each round

  @override
  void initState() {
    super.initState();

    // Initialize microphone as unmuted (based on the reset logic below)
    isMicMuted = false;

    // Listen to call state changes
    _callStateSubscription = widget.call.state.valueStream.listen((callState) {
      _onCallStateChanged();
    });

    // Listen to room state changes
    _roomStateSubscription = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId)
        .snapshots()
        .listen(_onRoomStateChanged);

    // Reset microphone with delays and set initial state
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await widget.call.setMicrophoneEnabled(enabled: false);
        await Future.delayed(const Duration(milliseconds: 500));
        await widget.call.setMicrophoneEnabled(enabled: true);
        setState(() {
          isMicMuted = false; // Microphone is enabled after reset
        });
      } catch (e) {
        debugPrint('Error resetting microphone: $e');
        setState(() {
          isMicMuted = true; // Assume muted if reset fails
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error initializing microphone: $e')),
        );
      }
    });

    // Automatically grant requested permissions
    widget.call.onPermissionRequest = (permissionRequest) {
      debugPrint(
          'Permission requested by ${permissionRequest.user.id}: ${permissionRequest.permissions}');
      widget.call.grantPermissions(
        userId: permissionRequest.user.id,
        permissions: permissionRequest.permissions.toList(),
      );
    };
  }

  DateTime? currentRoundStartTime;
  Timer? roundCountdownTimer;
  void _onRoomStateChanged(DocumentSnapshot snapshot) {
    if (!snapshot.exists || !mounted) return;
    final data = snapshot.data() as Map<String, dynamic>?;
    if (data == null) return;

    setState(() {
      currentRandomLetter = data['currentLetter'] ?? "";
      isGameStarted = data['gameStarted'] ?? false;
      activeUserId = data['currentActiveUser'] ?? '';

      // Update scores
      playerScores = data['playerScores'] ?? {};
      if (currentUser != null && playerScores.containsKey(currentUser!.uid)) {
        myScore = playerScores[currentUser!.uid];
      }

      // Handle game timer
      if (isGameStarted && data['gameEndTime'] != null) {
        final endTime = (data['gameEndTime'] as Timestamp).toDate();
        gameEndTime = endTime;

        // Update remaining time
        final now = DateTime.now();
        if (endTime.isAfter(now)) {
          remainingGameSeconds = endTime.difference(now).inSeconds;
          if (gameTimer == null || !gameTimer!.isActive) {
            _startGameTimer();
          }
        } else if (isGameStarted) {
          // Game should be ended
          _endGame();
        }
      }

      // Check if vote was reset
      if (data['currentRoundStartTime'] != null) {
        currentRoundStartTime =
            (data['currentRoundStartTime'] as Timestamp).toDate();
      }
    });

    // Start the round countdown timer if game is started and round start time is available.
    if (isGameStarted && currentRoundStartTime != null) {
      _startRoundCountdownTimer();
    }

    final participants = widget.call.state.value.callParticipants;
    for (final participant in participants) {
      debugPrint(
          'Participant: ${participant.userId}, Audio Level: ${participant.audioLevel}');
    }
  }

  void _startRoundCountdownTimer() {
    // Cancel any existing timer to avoid duplicates.
    roundCountdownTimer?.cancel();

    roundCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (currentRoundStartTime == null) return;
      final now = DateTime.now();
      final remaining =
          max(0, 40 - now.difference(currentRoundStartTime!).inSeconds);

      setState(() {
        remainingRoundSeconds = remaining;
      });

      // When the round reaches 0, cancel this timer.
      if (remaining <= 0) {
        timer.cancel();
        // Optionally, trigger the letter rotation immediately if not already triggered.
        // For example:
        //_startLetterRotationTimer();
      }
    });
  }

  void _onCallStateChanged() {
    if (mounted) {
      setState(() {
        // Get active user's name
        if (isGameStarted && activeUserId.isNotEmpty) {
          final participants = widget.call.state.value.callParticipants;
          for (final participant in participants) {
            if (participant.userId == activeUserId) {
              activeUserName = participant.name.isNotEmpty
                  ? participant.name
                  : 'User ${participant.userId.substring(0, 4)}';
              break;
            }
          }
        }
      });
    }
  }

  @override
  void dispose() {
    roundCountdownTimer?.cancel();
    letterRotationTimer?.cancel();
    gameTimer?.cancel();
    _callStateSubscription.cancel();
    _roomStateSubscription.cancel();
    _leaveRoom();
    super.dispose();
  }

  void _startGame() async {
    if (!widget.isCreator) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Only the room creator can start the game')),
      );
      return;
    }

    try {
      final participants = widget.call.state.value.callParticipants;
      if (participants.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Need at least 2 participants to start the game')),
        );
        return;
      }

      // Set game end time (5 minutes from now)
      final now = DateTime.now();
      final endTime = now.add(const Duration(minutes: 5));

      // Choose a random active user and letter
      final random = Random();
      activeParticipantIndex = random.nextInt(participants.length);
      final activeParticipant = participants[activeParticipantIndex];
      currentRandomLetter = alphabet[random.nextInt(alphabet.length)];

      // Update Firestore
      await FirebaseFirestore.instance
          .collection('voice_chat_rooms')
          .doc(widget.roomId)
          .update({
        'gameStarted': true,
        'gameEndTime': endTime,
        'currentActiveUser': activeParticipant.userId,
        'currentLetter': currentRandomLetter,
        'currentRoundStartTime': now,
        'votedUsers': [], // Reset voted users
      });

      // Start the game timer
      setState(() {
        gameEndTime = endTime;
        remainingGameSeconds = 5 * 60;
        isGameStarted = true;
        activeUserId = activeParticipant.userId;
      });

      _startGameTimer();
      _startLetterRotationTimer();
    } catch (e) {
      debugPrint('Error starting game: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting game: $e')),
      );
    }
  }

  void _startGameTimer() {
    gameTimer?.cancel();
    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (remainingGameSeconds > 0) {
            remainingGameSeconds--;
          } else {
            timer.cancel();
            if (isGameStarted) {
              _endGame();
            }
          }
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _startLetterRotationTimer() {
    letterRotationTimer?.cancel();
    letterRotationTimer =
        Timer.periodic(const Duration(seconds: 40), (timer) async {
      if (!mounted || !isGameStarted) {
        timer.cancel();
        return;
      }

      try {
        final participants = widget.call.state.value.callParticipants;
        if (participants.isEmpty) {
          timer.cancel();
          return;
        }

        // Choose next participant
        final random = Random();
        activeParticipantIndex =
            (activeParticipantIndex + 1) % participants.length;
        final activeParticipant = participants[activeParticipantIndex];
        final newLetter = alphabet[random.nextInt(alphabet.length)];

        // Update Firestore
        await FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .doc(widget.roomId)
            .update({
          'currentActiveUser': activeParticipant.userId,
          'currentLetter': newLetter,
          'currentRoundStartTime': DateTime.now(),
          'votedUsers': [], // Reset voted users
        });

        setState(() {
          currentRandomLetter = newLetter;
          activeUserId = activeParticipant.userId;
          hasVoted = false;
          remainingRoundSeconds = 40;
        });
      } catch (e) {
        debugPrint('Error rotating letter: $e');
      }
    });
  }

  void _endGame() async {
    if (!isGameStarted) return;

    try {
      await FirebaseFirestore.instance
          .collection('voice_chat_rooms')
          .doc(widget.roomId)
          .update({
        'gameStarted': false,
        'gameEndTime': null,
        'currentActiveUser': '',
        'currentLetter': '',
      });

      setState(() {
        isGameStarted = false;
      });

      gameTimer?.cancel();
      letterRotationTimer?.cancel();

      // Show results dialog
      if (mounted) {
        _showGameResults();
      }
    } catch (e) {
      debugPrint('Error ending game: $e');
    }
  }

  void _showGameResults() {
    // Sort players by score
    final sortedPlayers = playerScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2A1B3D),
        title: const Text(
          'Game Results',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Final Scores:',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            ...sortedPlayers.asMap().entries.map((entry) {
              final index = entry.key;
              final playerId = entry.value.key;
              final score = entry.value.value;

              // Find player name from participants
              String playerName = 'User ${playerId.substring(0, 4)}';
              final participants = widget.call.state.value.callParticipants;
              for (final participant in participants) {
                if (participant.userId == playerId) {
                  playerName = participant.name.isNotEmpty
                      ? participant.name
                      : playerName;
                  break;
                }
              }

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      '${index + 1}.',
                      style: TextStyle(
                        color: index == 0 ? Colors.amber : Colors.white,
                        fontWeight:
                            index == 0 ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        playerName,
                        style: TextStyle(
                          color: index == 0 ? Colors.amber : Colors.white,
                          fontWeight:
                              index == 0 ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                    Text(
                      '$score pts',
                      style: TextStyle(
                        color: index == 0 ? Colors.amber : Colors.white,
                        fontWeight:
                            index == 0 ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text(
              'Close',
              style: TextStyle(color: Colors.deepPurple),
            ),
          ),
          if (widget.isCreator)
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _startGame();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
              ),
              child: const Text('New Game'),
            ),
        ],
      ),
    );
  }

  // Vote function for when a participant sings with the given letter
  void _voteOnSinging(bool approve) async {
    if (!isGameStarted || hasVoted || activeUserId == currentUser?.uid) return;

    try {
      // Mark this user as having voted
      await FirebaseFirestore.instance
          .collection('voice_chat_rooms')
          .doc(widget.roomId)
          .update({
        'votedUsers': FieldValue.arrayUnion([currentUser!.uid]),
      });

      // If approved, increase the active user's score
      if (approve) {
        await FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .doc(widget.roomId)
            .update({
          'playerScores.$activeUserId': FieldValue.increment(5),
        });
      }

      setState(() {
        hasVoted = true;
      });

      // Show feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approve
              ? 'You approved the song! +5 points to ${activeUserName}'
              : 'You voted that the song does not match the letter ${currentRandomLetter}'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Error voting: $e');
    }
  }

  Future<void> _leaveRoom() async {
    try {
      await widget.call.leave();

      if (currentUser != null) {
        // If this was the active user, choose a new one
        final roomDoc = await FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .doc(widget.roomId)
            .get();

        if (roomDoc.exists) {
          final data = roomDoc.data();
          if (data != null) {
            final Map<String, dynamic> updates = {
              'participantCount': FieldValue.increment(-1),
              'participants': FieldValue.arrayRemove([currentUser!.uid]),
            };

            // If the leaving user was the active singer, need to choose a new one
            if (data['currentActiveUser'] == currentUser!.uid &&
                isGameStarted) {
              final participants =
                  List<String>.from(data['participants'] ?? []);
              participants.remove(currentUser!.uid);

              if (participants.isNotEmpty) {
                final random = Random();
                final newActiveUser =
                    participants[random.nextInt(participants.length)];
                final newLetter = alphabet[random.nextInt(alphabet.length)];

                updates['currentActiveUser'] = newActiveUser;
                updates['currentLetter'] = newLetter;
                updates['currentRoundStartTime'] = DateTime.now();
                updates['votedUsers'] = [];
              }
            }

            // If creator is leaving and game is in progress, end the game
            if (data['creatorId'] == currentUser!.uid && isGameStarted) {
              updates['gameStarted'] = false;
              updates['gameEndTime'] = null;
            }

            // Remove player's score
            updates['playerScores.${currentUser!.uid}'] = FieldValue.delete();

            await FirebaseFirestore.instance
                .collection('voice_chat_rooms')
                .doc(widget.roomId)
                .update(updates);

            // Check if room should be marked inactive
            final updatedDoc = await FirebaseFirestore.instance
                .collection('voice_chat_rooms')
                .doc(widget.roomId)
                .get();

            if (updatedDoc.exists) {
              final updatedData = updatedDoc.data();
              if (updatedData != null &&
                  (updatedData['participantCount'] <= 0 ||
                      (updatedData['participants'] as List).isEmpty)) {
                await FirebaseFirestore.instance
                    .collection('voice_chat_rooms')
                    .doc(widget.roomId)
                    .update({'isActive': false});
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error leaving voice chat: $e');
    }
  }

  Future<void> _approveParticipant(Map<String, dynamic> participant) async {
    final roomRef = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId);
    try {
      // Update Firestore to remove from waiting and add to joined
      debugPrint("Participant : $participant");
      await roomRef.update({
        'waitingParticipants': FieldValue.arrayRemove([participant]),
        'joinedParticipants': FieldValue.arrayUnion([participant]),
        'participants': FieldValue.arrayUnion([participant]),
        'participantCount': FieldValue.increment(1),
        'playerScores.${participant['uid']}': 0, // Initialize score
      });

      // Close the dialog
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error approving participant: $e')));
    }
  }

  // Reject a waiting participant
  Future<void> _rejectParticipant(Map<String, dynamic> participant) async {
    final roomRef = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId);
    try {
      await roomRef.update({
        'waitingParticipants': FieldValue.arrayRemove([participant]),
      });
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rejected ${participant['name']}')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rejecting participant: $e')));
    }
  }

  void _showWaitingParticipants() async {
    final roomDoc = await FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId)
        .get();
    final data = roomDoc.data();
    final waitingParticipants =
        data?['waitingParticipants'] as List<dynamic>? ?? [];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Waiting Participants"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              itemCount: waitingParticipants.length,
              itemBuilder: (context, index) {
                final participant = waitingParticipants[index];
                return ListTile(
                  title: Text(participant['name']),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () => _approveParticipant(participant),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => _rejectParticipant(participant),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Close"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _toggleMicrophone() async {
    try {
      // Determine the desired muted state
      final desiredMuted = !isMicMuted;
      final desiredEnabled = !desiredMuted;

      debugPrint(
          'Toggling microphone: desiredMuted=$desiredMuted, desiredEnabled=$desiredEnabled');

      if (desiredEnabled) {
        // Request permissions when enabling
        debugPrint('Requesting audio permissions');
        try {
          await widget.call
              .requestPermissions([stream_video.CallPermission.sendAudio]);
          debugPrint('Audio permissions granted');
        } catch (e) {
          debugPrint('Error requesting permissions: $e');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Failed to request microphone permission')),
          );
          return;
        }
      }

      // Set microphone state
      debugPrint('Setting microphone enabled: $desiredEnabled');
      await widget.call.setMicrophoneEnabled(enabled: desiredEnabled);
      debugPrint(desiredEnabled ? 'Microphone enabled' : 'Microphone disabled');

      // Update UI
      setState(() {
        isMicMuted = desiredMuted;
        debugPrint('UI updated: isMicMuted=$isMicMuted');
      });
    } catch (e) {
      debugPrint('Error toggling microphone: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error toggling microphone: $e')),
      );
    }
  }

  String _generateRoomLink() {
    return 'https://websonix.world/antakshari?roomId=${widget.roomId}';
  }

// Share the voice chat room link
  Future<void> _shareLink() async {
    final link = _generateRoomLink();
    await Share.share(link);
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  // CUSTOM ROOM -  Basically one of the room in the available rooms
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(
          widget.roomName,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: const Color(0xFF2A1B3D),
        elevation: 0,
        actions: [
          if (widget.accessType == 'public' &&
              widget.isCreator) // Show only to the host in public rooms
            IconButton(
              icon: const Icon(Icons.people), // People icon
              tooltip: 'Show Participants',
              onPressed: _showWaitingParticipants, // Show waiting participants
            ),
          // Share button for all users
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Room Link',
            onPressed: _shareLink, // Share the room link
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
              // Game status bar with timer - Redesigned with gradient
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2A1B3D), Color(0xFF3C2A5B)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Antakshari Room",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        // Game timer with enhanced design
                        if (isGameStarted)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color:
                                    Colors.deepPurple.shade200.withOpacity(0.4),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.timer_outlined,
                                  color: Colors.white70,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _formatTime(remainingGameSeconds),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Participant counter with icon
                        StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('voice_chat_rooms')
                              .doc(widget.roomId)
                              .snapshots(),
                          builder: (context, snapshot) {
                            // Get the device screen width for responsive design
                            final screenWidth =
                                MediaQuery.of(context).size.width;
                            final isSmallScreen = screenWidth < 600;

                            if (snapshot.hasData && snapshot.data != null) {
                              final data = snapshot.data!.data()
                                  as Map<String, dynamic>?;
                              final participantCount =
                                  data?['participantCount'] ?? 0;

                              return Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: isSmallScreen ? 8 : 12,
                                    vertical: isSmallScreen ? 4 : 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(
                                      isSmallScreen ? 12 : 16),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.people_outline,
                                      color: Colors.white70,
                                      size: isSmallScreen ? 14 : 16,
                                    ),
                                    SizedBox(width: isSmallScreen ? 4 : 6),
                                    Text(
                                      "$participantCount participant${participantCount == 1 ? '' : 's'}",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w500,
                                        fontSize: isSmallScreen ? 12 : 14,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: isSmallScreen ? 8 : 12,
                                  vertical: isSmallScreen ? 4 : 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(
                                    isSmallScreen ? 12 : 16),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: isSmallScreen ? 14 : 16,
                                    height: isSmallScreen ? 14 : 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: isSmallScreen ? 1.5 : 2,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  SizedBox(width: isSmallScreen ? 6 : 8),
                                  Text(
                                    "Loading...",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: isSmallScreen ? 12 : 14,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        // My score display with enhanced design
                        if (isGameStarted)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.amber.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.emoji_events_outlined,
                                  color: Colors.amber,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "$myScore pts",
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Game controls for creator with enhanced button
              if (widget.isCreator && !isGameStarted)
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: ElevatedButton.icon(
                    onPressed: _startGame,
                    icon: const Icon(Icons.play_arrow_rounded, size: 24),
                    label: const Text(
                      "Start Antakshari Game",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                      shadowColor: Colors.deepPurple.withOpacity(0.5),
                    ),
                  ),
                ),

              // Current singer and letter indicator with enhanced card design
              if (isGameStarted)
                Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3C2A5B), Color(0xFF2A1B3D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.deepPurple.shade300.withOpacity(0.3),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF000000).withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Current singer info
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.music_note,
                                      color: Colors.white70,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      "Current Singer",
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  activeUserName.isEmpty
                                      ? "Selecting..."
                                      : activeUserName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            // Letter indicator with enhanced design
                            Column(
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.text_fields,
                                      color: Colors.white70,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      "Sing with",
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Colors.deepPurple,
                                        Color(0xFF6A3DE8)
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.deepPurple.withOpacity(0.4),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    currentRandomLetter,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 24,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            // Time left indicator
                            Column(
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.timer,
                                      color: Colors.white70,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      "Time left",
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: remainingRoundSeconds <= 10
                                        ? Colors.red.withOpacity(0.2)
                                        : Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: remainingRoundSeconds <= 10
                                          ? Colors.red.withOpacity(0.3)
                                          : Colors.white.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    "$remainingRoundSeconds sec",
                                    style: TextStyle(
                                      color: remainingRoundSeconds <= 10
                                          ? Colors.red.shade300
                                          : Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Voting controls with enhanced buttons
                        if (isGameStarted &&
                            activeUserId.isNotEmpty &&
                            currentUser != null &&
                            activeUserId != currentUser!.uid &&
                            !hasVoted)
                          Container(
                            margin: const EdgeInsets.only(top: 20),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  "Did they sing with the correct letter?",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () => _voteOnSinging(true),
                                      icon: const Icon(
                                          Icons.check_circle_outline,
                                          color: Colors.green),
                                      label: const Text(
                                        "Yes",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            Colors.green.withOpacity(0.2),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          side: BorderSide(
                                            color:
                                                Colors.green.withOpacity(0.3),
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    ElevatedButton.icon(
                                      onPressed: () => _voteOnSinging(false),
                                      icon: const Icon(Icons.cancel_outlined,
                                          color: Colors.red),
                                      label: const Text(
                                        "No",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            Colors.red.withOpacity(0.2),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          side: BorderSide(
                                            color: Colors.red.withOpacity(0.3),
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                        // If user has already voted - improved message
                        if (isGameStarted && hasVoted)
                          Container(
                            margin: const EdgeInsets.only(top: 16),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.how_to_vote_outlined,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  "Vote recorded! Waiting for next turn...",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // If user is the current singer - highlighted message
                        if (isGameStarted && activeUserId == currentUser?.uid)
                          Container(
                            margin: const EdgeInsets.only(top: 16),
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.greenAccent.withOpacity(0.2),
                                  Colors.green.withOpacity(0.1),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.greenAccent.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.music_note,
                                  color: Colors.greenAccent,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    "It's your turn! Sing a song starting with the letter '$currentRandomLetter'",
                                    style: const TextStyle(
                                      color: Colors.greenAccent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

              // Participants list with enhanced cards
              Expanded(
                child: participants.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.groups_outlined,
                              color: Colors.white.withOpacity(0.4),
                              size: 48,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              "No participants yet",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Waiting for others to join...",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: participants.length,
                        itemBuilder: (context, index) {
                          final participant = participants[index];
                          final isLocalUser =
                              participant.userId == currentUser?.uid;
                          final isSpeaking = participant.audioLevel > 0.1;
                          final isAudioEnabled = participant.audioLevel > 0.0;
                          final isActiveSinger =
                              participant.userId == activeUserId;

                          // Get player score if game is started
                          int playerScore = 0;
                          if (isGameStarted &&
                              playerScores.containsKey(participant.userId)) {
                            playerScore = playerScores[participant.userId];
                          }

                          return Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isActiveSinger
                                    ? [
                                        const Color(0xFF3C2A5B),
                                        const Color(0xFF4C3A6B)
                                      ]
                                    : [
                                        const Color(0xFF2A1B3D),
                                        const Color(0xFF1F1630)
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isActiveSinger
                                    ? Colors.amber.withOpacity(0.7)
                                    : (isSpeaking
                                        ? Colors.deepPurple.withOpacity(0.7)
                                        : Colors.transparent),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      const Color(0xFF000000).withOpacity(0.15),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 16),
                              leading: Stack(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: (isActiveSinger
                                                  ? Colors.amber
                                                  : Colors.deepPurple)
                                              .withOpacity(0.3),
                                          spreadRadius: 1,
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: CircleAvatar(
                                      backgroundColor: isActiveSinger
                                          ? Colors.amber.withOpacity(0.8)
                                          : Colors.deepPurple.withOpacity(0.8),
                                      radius: 24,
                                      child: ClipOval(
                                        child: Image.asset(
                                          'lib/assets/avatar${(widget.joinedParticipants.firstWhere(
                                            (p) => p['uid'] == participant.userId,
                                            orElse: () => {'avatarIndex': 0},
                                          )['avatarIndex'] + 1)}.png',
                                          fit: BoxFit.cover,
                                          width: 48,
                                          height: 48,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (isActiveSinger)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.red,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  Colors.black.withOpacity(0.2),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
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
                                  if (isSpeaking)
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.greenAccent,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1,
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
                                        : "User ${participant.userId.substring(0, 4)}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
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
                                        color:
                                            Colors.deepPurple.withOpacity(0.5),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        "You",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isSpeaking
                                              ? Colors.greenAccent
                                                  .withOpacity(0.2)
                                              : Colors.white.withOpacity(0.05),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              isSpeaking
                                                  ? Icons.graphic_eq
                                                  : Icons.volume_mute,
                                              color: isSpeaking
                                                  ? Colors.greenAccent
                                                  : Colors.white70,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              isSpeaking
                                                  ? "Speaking"
                                                  : "Silent",
                                              style: TextStyle(
                                                color: isSpeaking
                                                    ? Colors.greenAccent
                                                    : Colors.white70,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isGameStarted) ...[
                                        const SizedBox(width: 12),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.amber.withOpacity(0.2),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.emoji_events,
                                                color: Colors.amber,
                                                size: 14,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                "$playerScore pts",
                                                style: const TextStyle(
                                                  color: Colors.amber,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ]
                                    ],
                                  ),
                                  if (isActiveSinger)
                                    Container(
                                      margin: const EdgeInsets.only(top: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.amber.withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.music_note,
                                            color: Colors.amber,
                                            size: 14,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            "Currently singing",
                                            style: TextStyle(
                                              color: Colors.amber,
                                              fontStyle: FontStyle.italic,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isAudioEnabled
                                      ? Colors.deepPurple.withOpacity(0.2)
                                      : Colors.red.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isAudioEnabled ? Icons.mic : Icons.mic_off,
                                  color: isAudioEnabled
                                      ? Colors.white
                                      : Colors.red.shade300,
                                  size: 20,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Bottom call controls

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2C1A4C), Color(0xFF1A0E2A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    InkWell(
                      onTap: _toggleMicrophone,
                      borderRadius: BorderRadius.circular(50),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isMicMuted ? Colors.red : Colors.green,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 6,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Icon(
                              isMicMuted ? Icons.mic_off : Icons.mic,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isMicMuted ? "Unmute" : "Mute",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        _leaveRoom();
                        Navigator.of(context).pop();
                      },
                      borderRadius: BorderRadius.circular(50),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 6,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.call_end,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Leave",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            ],
          );
        },
      ),
    );
  }
}
