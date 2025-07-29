// File: lib/pages/voicechat.dart
// This file has been migrated from Firestore to CosmosDbService (MongoDB via mongo_dart)
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:websonix/services/cosmos_rest_service.dart';
import 'dart:async';
import 'dart:math';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class VoiceChatRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final bool isCreator;
  final String accessType;

  const VoiceChatRoomScreen({
    Key? key,
    required this.roomId,
    required this.roomName,
    required this.isCreator,
    required this.accessType,
  }) : super(key: key);

  @override
  State<VoiceChatRoomScreen> createState() => _VoiceChatRoomScreenState();
}

class _VoiceChatRoomScreenState extends State<VoiceChatRoomScreen> {
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;
  String? createdRoomId;
  String? _joiningRoomId;
  Timer? _refreshTimer;
  int _waitingParticipantsCount = 0;

  @override
  void initState() {
    super.initState();
    // Initial refresh only for creators
    if (widget.isCreator) {
      _refreshWaitingCount();
    }
  }

  @override
  void dispose() {
    _roomController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  // Manual refresh method for waiting count
  Future<void> _manualRefreshWaitingCount() async {
    if (widget.isCreator) {
      await _refreshWaitingCount();
    }
  }

  // Add method to refresh waiting count without showing dialog
  Future<void> _refreshWaitingCount() async {
    try {
      final cosmos = CosmosRestService();
      final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);

      if (roomDoc != null && mounted) {
        final waitingParticipants = List<Map<String, dynamic>>.from(
            roomDoc['waitingParticipants'] ?? []);

        setState(() {
          _waitingParticipantsCount = waitingParticipants.length;
        });

        print('[VOICE_CHAT][DEBUG] Updated waiting count: $_waitingParticipantsCount');
      }
    } catch (e) {
      print('[VOICE_CHAT][ERROR] Error refreshing waiting count: $e');
    }
  }

  // Host creates a voice chat room.
  Future<void> _createVoiceChatRoom() async {
    if (_roomController.text.trim().isEmpty) return;
    setState(() => isCreatingRoom = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      final cosmos = CosmosRestService();
      final roomId = DateTime.now().millisecondsSinceEpoch.toString();

      final roomDoc = {
        'id': roomId,
        'name': _roomController.text.trim(),
        'creatorName': user.displayName ?? 'Anonymous',
        'creatorId': user.uid,
        'isActive': true,
        'participantCount': 1,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'waitingParticipants': <Map<String, dynamic>>[],
        'joinedParticipants': <Map<String, dynamic>>[
          {
            'uid': user.uid,
            'name': user.displayName ?? 'Anonymous',
          }
        ],
        'gameStarted': false,
        'gameEndTime': null,
        'currentActiveUser': '',
        'playerScores': <String, dynamic>{},
        'currentRoundStartTime': null,
        'accessType': widget.accessType,
      };

      // Use the updated insertOne method - partition key handled automatically
      await cosmos.insertOne('voice_chat_rooms', roomDoc);

      print('[VOICE_CHAT][DEBUG] Room created successfully: $roomId');

      setState(() {
        createdRoomId = roomId;
      });
    } catch (e) {
      print('[VOICE_CHAT][ERROR] Error creating room: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  // Function to show waiting participants with fresh data
  void _showWaitingParticipants() async {
    print('[VOICE_CHAT][DEBUG] _showWaitingParticipants method called!');
    print('[VOICE_CHAT][DEBUG] Room ID: ${widget.roomId}');
    print('[VOICE_CHAT][DEBUG] Is Creator: ${widget.isCreator}');

    // Show loading dialog first
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Loading participants...'),
          ],
        ),
      ),
    );

    try {
      final cosmos = CosmosRestService();

      print('[VOICE_CHAT][DEBUG] Fetching fresh room data for: ${widget.roomId}');

      // Use findOne method - partition key handled automatically
      final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);

      // Close loading dialog
      Navigator.of(context).pop();

