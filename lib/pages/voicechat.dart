// This file has been migrated from Firestore to CosmosDbService (MongoDB via mongo_dart)
import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'dart:async';
import 'dart:math';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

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
    
    // ... existing code for Stream client and navigation ...
    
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
        children: [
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
        SnackBar(content: Text('Room not found')));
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
                          children: [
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
                            margin: EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.deepPurple,
                                child: Text(
                                  participant['name']?.substring(0, 1).toUpperCase() ?? 'U',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Text(
                                participant['name'] ?? 'Unknown User',
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                              subtitle: Text('Waiting for approval'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.check_circle, color: Colors.green),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      _approveParticipant(participant);
                                    },
                                    tooltip: 'Approve',
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.cancel, color: Colors.red),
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
                  icon: Icon(Icons.refresh, color: Colors.blue),
                  label: Text('Refresh', style: TextStyle(color: Colors.blue)),
                ),
                TextButton(
                  onPressed: () {
                    print('[VOICE_CHAT][DEBUG] Close button clicked!');
                    Navigator.of(context).pop();
                  },
                  child: Text('Close', style: TextStyle(color: Colors.grey)),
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
      ));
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
    
    // TODO: Add participant to Stream call here
    // Example:
    // await widget.call.addMembers([StreamUserId(participant['uid'])]);
    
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

