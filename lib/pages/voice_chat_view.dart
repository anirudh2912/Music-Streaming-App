import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'dart:async';
import 'dart:math';

class VoiceChatView extends StatefulWidget {
  final stream_video.Call call;
  final String roomId;
  final String roomName;
  final bool isCreator; // True if this user created the room

  const VoiceChatView({
    Key? key,
    required this.call,
    required this.roomId,
    required this.roomName,
    required this.isCreator,
  }) : super(key: key);

  @override
  State<VoiceChatView> createState() => _VoiceChatViewState();
}

class _VoiceChatViewState extends State<VoiceChatView> {
  bool isMicMuted = false;
  final currentUser = FirebaseAuth.instance.currentUser;

  late StreamSubscription<stream_video.CallState> _callStateSubscription;
  late StreamSubscription<DocumentSnapshot> _roomStateSubscription;

  // Game and call state variables
  String currentRandomLetter = "";
  bool isGameStarted = false;
  int remainingGameSeconds = 5 * 60;
  int remainingRoundSeconds = 40;
  String activeUserId = "";
  String activeUserName = "";
  bool hasVoted = false;
  int myScore = 0;
  Map<String, dynamic> playerScores = {};

  Timer? gameTimer;
  Timer? letterRotationTimer;
  Timer? roundCountdownTimer;

  @override
  void initState() {
    super.initState();

    // Listen to call state changes.
    _callStateSubscription = widget.call.state.valueStream.listen((callState) {
      _onCallStateChanged();
    });

    // Listen to room state changes.
    _roomStateSubscription = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId)
        .snapshots()
        .listen(_onRoomStateChanged);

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
    // Update UI based on call state changes (e.g., update active user name)
    if (mounted) {
      setState(() {
        // (Your logic to update active user name goes here.)
      });
    }
  }

  void _onRoomStateChanged(DocumentSnapshot snapshot) {
    if (!snapshot.exists || !mounted) return;
    final data = snapshot.data() as Map<String, dynamic>?;
    if (data == null) return;

    setState(() {
      currentRandomLetter = data['currentLetter'] ?? "";
      isGameStarted = data['gameStarted'] ?? false;
      activeUserId = data['currentActiveUser'] ?? "";
      playerScores = data['playerScores'] ?? {};
      if (currentUser != null && playerScores.containsKey(currentUser!.uid)) {
        myScore = playerScores[currentUser!.uid];
      }
      // Additional game timer, round countdown logic if needed...
    });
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

  Future<void> _leaveRoom() async {
    try {
      await widget.call.leave();
      // Update the Firestore room document accordingly.
    } catch (e) {
      // Handle error on leaving room.
    }
  }

  void _toggleMicrophone() async {
    try {
      final enabled = !isMicMuted;
      await widget.call.setMicrophoneEnabled(enabled: enabled);
      setState(() {
        isMicMuted = enabled;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to toggle microphone: $e')),
      );
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  /// --- HOST APPROVAL PANEL ---
  /// This widget is only visible when the user is the host.
  Widget _buildHostApprovalPanel() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('voice_chat_rooms')
          .doc(widget.roomId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final data = snapshot.data!.data() as Map<String, dynamic>?;
        if (data == null) return const SizedBox();

        final List<dynamic> waitingParticipants =
            data['waitingParticipants'] as List<dynamic>? ?? [];

        if (waitingParticipants.isEmpty) return const SizedBox();

        return Container(
          color: Colors.black45,
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Waiting for Approval",
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Column(
                children: waitingParticipants.map((participant) {
                  final String uid = participant['uid'] ?? 'N/A';
                  final String name = participant['name'] ?? 'Unknown';

                  return Card(
                    color: Colors.white12,
                    child: ListTile(
                      title: Text(
                        name,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      subtitle: Text(
                        "UID: $uid",
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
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
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Approve a waiting participant: Remove from waitingParticipants and add uid to joinedParticipants.
  Future<void> _approveParticipant(Map<String, dynamic> participant) async {
    final roomRef = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId);

    try {
      // Manually remove by filtering
      final roomSnapshot = await roomRef.get();
      final data = roomSnapshot.data() as Map<String, dynamic>;
      final List<dynamic> currentWaiting =
          List.from(data['waitingParticipants'] ?? []);

      final updatedWaiting =
          currentWaiting.where((p) => p['uid'] != participant['uid']).toList();

      await roomRef.update({
        'waitingParticipants': updatedWaiting,
        'joinedParticipants': FieldValue.arrayUnion([participant['uid']]),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Approved ${participant['name']}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error approving participant: $e')),
      );
    }
  }

  /// Reject a waiting participant: Simply remove from waitingParticipants.
  Future<void> _rejectParticipant(Map<String, dynamic> participant) async {
    final roomRef = FirebaseFirestore.instance
        .collection('voice_chat_rooms')
        .doc(widget.roomId);

    try {
      // Manually fetch and filter waitingParticipants list
      final roomSnapshot = await roomRef.get();
      final data = roomSnapshot.data() as Map<String, dynamic>;
      final List<dynamic> currentWaiting =
          List.from(data['waitingParticipants'] ?? []);

      // Filter out the participant by UID
      final updatedWaiting =
          currentWaiting.where((p) => p['uid'] != participant['uid']).toList();

      await roomRef.update({
        'waitingParticipants': updatedWaiting,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rejected ${participant['name']}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error rejecting participant: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // For host (creator) and listener, you might show different layouts.
    // Here we wrap the UI in a Column so the host can see the approval panel above the rest.
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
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
      body: Column(
        children: [
          if (widget.isCreator) _buildHostApprovalPanel(),
          Expanded(
            child: Center(
              child: Text(
                "Voice Chat Room UI goes here.\n\n"
                "This view handles call state, game logic, participant list, etc.",
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Mute / Unmute Button
            InkWell(
              onTap: _toggleMicrophone,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isMicMuted ? Colors.red : Colors.green,
                      shape: BoxShape.circle,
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
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            // Leave Button
            InkWell(
              onTap: () {
                _leaveRoom();
                Navigator.of(context).pop();
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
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
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