      if (roomDoc == null) {
        print('[VOICE_CHAT][ERROR] Room not found: ${widget.roomId}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Room not found')),
        );
        return;
      }

      final waitingParticipants = List<Map<String, dynamic>>.from(
          roomDoc['waitingParticipants'] ?? []);

      print('[VOICE_CHAT][DEBUG] Found ${waitingParticipants.length} waiting participants');
      print('[VOICE_CHAT][DEBUG] Participants: $waitingParticipants');

      // Update the badge count
      setState(() {
        _waitingParticipantsCount = waitingParticipants.length;
      });

      // Show dialog with waiting participants
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text('Waiting Participants (${waitingParticipants.length})'),
                content: Container(
                  width: double.maxFinite,
                  height: waitingParticipants.isEmpty ? 150 : 400,
                  child: waitingParticipants.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.people_outline, size: 48, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('No participants waiting', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: waitingParticipants.length,
                          itemBuilder: (context, index) {
                            final participant = waitingParticipants[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.deepPurple,
                                  child: Text(
                                    participant['name']?.substring(0, 1).toUpperCase() ?? 'U',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                title: Text(
                                  participant['name'] ?? 'Unknown User',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                                subtitle: const Text('Waiting for approval'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.check_circle, color: Colors.green),
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        _approveParticipant(participant);
                                      },
                                      tooltip: 'Approve',
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.cancel, color: Colors.red),
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        _rejectParticipant(participant);
                                      },
                                      tooltip: 'Reject',
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                actions: [
                  TextButton.icon(
                    onPressed: () async {
                      print('[VOICE_CHAT][DEBUG] Refresh button clicked!');
                      Navigator.of(context).pop();
                      _showWaitingParticipants(); // Refresh the dialog
                    },
                    icon: const Icon(Icons.refresh, color: Colors.blue),
                    label: const Text('Refresh', style: TextStyle(color: Colors.blue)),
                  ),
                  TextButton(
                    onPressed: () {
                      print('[VOICE_CHAT][DEBUG] Close button clicked!');
                      Navigator.of(context).pop();
                    },
                    child: const Text('Close', style: TextStyle(color: Colors.grey)),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (e) {
      // Close loading dialog if still open
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }

      print('[VOICE_CHAT][ERROR] Error fetching waiting participants: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading participants: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Approve a waiting participant
  Future<void> _approveParticipant(Map<String, dynamic> participant) async {
    try {
      final cosmos = CosmosRestService();

      print('[VOICE_CHAT][DEBUG] Approving participant: ${participant['name']}');

      // Get current room data
      final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);

      if (roomDoc == null) {
        throw Exception('Room not found');
      }

      // Get current lists
      final currentWaiting = List<Map<String, dynamic>>.from(
          roomDoc['waitingParticipants'] ?? []);
      final currentJoined = List<Map<String, dynamic>>.from(
          roomDoc['joinedParticipants'] ?? []);

      // Remove from waiting list
      final updatedWaiting = currentWaiting
          .where((p) => p['uid'] != participant['uid'])
          .toList();

      // Add to joined list
      final updatedJoined = [...currentJoined, participant];

      // Update the room using updateOne method
      await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
        'waitingParticipants': updatedWaiting,
        'joinedParticipants': updatedJoined,
        'participantCount': updatedJoined.length,
      });

      print('[VOICE_CHAT][DEBUG] Participant approved successfully');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${participant['name']} has been approved'),
          backgroundColor: Colors.green,
        ),
      );

      // Refresh the waiting count
      _refreshWaitingCount();
    } catch (e) {
      print('[VOICE_CHAT][ERROR] Error approving participant: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error approving participant: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Reject a waiting participant
  Future<void> _rejectParticipant(Map<String, dynamic> participant) async {
    try {
      final cosmos = CosmosRestService();

      print('[VOICE_CHAT][DEBUG] Rejecting participant: ${participant['name']}');

      // Get current room data
      final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);

      if (roomDoc == null) {
        throw Exception('Room not found');
      }

      // Get current waiting list
      final currentWaiting = List<Map<String, dynamic>>.from(
          roomDoc['waitingParticipants'] ?? []);

      // Remove from waiting list
      final updatedWaiting = currentWaiting
          .where((p) => p['uid'] != participant['uid'])
          .toList();

      // Update the room using updateOne method
      await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
        'waitingParticipants': updatedWaiting,
      });

      print('[VOICE_CHAT][DEBUG] Participant rejected successfully');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${participant['name']} has been rejected'),
          backgroundColor: Colors.orange,
        ),
      );

      // Refresh the waiting count
      _refreshWaitingCount();
    } catch (e) {
      print('[VOICE_CHAT][ERROR] Error rejecting participant: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error rejecting participant: $e'),
          backgroundColor: Colors.red,
        ),
      );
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
          if (widget.accessType == 'public' && widget.isCreator)
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.people),
                  tooltip: 'Show Participants',
                  onPressed: _showWaitingParticipants,
                ),
                if (_waitingParticipantsCount > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        _waitingParticipantsCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Room Link',
            onPressed: _shareLink,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: (() async {
          final cosmos = CosmosRestService();
          final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
          final db = dotenv.env['COSMOSDB_DATABASE'];
          final collection = dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ??
              'voice_chat_rooms';
          final url =
              'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
          final body = {"query": "SELECT * FROM c WHERE c.isActive = true"};
          final result =
              await cosmos.queryCosmos(url: url, method: 'POST', body: body);
          final docs =
              (result['Documents'] ?? result['documents'] ?? []) as List;
          return docs.map((doc) => doc as Map<String, dynamic>).toList();
        })(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
                  strokeWidth: 2.0,
                ),
              ),
            );
          }
          final rooms = snapshot.data ?? [];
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
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      spreadRadius: 1,
                      blurRadius: 5,
                      offset: Offset(0, 3),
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
                          children: const [
                            Icon(
                              Icons.mic_off_rounded,
                              size: 70,
                              color: Colors.white38,
                            ),
                            SizedBox(height: 16),
                            Text(
                              "No active Antakshari rooms",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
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
                          final room = rooms[index];
                          final roomId = room['id'];
                          final participantCount =
                              room['participantCount'] ?? 0;
                          final gameStarted = room['gameStarted'] ?? false;
                          final creationTime = room['createdAt'] != null
                              ? DateTime.parse(room['createdAt'] as String)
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
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black38,
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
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
                                    if (room['participants'] != null)
                                      Wrap(
                                        spacing: isSmallScreen ? 6 : 8,
                                        runSpacing: isSmallScreen ? 6 : 8,
                                        children: _generateParticipantAvatars(
                                          room['participants'] as List<dynamic>? ??
                                              [],
                                          isSmallScreen: isSmallScreen,
                                        ),
                                      ),
                                    SizedBox(height: spacerHeight),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: _joiningRoomId == roomId
                                            ? null
                                            : () async {
                                                setState(() {
                                                  _joiningRoomId = roomId;
                                                });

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
                                                  final client = stream_video
                                                      .StreamVideo.instance;
                                                  final currentUserId =
                                                      client.currentUser.id;

                                                  if (currentUserId.isEmpty) {
                                                    ScaffoldMessenger.of(context)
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
                                                  call.connectOptions = stream_video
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

                                                    final cosmos =
                                                        CosmosRestService();
                                                    final baseUrl = dotenv.env[
                                                        'COSMOSDB_BASE_URL'];
                                                    final db = dotenv.env[
                                                        'COSMOSDB_DATABASE'];
                                                    final collection = dotenv.env[
                                                            'COSMOSDB_VOICE_CHAT_COLLECTION'] ??
                                                        'voice_chat_rooms';
                                                    final docUrl =
                                                        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/$roomId';
                                                    await cosmos.queryCosmos(
                                                      url: docUrl,
                                                      method: 'PUT',
                                                      body: {
                                                        'id': roomId,
                                                        r'$inc': {
                                                          'participantCount': 1
                                                        },
                                                        r'$addToSet': {
                                                          'participants':
                                                              user.uid
                                                        },
                                                        r'$set': {
                                                          'playerScores.${user.uid}':
                                                              0
                                                        },
                                                      },
                                                    );

                                                    final roomDoc =
                                                        await CosmosRestService()
                                                            .queryCosmos(
                                                                url: docUrl,
                                                                method: 'GET');
                                                    final joinedParticipants = List<
                                                            Map<String,
                                                                dynamic>>.from(
                                                        roomDoc?[
                                                                'joinedParticipants'] ??
                                                            []);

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
                                                            joinedParticipants:
                                                                joinedParticipants,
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
                                                    ScaffoldMessenger.of(context)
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
    const List<Color> purpleShades = [
      Color(0xFF5C7AEA),
      Color(0xFF3E9278),
      Color(0xFFBA6560),
      Color(0xFF9376E0),
      Color(0xFFE17055),
      Color(0xFFEFB46C),
      Color(0xFF26A9B5),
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
    required this.joinedParticipants,
  }) : super(key: key);

  @override
  State<VoiceChatView> createState() => _VoiceChatViewState();
}

class _VoiceChatViewState extends State<VoiceChatView> {
  bool _isVoting = false;
String _voteResult = '';
  bool isMicMuted = false;
  bool isSpeakerOn = true;
  final currentUser = FirebaseAuth.instance.currentUser;
  int _waitingParticipantsCount = 0;

  late StreamSubscription<stream_video.CallState> _callStateSubscription;
  Timer? _roomStatePollingTimer;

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
  Timer? _gameTimer;
  Timer? _roundTimer;

  int remainingGameSeconds = 5 * 60; // 5 minutes in seconds
  int remainingRoundSeconds = 40; // 40 seconds for each round

  @override
  void initState() {
    super.initState();
    _initializeVoiceChat();
    _startPollingRoom();
    _startGameTimer();
  }

  void _initializeVoiceChat() {
    _callStateSubscription = widget.call.state.valueStream.listen((callState) {
      _onCallStateChanged();
    });
  }

  void _startPollingRoom() {
    _roomStatePollingTimer?.cancel();
    _roomStatePollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _refreshRoomData();
    });
  }

  void _onCallStateChanged() {
    setState(() {});
  }

  Future<void> _showWaitingParticipants() async {
    try {
      final cosmos = CosmosRestService();
      final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);
      
      if (roomDoc == null || !mounted) return;
      
      final waitingParticipants = List<Map<String, dynamic>>.from(roomDoc['waitingParticipants'] ?? []);
      
      if (!mounted) return;
      
      setState(() {
        _waitingParticipantsCount = waitingParticipants.length;
      });
      
      if (!mounted) return;
      
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Waiting Participants'),
            content: SizedBox(
              width: double.maxFinite,
              child: waitingParticipants.isEmpty
                  ? const Center(
                      child: Text('No one is waiting to join'),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: waitingParticipants.length,
                      itemBuilder: (context, index) {
                        final participant = waitingParticipants[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepPurple,
                            child: Text(
                              participant['name']?.substring(0, 1).toUpperCase() ?? '?',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(participant['name'] ?? 'Unknown User'),
                          trailing: widget.isCreator
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.check, color: Colors.green),
                                      onPressed: () async {
                                        // Approve participant
                                        await _approveParticipant(participant);
                                        if (mounted) {
                                          Navigator.of(context).pop();
                                        }
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close, color: Colors.red),
                                      onPressed: () async {
                                        // Reject participant
                                        await _rejectParticipant(participant);
                                        if (mounted) {
                                          Navigator.of(context).pop();
                                        }
                                      },
                                    ),
                                  ],
                                )
                              : null,
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading participants: $e')),
        );
      }
    }
  }
  