// Optional: Method to refresh room data and update UI
Future<void> _refreshRoomData() async {
  try {
    final cosmos = CosmosRestService();
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);
    
    if (roomDoc != null) {
      // Update your local state variables here
      // For example, if you have state variables for participants:
      setState(() {
        // Update your local participant lists
        // waitingParticipants = List.from(roomDoc['waitingParticipants'] ?? []);
        // joinedParticipants = List.from(roomDoc['joinedParticipants'] ?? []);
      });
    }
  } catch (e) {
    print('[VOICE_CHAT][ERROR] Error refreshing room data: $e');
  }
}


  // TODO: For real-time updates, use MongoDB Change Streams or polling.
  // This is a placeholder for future implementation.

  // ... rest of the code remains unchanged ...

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
    print("Access Type:  [1m${widget.accessType}"); // Debugging line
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
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.people), // People icon
                  tooltip: 'Show Participants',
                  onPressed: _showWaitingParticipants, // Show waiting participants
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
                      constraints: BoxConstraints(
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
          // Share button for all users
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Room Link',
            onPressed: _shareLink, // Share the room link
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
                  strokeWidth: 3,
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
                                                    final cosmos =
                                                        CosmosRestService();
                                                    final baseUrl = dotenv.env[
                                                        'COSMOSDB_BASE_URL'];
                                                    final db = dotenv.env[
                                                        'COSMOSDB_DATABASE'];
                                                    final collection = dotenv
                                                                .env[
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
}

class VoiceChatView extends StatefulWidget {
  final stream_video.Call call;
  final String roomId;
  final String roomName;
  final bool isCreator;
  final String accessType;
  final List<Map<String, dynamic>> joinedParticipants;

  const VoiceChatView(
      {Key? key,
      required this.call,
      required this.roomId,
      required this.roomName,
      required this.isCreator,
      required this.accessType,
      required this.joinedParticipants})
      : super(key: key);

  @override
  State<VoiceChatView> createState() => _VoiceChatViewState();
}

class _VoiceChatViewState extends State<VoiceChatView> {
  bool isMicMuted = false;
  bool isSpeakerOn = true;
  final currentUser = FirebaseAuth.instance.currentUser;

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
    _roomStatePollingTimer = Timer.periodic(Duration(seconds: 2), (_) async {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection =
          dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ?? 'voice_chat_rooms';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
      final result = await cosmos.queryCosmos(url: url, method: 'GET');
      final doc = result['Document'] ?? result['document'];
      if (doc != null) _onRoomStateChanged(doc);
    });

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

  void _onRoomStateChanged(Map<String, dynamic> data) {
    if (!mounted) return;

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
        final endTime = DateTime.parse(data['gameEndTime'] as String);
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
        // currentRoundStartTime =
        //     DateTime.parse(data['currentRoundStartTime'] as String);
      }
    });

    // Start the round countdown timer if game is started and round start time is available.
    if (isGameStarted && /*currentRoundStartTime != null*/ true) {
      // _startRoundCountdownTimer(); // This line was commented out in the original file
    }

    final participants = widget.call.state.value.callParticipants;
    for (final participant in participants) {
      debugPrint(
          'Participant: ${participant.userId}, Audio Level: ${participant.audioLevel}');
    }
  }

  void _startRoundCountdownTimer() {
    // Cancel any existing timer to avoid duplicates.
    // roundCountdownTimer?.cancel(); // This line was commented out in the original file

    // roundCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) { // This line was commented out in the original file
    //   if (currentRoundStartTime == null) return;
    //   final now = DateTime.now();
    //   final remaining =
    //       max(0, 40 - now.difference(currentRoundStartTime!).inSeconds);

    //   setState(() {
    //     remainingRoundSeconds = remaining;
    //   });

    //   // When the round reaches 0, cancel this timer.
    //   if (remaining <= 0) {
    //     timer.cancel();
    //     // Optionally, trigger the letter rotation immediately if not already triggered.
    //     // For example:
    //     //_startLetterRotationTimer();
    //   }
    // });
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
    // roundCountdownTimer?.cancel(); // This line was commented out in the original file
    letterRotationTimer?.cancel();
    gameTimer?.cancel();
    _callStateSubscription.cancel();
    _roomStatePollingTimer?.cancel();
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
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection =
          dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ?? 'voice_chat_rooms';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
      await cosmos.queryCosmos(
        url: url,
        method: 'PUT',
        body: {
          'id': widget.roomId,
          'gameStarted': true,
          'gameEndTime': endTime.toIso8601String(),
          'currentActiveUser': activeParticipant.userId,
          'currentLetter': currentRandomLetter,
          'currentRoundStartTime': now.toIso8601String(),
          'votedUsers': [],
        },
      );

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
        final cosmos = CosmosRestService();
        final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
        final db = dotenv.env['COSMOSDB_DATABASE'];
        final collection =
            dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ?? 'voice_chat_rooms';
        final url =
            'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
        await cosmos.queryCosmos(
          url: url,
          method: 'PUT',
          body: {
            'id': widget.roomId,
            'currentActiveUser': activeParticipant.userId,
            'currentLetter': newLetter,
            'currentRoundStartTime': DateTime.now().toIso8601String(),
            'votedUsers': [],
          },
        );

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
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection =
          dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ?? 'voice_chat_rooms';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
      await cosmos.queryCosmos(
        url: url,
        method: 'PUT',
        body: {
          'id': widget.roomId,
          'gameStarted': false,
          'gameEndTime': null,
          'currentActiveUser': '',
          'currentLetter': '',
        },
      );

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
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection =
          dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ?? 'voice_chat_rooms';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
      final votedUsersResult =
          await cosmos.queryCosmos(url: url, method: 'GET');
      final votedUsers = votedUsersResult['Document']?['votedUsers'] ?? [];
      await cosmos.queryCosmos(
        url: url,
        method: 'PUT',
        body: {
          'id': widget.roomId,
          'votedUsers': [...votedUsers, currentUser!.uid],
        },
      );

      // If approved, increase the active user's score
      if (approve) {
        final cosmos = CosmosRestService();
        final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
        final db = dotenv.env['COSMOSDB_DATABASE'];
        final collection =
            dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ?? 'voice_chat_rooms';
        final url =
            'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
        final playerScoresResult =
            await cosmos.queryCosmos(url: url, method: 'GET');
        final playerScores =
            playerScoresResult['Document']?['playerScores'] ?? {};
        await cosmos.queryCosmos(
          url: url,
          method: 'PUT',
          body: {
            'id': widget.roomId,
            'playerScores.${activeUserId}':
                (playerScores[activeUserId] ?? 0) + 5,
          },
        );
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
        final cosmos = CosmosRestService();
        final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
        final db = dotenv.env['COSMOSDB_DATABASE'];
        final collection =
            dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ?? 'voice_chat_rooms';
        final url =
            'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
        final result = await cosmos.queryCosmos(url: url, method: 'GET');
        final data = result['Document'] ?? result['document'];

        if (data != null) {
          final Map<String, dynamic> updates = {
            r'$inc': {'participantCount': -1},
            r'$pull': {'participants': currentUser!.uid},
          };

          // If the leaving user was the active singer, need to choose a new one
          if (data['currentActiveUser'] == currentUser!.uid && isGameStarted) {
            final participants = List<String>.from(data['participants'] ?? []);
            participants.remove(currentUser!.uid);

            if (participants.isNotEmpty) {
              final random = Random();
              final newActiveUser =
                  participants[random.nextInt(participants.length)];
              final newLetter = alphabet[random.nextInt(alphabet.length)];

              updates['currentActiveUser'] = newActiveUser;
              updates['currentLetter'] = newLetter;
              updates['currentRoundStartTime'] =
                  DateTime.now().toIso8601String();
              updates['votedUsers'] = [];
            }
          }

          // If creator is leaving and game is in progress, end the game
          if (data['creatorId'] == currentUser!.uid && isGameStarted) {
            updates['gameStarted'] = false;
            updates['gameEndTime'] = null;
          }

          // Remove player's score
          updates[r'$unset'] = {'playerScores.${currentUser!.uid}': ''};

          await cosmos.queryCosmos(
            url: url,
            method: 'PUT',
            body: updates,
          );

          // Check if room should be marked inactive
          final updatedDoc =
              await CosmosRestService().queryCosmos(url: url, method: 'GET');

          if (updatedDoc != null) {
            final updatedData = updatedDoc;
            if (updatedData != null &&
                (updatedData['participantCount'] <= 0 ||
                    (updatedData['participants'] as List).isEmpty)) {
              await CosmosRestService()
                  .queryCosmos(url: url, method: 'PUT', body: {
                'id': widget.roomId,
                'isActive': false,
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error leaving voice chat: $e');
    }
  }

Future<void> _approveParticipant(Map<String, dynamic> participant) async {
  print('[VOICE_CHAT][DEBUG] Starting approval for participant: ${participant['name']}');
  
  try {
    final cosmos = CosmosRestService();
    
    // Get the complete current room document
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);
    
    if (roomDoc == null) {
      throw Exception('Room not found');
    }
    
    print('[VOICE_CHAT][DEBUG] Current room data retrieved');
    
    // Get current lists
    final currentWaiting = List<Map<String, dynamic>>.from(
        roomDoc['waitingParticipants'] ?? []);
    final currentJoined = List<Map<String, dynamic>>.from(
        roomDoc['joinedParticipants'] ?? []);
    final currentPlayerScores = Map<String, dynamic>.from(
        roomDoc['playerScores'] ?? {});
    
    print('[VOICE_CHAT][DEBUG] Current waiting: ${currentWaiting.length}, joined: ${currentJoined.length}');
    
    // Remove from waiting list
    final updatedWaiting = currentWaiting
        .where((p) => p['uid'] != participant['uid'])
        .toList();
    
    // Add to joined list
    final updatedJoined = [...currentJoined, participant];
    
    // Add player score
    currentPlayerScores[participant['uid']] = 0;
    
    print('[VOICE_CHAT][DEBUG] After update - waiting: ${updatedWaiting.length}, joined: ${updatedJoined.length}');
    
    // Update the room with all changes
    await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
      'waitingParticipants': updatedWaiting,
      'joinedParticipants': updatedJoined,
      'participantCount': updatedJoined.length,
      'playerScores': currentPlayerScores,
    });
    
    print('[VOICE_CHAT][DEBUG] ✅ Participant approved successfully');
    
    // TODO: Add participant to Stream call here if needed
    // Example:
    // try {
    //   await widget.call.addMembers([StreamUserId(participant['uid'])]);
    //   print('[VOICE_CHAT][DEBUG] Participant added to Stream call');
    // } catch (streamError) {
    //   print('[VOICE_CHAT][ERROR] Error adding to Stream call: $streamError');
    // }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${participant['name']} has been approved and joined the room!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 3),
      ),
    );
    
    // Refresh the UI
    if (mounted) {
      setState(() {});
    }
    
  } catch (e) {
    print('[VOICE_CHAT][ERROR] Error approving participant: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error approving participant: ${e.toString()}'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }
}

Future<void> _rejectParticipant(Map<String, dynamic> participant) async {
  print('[VOICE_CHAT][DEBUG] Starting rejection for participant: ${participant['name']}');
  
  try {
    final cosmos = CosmosRestService();
    
    // Get the complete current room document
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);
    
    if (roomDoc == null) {
      throw Exception('Room not found');
    }
    
    print('[VOICE_CHAT][DEBUG] Current room data retrieved for rejection');
    
    // Get current waiting list
    final currentWaiting = List<Map<String, dynamic>>.from(
        roomDoc['waitingParticipants'] ?? []);
    
    print('[VOICE_CHAT][DEBUG] Current waiting participants: ${currentWaiting.length}');
    
    // Remove from waiting list
    final updatedWaiting = currentWaiting
        .where((p) => p['uid'] != participant['uid'])
        .toList();
    
    print('[VOICE_CHAT][DEBUG] After rejection - remaining waiting: ${updatedWaiting.length}');
    
    // Update only the waiting participants list
    await cosmos.updateOne('voice_chat_rooms', widget.roomId, {
      'waitingParticipants': updatedWaiting,
    });
    
    print('[VOICE_CHAT][DEBUG] ✅ Participant rejected successfully');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${participant['name']} has been rejected'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
      ),
    );
    
    // Refresh the UI
    if (mounted) {
      setState(() {});
    }
    
  } catch (e) {
    print('[VOICE_CHAT][ERROR] Error rejecting participant: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error rejecting participant: ${e.toString()}'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }
}