Future<void> _approveParticipant(Map<String, dynamic> participant) async {
  try {
    print('[APPROVE][DEBUG] Approving participant: ${participant.toString()}');
    
    final cosmos = CosmosRestService();
    
    // Add partition key header for all operations
    final headers = <String, String>{
      'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'
    };
    
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId, extraHeaders: headers);
    
    if (roomDoc == null) {
      print('[APPROVE][ERROR] Room document not found');
      return;
    }
    
    // Get current lists
    final waitingParticipants = List<Map<String, dynamic>>.from(roomDoc['waitingParticipants'] ?? []);
    final joinedParticipants = List<Map<String, dynamic>>.from(roomDoc['joinedParticipants'] ?? []);
    
    print('[APPROVE][DEBUG] Current waiting: ${waitingParticipants.length}, joined: ${joinedParticipants.length}');
    
    // Remove from waiting participants (use 'uid' not 'userId')
    waitingParticipants.removeWhere((p) => p['uid'] == participant['uid']);
    
    // Add to joined participants if not already there
    bool alreadyJoined = joinedParticipants.any((p) => p['uid'] == participant['uid']);
    if (!alreadyJoined) {
      joinedParticipants.add(participant);
    }
    
    // Update the room
    await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
      'waitingParticipants': waitingParticipants,
      'joinedParticipants': joinedParticipants,
      'participantCount': joinedParticipants.length,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    }, extraHeaders: headers);
    
    print('[APPROVE][DEBUG] ✅ Participant approved and moved to joined list');
    
    if (mounted) {
      setState(() {
        _waitingParticipantsCount = waitingParticipants.length;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${participant['name']} approved and joined the room')),
      );
    }
  } catch (e) {
    print('[APPROVE][ERROR] Error approving participant: $e');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error approving participant: $e')),
      );
    }
  }
}

Future<void> _rejectParticipant(Map<String, dynamic> participant) async {
  try {
    print('[REJECT][DEBUG] Rejecting participant: ${participant.toString()}');
    
    final cosmos = CosmosRestService();
    
    // Add partition key header
    final headers = <String, String>{
      'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'
    };
    
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId, extraHeaders: headers);
    
    if (roomDoc == null) {
      print('[REJECT][ERROR] Room document not found');
      return;
    }
    
    final waitingParticipants = List<Map<String, dynamic>>.from(roomDoc['waitingParticipants'] ?? []);
    
    // Remove from waiting participants (use 'uid' not 'userId')
    waitingParticipants.removeWhere((p) => p['uid'] == participant['uid']);
    
    await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
      'waitingParticipants': waitingParticipants,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    }, extraHeaders: headers);
    
    print('[REJECT][DEBUG] ✅ Participant rejected and removed from waiting list');
    
    if (mounted) {
      setState(() {
        _waitingParticipantsCount = waitingParticipants.length;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${participant['name']} rejected')),
      );
    }
  } catch (e) {
    print('[REJECT][ERROR] Error rejecting participant: $e');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error rejecting participant: $e')),
      );
    }
  }
}

void _startGameTimer() {
  _gameTimer?.cancel();
  _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
    if (!mounted) return;

    setState(() {
      if (isGameStarted) {
        if (remainingGameSeconds > 0) {
          remainingGameSeconds--;
        } else if (remainingGameSeconds == 0) {
          _endGame();
        }

        if (remainingRoundSeconds > 0) {
          remainingRoundSeconds--;
        } else if (remainingRoundSeconds == 0) {
          _startLetterRotationTimer();
        }
      }
    });
  });
}