void _showWaitingParticipants() async {
  print('[VOICE_CHAT][DEBUG] _showWaitingParticipants method called in _VoiceChatViewState!');
  print('[VOICE_CHAT][DEBUG] Room ID: ${widget.roomId}');
  
  // Show loading dialog first
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(width: 16),
          Text('Loading participants...'),
        ],
      ),
    ),
  );

  try {
    final cosmos = CosmosRestService();
    
    print('[VOICE_CHAT][DEBUG] Fetching room data using findOne method');
    
    // Use the updated CosmosRestService findOne method - partition key handled automatically
    final roomDoc = await cosmos.findOne('voice_chat_rooms', widget.roomId);
    
    // Close loading dialog
    Navigator.of(context).pop();
    
    if (roomDoc == null) {
      print('[VOICE_CHAT][ERROR] Room not found: ${widget.roomId}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Room not found'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    final waitingParticipants = List<Map<String, dynamic>>.from(
        roomDoc['waitingParticipants'] ?? []);
    
    print('[VOICE_CHAT][DEBUG] Found ${waitingParticipants.length} waiting participants');
    print('[VOICE_CHAT][DEBUG] Participants data: $waitingParticipants');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Waiting Participants (${waitingParticipants.length})"),
          content: Container(
            width: double.maxFinite,
            height: waitingParticipants.isEmpty ? 150 : 400,
            child: waitingParticipants.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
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
                        margin: EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepPurple,
                            child: Text(
                              participant['name']?.substring(0, 1).toUpperCase() ?? 'U',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(
                            participant['name'] ?? 'Unknown User',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text('Waiting for approval'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.check_circle, color: Colors.green),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  _approveParticipant(participant);
                                },
                                tooltip: 'Approve',
                              ),
                              IconButton(
                                icon: Icon(Icons.cancel, color: Colors.red),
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
              icon: Icon(Icons.refresh, color: Colors.blue),
              label: Text('Refresh', style: TextStyle(color: Colors.blue)),
            ),
            TextButton(
              onPressed: () {
                print('[VOICE_CHAT][DEBUG] Close button clicked!');
                Navigator.of(context).pop();
              },
              child: Text("Close", style: TextStyle(color: Colors.grey)),
            ),
          ],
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
                        FutureBuilder<Map<String, dynamic>?>(
                          future: (() async {
                            final cosmos = CosmosRestService();
                            final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
                            final db = dotenv.env['COSMOSDB_DATABASE'];
                            final collection =
                                dotenv.env['COSMOSDB_VOICE_CHAT_COLLECTION'] ??
                                    'voice_chat_rooms';
                            final url =
                                'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/${widget.roomId}';
                            final result = await cosmos.queryCosmos(
                                url: url, method: 'GET');
                            final doc =
                                result['Document'] ?? result['document'];
                            return doc == null
                                ? null
                                : Map<String, dynamic>.from(doc);
                          })(),
                          builder: (context, snapshot) {
                            // Get the device screen width for responsive design
                            final screenWidth =
                                MediaQuery.of(context).size.width;
                            final isSmallScreen = screenWidth < 600;
                            if (snapshot.hasData && snapshot.data != null) {
                              final data = snapshot.data;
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
                                                (p) =>
                                                    p['uid'] ==
                                                    participant.userId,
                                                orElse: () =>
                                                    {'avatarIndex': 0},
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