void _startLetterRotationTimer() {
  _roundTimer?.cancel();
  _roundTimer = Timer(const Duration(seconds: 1), () async {
    try {
      final callParticipants = widget.call.state.value.callParticipants;
      if (callParticipants.isEmpty) {
        print('[GAME][ERROR] No participants available for turn rotation');
        return;
      }
      
      print('[GAME][DEBUG] Current active user: $activeUserId');
      print('[GAME][DEBUG] Available participants: ${callParticipants.map((p) => '${p.name}(${p.userId})').toList()}');
      
      // Find current participant index
      int currentIndex = -1;
      for (int i = 0; i < callParticipants.length; i++) {
        if (callParticipants[i].userId == activeUserId) {
          currentIndex = i;
          break;
        }
      }
      
      // If current user not found, start from 0
      if (currentIndex == -1) {
        print('[GAME][DEBUG] Current active user not found in participants, starting from index 0');
        currentIndex = 0;
      } else {
        // Move to next participant
        currentIndex = (currentIndex + 1) % callParticipants.length;
      }
      
      final nextParticipant = callParticipants[currentIndex];
      final random = Random();
      final newLetter = alphabet[random.nextInt(alphabet.length)];

      print('[GAME][DEBUG] Next participant: ${nextParticipant.name}(${nextParticipant.userId})');
      print('[GAME][DEBUG] New letter: $newLetter');

      final cosmos = CosmosRestService();
      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'
      };
      
      // Update the database with new turn information
      await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
        'currentActiveUser': nextParticipant.userId,
        'currentLetter': newLetter,
        'currentRoundStartTime': DateTime.now().toUtc().toIso8601String(),
        'votedUsers': [], // Reset votes for new turn
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      }, extraHeaders: headers);

      print('[GAME][DEBUG] ✅ Database updated successfully');

      // Update local state immediately for better UX
      if (mounted) {
        setState(() {
          activeUserId = nextParticipant.userId;
          currentRandomLetter = newLetter;
          remainingRoundSeconds = 40;
          hasVoted = false;
          _isVoting = false;
          _voteResult = '';
        });
        
        print('[GAME][DEBUG] ✅ Local state updated successfully');
        
        // Show notification about turn change
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nextParticipant.userId == currentUser?.uid 
                ? "Your turn! Sing with letter '$newLetter'"
                : "${nextParticipant.name.split('@').first}'s turn with letter '$newLetter'",
            ),
            backgroundColor: nextParticipant.userId == currentUser?.uid 
              ? Colors.green 
              : Colors.blue,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      
    } catch (e) {
      print('[GAME][ERROR] Error in letter rotation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error changing turn: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  });
}

void _startGame() async {
  if (!widget.isCreator) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Only the room creator can start the game')),
    );
    return;
  }

  try {
    final callParticipants = widget.call.state.value.callParticipants;
    if (callParticipants.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Need at least 2 participants to start the game')),
      );
      return;
    }

    print('[GAME][DEBUG] Starting game with ${callParticipants.length} participants');

    final now = DateTime.now();
    final endTime = now.add(const Duration(minutes: 5));

    final random = Random();
    activeParticipantIndex = random.nextInt(callParticipants.length);
    final activeParticipant = callParticipants[activeParticipantIndex];
    currentRandomLetter = alphabet[random.nextInt(alphabet.length)];

    print('[GAME][DEBUG] First player: ${activeParticipant.name}(${activeParticipant.userId})');
    print('[GAME][DEBUG] First letter: $currentRandomLetter');

    // Initialize player scores for all participants
    Map<String, int> initialScores = {};
    for (var participant in callParticipants) {
      initialScores[participant.userId] = 0;
    }

    final cosmos = CosmosRestService();
    
    // Add partition key header
    final headers = <String, String>{
      'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'
    };
    
    await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
      'gameStarted': true,
      'gameEndTime': endTime.toUtc().toIso8601String(),
      'currentActiveUser': activeParticipant.userId,
      'currentLetter': currentRandomLetter,
      'currentRoundStartTime': now.toUtc().toIso8601String(),
      'votedUsers': [],
      'playerScores': initialScores,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    }, extraHeaders: headers);

    print('[GAME][DEBUG] ✅ Game started successfully - Active user: ${activeParticipant.userId}, Letter: $currentRandomLetter');

    if (mounted) {
      setState(() {
        gameEndTime = endTime;
        remainingGameSeconds = 5 * 60;
        remainingRoundSeconds = 40;
        isGameStarted = true;
        activeUserId = activeParticipant.userId;
        playerScores = initialScores;
        hasVoted = false;
        _isVoting = false;
        _voteResult = '';
      });
      
      // Show game start notification
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            activeParticipant.userId == currentUser?.uid 
              ? "Game started! Your turn with letter '$currentRandomLetter'"
              : "Game started! ${activeParticipant.name.split('@').first}'s turn with letter '$currentRandomLetter'",
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }

    _startGameTimer();
    _startLetterRotationTimer();
  } catch (e) {
    print('[GAME][ERROR] Error starting game: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error starting game: $e')),
    );
  }
}

void _endGame() async {
  try {
    print('[GAME][DEBUG] Ending game');
    
    final cosmos = CosmosRestService();
    
    // Add partition key header
    final headers = <String, String>{
      'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'
    };
    
    await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
      'gameStarted': false,
      'gameEndTime': null,
      'currentActiveUser': '',
      'currentLetter': '',
      'currentRoundStartTime': null,
      'votedUsers': [],
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    }, extraHeaders: headers);

    print('[GAME][DEBUG] ✅ Game ended successfully');

    setState(() {
      isGameStarted = false;
      activeUserId = "";
      currentRandomLetter = "";
      remainingGameSeconds = 5 * 60;
      remainingRoundSeconds = 40;
      hasVoted = false;
    });

    _gameTimer?.cancel();
    _roundTimer?.cancel();
    
    // Show final scores
    _showFinalScores();
  } catch (e) {
    print('[GAME][ERROR] Error ending game: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error ending game: $e')),
    );
  }
}

void _showFinalScores() {
  if (playerScores.isEmpty) return;
  
  // Sort players by score
  var sortedScores = playerScores.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Game Over! 🎉'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Final Scores:', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 10),
          ...sortedScores.asMap().entries.map((entry) {
            int rank = entry.key + 1;
            var scoreEntry = entry.value;
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: rank == 1 ? Color(0xFFFFD700) : Colors.grey,
                child: Text('$rank'),
              ),
              title: Text(scoreEntry.key),
              trailing: Text('${scoreEntry.value} pts'),
            );
          }).toList(),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('OK'),
        ),
      ],
    ),
  );
}

void _voteOnSinging(bool isCorrect) async {
  if (hasVoted || activeUserId == currentUser?.uid || _isVoting) return;

  // Immediate UI feedback
  setState(() {
    _isVoting = true;
    _voteResult = isCorrect ? 'Correct! ✅' : 'Incorrect ❌';
  });

  try {
    final cosmos = CosmosRestService();
    final headers = <String, String>{
      'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'
    };
    
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId, extraHeaders: headers);

    if (roomDoc == null) {
      throw Exception('Room not found');
    }

    final votedUsers = List<String>.from(roomDoc['votedUsers'] ?? []);
    if (!votedUsers.contains(currentUser?.uid)) {
      votedUsers.add(currentUser!.uid);

      Map<String, dynamic> updatedScores = Map<String, dynamic>.from(roomDoc['playerScores'] ?? {});
      
      if (isCorrect) {
        updatedScores[activeUserId] = (updatedScores[activeUserId] ?? 0) + 1;
      }

      await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
        'votedUsers': votedUsers,
        'playerScores': updatedScores,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      }, extraHeaders: headers);

      // Update local state immediately
      setState(() {
        hasVoted = true;
        playerScores = Map<String, int>.from(updatedScores);
        _isVoting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_voteResult),
          backgroundColor: isCorrect ? Colors.green : Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
    }
  } catch (e) {
    setState(() {
      _isVoting = false;
      _voteResult = '';
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error voting: $e')),
    );
  }
}


  void _toggleMicrophone() async {
    try {
      await widget.call.setMicrophoneEnabled(enabled: !isMicMuted);
      setState(() {
        isMicMuted = !isMicMuted;
      });
    } catch (e) {
      debugPrint('Error toggling microphone: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error toggling microphone: $e')),
      );
    }
  }

  void _leaveRoom() async {
    try {
      await widget.call.leave();
      final cosmos = CosmosRestService();
      final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);
      if (roomDoc != null) {
        final joinedParticipants = List<Map<String, dynamic>>.from(
            roomDoc['joinedParticipants'] ?? []);
        final updatedParticipants = joinedParticipants
            .where((p) => p['uid'] != currentUser?.uid)
            .toList();
        await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
          'joinedParticipants': updatedParticipants,
          'participantCount': updatedParticipants.length,
        });
      }
    } catch (e) {
      debugPrint('Error leaving room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error leaving room: $e')),
      );
    }
  }

Future<void> _refreshRoomData() async {
  try {
    final cosmos = CosmosRestService();
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);

    if (roomDoc != null && mounted) {
      final newPlayerScores = Map<String, dynamic>.from(roomDoc['playerScores'] ?? {});
      final newActiveUserId = roomDoc['currentActiveUser'] ?? "";
      final newCurrentLetter = roomDoc['currentLetter'] ?? "";
      final newVotedUsers = List<String>.from(roomDoc['votedUsers'] ?? []);
      final newHasVoted = newVotedUsers.contains(currentUser?.uid);
      final newIsGameStarted = roomDoc['gameStarted'] ?? false;
      
      // Check if there's a change in active user (new turn)
      final isNewTurn = activeUserId != newActiveUserId && newActiveUserId.isNotEmpty;
      
      if (isNewTurn) {
        print('[GAME][DEBUG] New turn detected: $activeUserId -> $newActiveUserId');
      }
      
      setState(() {
        isGameStarted = newIsGameStarted;
        currentRandomLetter = newCurrentLetter;
        activeUserId = newActiveUserId;
        playerScores = Map<String, int>.from(newPlayerScores);
        gameEndTime = roomDoc['gameEndTime'] != null
            ? DateTime.parse(roomDoc['gameEndTime'])
            : null;
        hasVoted = newHasVoted;
        
        // Reset voting state if it's a new turn
        if (isNewTurn) {
          _isVoting = false;
          _voteResult = '';
          remainingRoundSeconds = 40; // Reset round timer
        }
        
        // Update waiting participants count
        final waitingParticipants = List<Map<String, dynamic>>.from(
            roomDoc['waitingParticipants'] ?? []);
        _waitingParticipantsCount = waitingParticipants.length;
      });
      
      print('[GAME][DEBUG] Room data refreshed - Active: $activeUserId, Letter: $currentRandomLetter');
    }
  } catch (e) {
    print('[VOICE_CHAT][ERROR] Error refreshing room data: $e');
  }
}

Widget _buildTurnProgress() {
  final callParticipants = widget.call.state.value.callParticipants;
  if (callParticipants.isEmpty) return SizedBox.shrink();
  
  final currentIndex = callParticipants.indexWhere((p) => p.userId == activeUserId);
  
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: callParticipants.asMap().entries.map((entry) {
        final index = entry.key;
        final participant = entry.value;
        final isActive = index == currentIndex;
        
        return Container(
          margin: EdgeInsets.symmetric(horizontal: 4),
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? Colors.amber : Colors.white.withOpacity(0.3),
          ),
        );
      }).toList(),
    ),
  );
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

  Widget _buildGameInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            'Time Left: ${(remainingGameSeconds ~/ 60)}:${(remainingGameSeconds % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Round Time: $remainingRoundSeconds seconds',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

Widget _buildVotingUI() {
  if (hasVoted) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Text(
            _voteResult.isNotEmpty ? _voteResult : "Vote recorded!",
            style: TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  return Container(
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
              onPressed: _isVoting ? null : () => _voteOnSinging(true),
              icon: _isVoting 
                ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(Icons.check_circle_outline, color: Colors.green),
              label: Text("Yes", style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.withOpacity(0.2),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.green.withOpacity(0.3)),
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: _isVoting ? null : () => _voteOnSinging(false),
              icon: _isVoting 
                ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(Icons.cancel_outlined, color: Colors.red),
              label: Text("No", style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.withOpacity(0.2),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.red.withOpacity(0.3)),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

  Widget _buildScoreboard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Scoreboard",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...playerScores.entries.map((entry) {
            final participant = widget.joinedParticipants.firstWhere(
              (p) => p['uid'] == entry.key,
              orElse: () => {'name': 'Unknown', 'uid': entry.key},
            );
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    participant['name'],
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '${entry.value} pts',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildCurrentPlayerTurn() {
    final callParticipants = widget.call.state.value.callParticipants;
    final activeUser = callParticipants.firstWhere(
      (p) => p.userId == activeUserId,
      orElse: () => stream_video.CallParticipantState(
        userId: activeUserId,
        sessionId: 'default-session-id',
        trackIdPrefix: 'default-track-',
        name: activeUserName,
        audioLevel: 0.0,
        roles: ['user'],
        custom: {},
      ),
    );
    final isCurrentUser = activeUserId == currentUser?.uid;

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isCurrentUser ? Colors.green.withOpacity(0.2) : Colors.blue.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentUser ? Colors.green : Colors.blue,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(
            isCurrentUser ? 'YOUR TURN!' : 'CURRENT SINGER',
            style: TextStyle(
              color: isCurrentUser ? Colors.green : Colors.blue,
              fontWeight: FontWeight.bold,
              fontSize: 16,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            activeUser.name.isNotEmpty ? activeUser.name.split('@').first : 'Unknown',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Sing a song starting with',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            currentRandomLetter.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          if (isCurrentUser) ...[
            const SizedBox(height: 12),
            const Text(
              'Sing now! Others are waiting...',
              style: TextStyle(
                color: Colors.white70,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGameUI() {
    if (!isGameStarted) {
      return Center(
        child: ElevatedButton(
          onPressed: _startGame,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE817BB),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: const Text(
            'Start Game',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          _buildGameInfo(),
          const SizedBox(height: 20),
          _buildCurrentPlayerTurn(),
          _buildTurnProgress(),
          const SizedBox(height: 20),
          if (activeUserId != currentUser?.uid) _buildVotingUI(),
          const SizedBox(height: 20),
          _buildScoreboard(),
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
          if (isGameStarted && activeUserId == currentUser?.uid)
            Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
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
    );
  }

  @override
  void dispose() {
    _callStateSubscription.cancel();
    _roomStatePollingTimer?.cancel();
    _gameTimer?.cancel();
    _roundTimer?.cancel();
    _leaveRoom();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final callParticipants = widget.call.state.value.callParticipants;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text(
          widget.roomName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.people_outline),
                onPressed: _showWaitingParticipants,
                tooltip: 'View waiting participants',
              ),
              if (_waitingParticipantsCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      _waitingParticipantsCount > 9 ? '9+' : '$_waitingParticipantsCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareLink,
            tooltip: 'Share Room Link',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _buildGameUI(),
          ),
          Expanded(
            child: callParticipants.isEmpty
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
                    itemCount: callParticipants.length,
                    itemBuilder: (context, index) {
                      final participant = callParticipants[index];
                      final isLocalUser = participant.userId == currentUser?.uid;
                      final isSpeaking = participant.audioLevel > 0.1;
                      final isAudioEnabled = participant.audioLevel > 0.0;
                      final isActiveSinger = participant.userId == activeUserId;

                      int playerScore = 0;
                      if (isGameStarted && playerScores.containsKey(participant.userId)) {
                        playerScore = playerScores[participant.userId]!;
                      }

                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isActiveSinger
                                ? [const Color(0xFF3C2A5B), const Color(0xFF4C3A6B)]
                                : [const Color(0xFF2A1B3D), const Color(0xFF1F1630)],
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
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          leading: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (isActiveSinger ? Colors.amber : Colors.deepPurple)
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
                                          color: Colors.black.withOpacity(0.2),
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
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.deepPurple.withOpacity(0.5),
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
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isSpeaking
                                          ? Colors.greenAccent.withOpacity(0.2)
                                          : Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isSpeaking ? Icons.graphic_eq : Icons.volume_mute,
                                          color: isSpeaking ? Colors.greenAccent : Colors.white70,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          isSpeaking ? "Speaking" : "Silent",
                                          style: TextStyle(
                                            color: isSpeaking ? Colors.greenAccent : Colors.white70,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isGameStarted)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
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
                                ],
                              ),
                              if (isActiveSinger)
                                Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                              color: isAudioEnabled ? Colors.white : Colors.red.shade300,
                              size: 20,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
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
          ),
        ],
      ),
    );
  }
}