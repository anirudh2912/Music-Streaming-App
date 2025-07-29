import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/antakshari_waiting_room.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class JoinRoomScreen extends StatefulWidget {
  final String accessType;
  final int selectedAvatarIndex;
  const JoinRoomScreen(
      {Key? key, required this.accessType, required this.selectedAvatarIndex})
      : super(key: key);

  @override
  _JoinRoomScreenState createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  String? _joiningRoomId;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _debugCollectionStructure(); // Add collection structure debugging
  }

  /// Debug method to check collection structure
  Future<void> _debugCollectionStructure() async {
    try {
      // Check if the collection exists and what's in it
      final testQuery = await _cosmosService.find('voice_chat_rooms');
      print('[JOIN][DEBUG] Collection structure test:');
      print('  - Collection: voice_chat_rooms');
      print('  - Total documents: ${testQuery.length}');
      
      if (testQuery.isNotEmpty) {
        final firstDoc = testQuery.first;
        print('  - Sample document keys: ${firstDoc.keys.toList()}');
        print('  - Sample document: $firstDoc');
      } else {
        print('  - No documents found in collection');
      }
    } catch (e) {
      print('[JOIN][ERROR] Error checking collection structure: $e');
    }
  }

  /// Helper to display "time ago" for room creation.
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

  /// Generates simple participant avatars.
  List<Widget> _generateParticipantAvatars(List<dynamic> participants,
      {bool isSmallScreen = false}) {
    const int maxDisplayed = 5;
    final List<Widget> avatars = [];
    final double avatarSize = isSmallScreen ? 30 : 36;
    final double fontSize = isSmallScreen ? 14 : 16;
    final double plusFontSize = isSmallScreen ? 10 : 12;

    for (int i = 0; i < participants.length && i < maxDisplayed; i++) {
      String participantName = '';
      if (participants[i] is Map) {
        participantName = participants[i]['name'] ?? 'Anonymous';
      } else {
        participantName = participants[i].toString();
      }

      avatars.add(
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            color: Color(0xFFEC8136),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 2),
          ),
          child: Center(
            child: Text(
              participantName.isNotEmpty 
                  ? participantName.substring(0, 1).toUpperCase()
                  : 'A',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize),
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

  Future<List<Map<String, dynamic>>> _fetchActiveRooms() async {
    try {
      print('[JOIN][DEBUG] Fetching rooms...');
      print('[JOIN][DEBUG] Looking for accessType: "${widget.accessType}"');
      print('[JOIN][DEBUG] Selected avatar index: ${widget.selectedAvatarIndex}');
      
      // Fetch ALL rooms without any filter
      final allRooms = await _cosmosService.find('voice_chat_rooms');
      print('[JOIN][DEBUG] Total rooms in database: ${allRooms.length}');
      
      // Debug: Print ALL rooms to see their structure
      for (int i = 0; i < allRooms.length; i++) {
        final room = allRooms[i];
        print('[JOIN][DEBUG] Room $i:');
        print('  - Name: ${room['name']}');
        print('  - ID: ${room['id']}');
        print('  - Access Type: "${room['accessType']}" (type: ${room['accessType'].runtimeType})');
        print('  - Is Active: ${room['isActive']} (type: ${room['isActive'].runtimeType})');
        print('  - Creator: ${room['creatorName']}');
        print('  - Created At: ${room['createdAt']}');
        print('  - Joined Participants: ${room['joinedParticipants']?.length ?? 0}');
        print('  - Waiting Participants: ${room['waitingParticipants']?.length ?? 0}');
        print('  - Raw data: $room');
        print('  ---');
      }
      
      // FOR DEBUGGING: Uncomment this line to show ALL rooms temporarily
      // return allRooms;
      
      // Filter active rooms with matching access type on client side
      final activeRooms = allRooms.where((room) {
        // Handle different boolean representations
        final isActive = _getBooleanValue(room['isActive']);
        final roomAccessType = room['accessType']?.toString() ?? '';
        final matchesAccessType = roomAccessType.toLowerCase() == widget.accessType.toLowerCase(); // Case insensitive
        
        print('[JOIN][DEBUG] Room "${room['name']}":');
        print('  - isActive: $isActive (raw: ${room['isActive']}, type: ${room['isActive'].runtimeType})');
        print('  - accessType: "$roomAccessType" vs "${widget.accessType}" = $matchesAccessType');
        print('  - Final match: ${isActive && matchesAccessType}');
        
        return isActive && matchesAccessType;
      }).toList();
      
      print('[JOIN][DEBUG] ✅ Found ${activeRooms.length} active rooms matching criteria');
      
      // Also show which rooms were filtered out and why
      final filteredOut = allRooms.where((room) {
        final isActive = _getBooleanValue(room['isActive']);
        final roomAccessType = room['accessType']?.toString() ?? '';
        final matchesAccessType = roomAccessType.toLowerCase() == widget.accessType.toLowerCase();
        return !(isActive && matchesAccessType);
      }).toList();
      
      print('[JOIN][DEBUG] 🚫 Filtered out ${filteredOut.length} rooms:');
      for (final room in filteredOut) {
        final isActive = _getBooleanValue(room['isActive']);
        final roomAccessType = room['accessType']?.toString() ?? '';
        final reason = !isActive 
            ? 'not active' 
            : roomAccessType.toLowerCase() != widget.accessType.toLowerCase() 
                ? 'wrong access type' 
                : 'unknown';
        print('  - ${room['name']}: $reason (isActive=$isActive, accessType="$roomAccessType")');
      }
      
      return activeRooms;
      
    } catch (e) {
      print('[JOIN][ERROR] Error fetching active rooms: $e');
      return [];
    }
  }

  // Enhanced helper method to handle different boolean representations
  bool _getBooleanValue(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) {
      final lowercaseValue = value.toLowerCase().trim();
      return lowercaseValue == 'true' || lowercaseValue == '1' || lowercaseValue == 'yes';
    }
    if (value is int) {
      return value == 1;
    }
    if (value is double) {
      return value == 1.0;
    }
    return false;
  }

  Future<void> _joinRoom(String roomId, Map<String, dynamic> room) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must be logged in to join'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      setState(() {
        _joiningRoomId = roomId;
      });

      print('[JOIN][DEBUG] Attempting to join room: $roomId');
      print('[JOIN][DEBUG] User: ${user.uid} (${user.displayName ?? 'Anonymous'})');

      // Fetch the current room data (partition key will be handled automatically)
      final roomDoc = await _cosmosService.findOne('voice_chat_rooms', roomId);
      
      if (roomDoc == null) {
        throw Exception('Room not found');
      }

      print('[JOIN][DEBUG] Current room data keys: ${roomDoc.keys.toList()}');

      // Get current waiting participants list - handle different data structures
      List<dynamic> waitingParticipants = [];
      List<dynamic> joinedParticipants = [];
      
      try {
        waitingParticipants = List.from(roomDoc['waitingParticipants'] ?? []);
        joinedParticipants = List.from(roomDoc['joinedParticipants'] ?? []);
        print('[JOIN][DEBUG] Current waiting participants: ${waitingParticipants.length}');
        print('[JOIN][DEBUG] Current joined participants: ${joinedParticipants.length}');
      } catch (e) {
        print('[JOIN][DEBUG] Error parsing participants, using empty lists: $e');
        waitingParticipants = [];
        joinedParticipants = [];
      }
      
      // Get user name from various sources
      String userName = 'Anonymous';
      if (user.displayName != null && user.displayName!.isNotEmpty) {
        userName = user.displayName!;
      } else {
        // Try to get name from user document
        try {
          final userDoc = await _cosmosService.findOne('users', user.uid);
          if (userDoc != null && userDoc['name'] != null) {
            userName = userDoc['name'];
          }
        } catch (e) {
          print('[JOIN][DEBUG] Could not fetch user name from database: $e');
        }
      }
      
      final newParticipant = {
        'uid': user.uid,
        'name': userName,
        'avatarIndex': widget.selectedAvatarIndex,
        'joinedAt': DateTime.now().toIso8601String(),
      };

      print('[JOIN][DEBUG] New participant data: $newParticipant');

      // Check if user is already in waiting or joined participants
      bool alreadyWaiting = false;
      bool alreadyJoined = false;
      
      try {
        alreadyWaiting = waitingParticipants.any((p) => 
          p is Map && p['uid'] == user.uid);
        alreadyJoined = joinedParticipants.any((p) => 
          p is Map && p['uid'] == user.uid);
      } catch (e) {
        print('[JOIN][DEBUG] Error checking existing participants: $e');
      }

      print('[JOIN][DEBUG] Already waiting: $alreadyWaiting, Already joined: $alreadyJoined');

      if (alreadyWaiting || alreadyJoined) {
        print('[JOIN][DEBUG] User already in room, navigating to waiting screen');
      } else {
        // Add to waiting participants
        waitingParticipants.add(newParticipant);
        
        print('[JOIN][DEBUG] Adding user to waiting participants');
        print('[JOIN][DEBUG] New waiting participants list: $waitingParticipants');
        
        // Update the room in database - simplified update (partition key handled automatically)
        await _cosmosService.updateOne('voice_chat_rooms', roomId, {
          'waitingParticipants': waitingParticipants,
          'lastUpdated': DateTime.now().toIso8601String(),
        });
        
        print('[JOIN][DEBUG] ✅ Successfully added to waiting participants');
      }

      // Navigate to waiting screen
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WaitingScreen(
              roomId: roomId,
              roomName: room['name'] ?? 'Antakshari',
              accessType: widget.accessType,
              avatarIndex: widget.selectedAvatarIndex,
            ),
          ),
        );
      }

    } catch (e) {
      print('[JOIN][ERROR] Error joining room: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error joining room: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _joiningRoomId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmallScreen = screenWidth < 360;

    print('[JOIN][DEBUG] Building screen with accessType: "${widget.accessType}"');
    print('[JOIN][DEBUG] Selected avatar index: ${widget.selectedAvatarIndex}');

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text(
          "Active ${widget.accessType} Rooms",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              print('[JOIN][DEBUG] Manual refresh triggered');
              setState(() {});
            },
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: () {
              print('[JOIN][DEBUG] Debug info triggered');
              _debugCollectionStructure();
            },
            tooltip: 'Debug Info',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Add debug info panel
              Container(
                margin: const EdgeInsets.all(8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Looking for: ${widget.accessType} rooms',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchActiveRooms(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEC8136)),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Loading rooms...',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 48),
                            const SizedBox(height: 16),
                            const Text(
                              "Error loading rooms",
                              style: TextStyle(color: Colors.white, fontSize: 18),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              snapshot.error.toString(),
                              style: const TextStyle(color: Colors.white70),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                print('[JOIN][DEBUG] Retry button pressed');
                                setState(() {});
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEC8136),
                              ),
                              child: const Text("Retry"),
                            ),
                          ],
                        ),
                      );
                    }

                    final rooms = snapshot.data ?? [];
                    print('[JOIN][DEBUG] Displaying ${rooms.length} rooms in UI');
                    
                    if (rooms.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.meeting_room_outlined, 
                                 color: Colors.white70, size: 64),
                            const SizedBox(height: 16),
                            Text(
                              "No active ${widget.accessType} rooms",
                              style: const TextStyle(color: Colors.white70, fontSize: 18),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              "Create a room to get started!",
                              style: TextStyle(color: Colors.white54),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                print('[JOIN][DEBUG] Create room button pressed');
                                // Add navigation to create room screen here
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEC8136),
                              ),
                              child: const Text("Create Room"),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 10 : 16),
                      itemCount: rooms.length,
                      itemBuilder: (context, index) {
                        final room = rooms[index];
                        final roomId = room['id']?.toString() ?? '';
                        
                        print('[JOIN][DEBUG] Rendering room $index: ${room['name']} (ID: $roomId)');
                        
                        // Safe parsing of participant data
                        List<dynamic> joinedParticipants = [];
                        List<dynamic> waitingParticipants = [];
                        
                        try {
                          joinedParticipants = List.from(room['joinedParticipants'] ?? []);
                          waitingParticipants = List.from(room['waitingParticipants'] ?? []);
                        } catch (e) {
                          print('[JOIN][DEBUG] Error parsing participants for room $roomId: $e');
                        }
                        
                        final totalParticipants = joinedParticipants.length + waitingParticipants.length;
                        
                        // Enhanced date parsing
                        DateTime creationTime = DateTime.now();
                        try {
                          if (room['createdAt'] is DateTime) {
                            creationTime = room['createdAt'];
                          } else if (room['createdAt'] is String) {
                            creationTime = DateTime.parse(room['createdAt']);
                          } else if (room['createdAt'] is Map && room['createdAt']['\$date'] != null) {
                            // Handle MongoDB date format
                            creationTime = DateTime.parse(room['createdAt']['\$date']);
                          }
                        } catch (e) {
                          print('[JOIN][DEBUG] Error parsing createdAt for room $roomId: $e');
                        }
                        
                        final timeAgo = _getTimeAgo(creationTime);

                        return Container(
                          margin: EdgeInsets.only(bottom: isSmallScreen ? 12 : 16),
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
                              padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.equalizer_rounded,
                                           color: Color(0xFFEC8136),
                                           size: isSmallScreen ? 22 : 24),
                                      SizedBox(width: isSmallScreen ? 8 : 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              room['name']?.toString() ?? 'Unnamed Room',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: isSmallScreen ? 16 : 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              'Created by ${room['creatorName']?.toString() ?? 'Anonymous'} • $timeAgo',
                                              style: const TextStyle(
                                                color: Colors.white60,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: isSmallScreen ? 8 : 10,
                                            vertical: 5),
                                        decoration: BoxDecoration(
                                           color: Color(0xFFEC8136).withOpacity(0.2),
                                           borderRadius: BorderRadius.circular(12),
                                         ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                               Icons.person,
                                               color: Color(0xFFEC8136),
                                               size: isSmallScreen ? 14 : 16,
                                             ),
                                            SizedBox(width: isSmallScreen ? 2 : 4),
                                            Text(
                                              totalParticipants.toString(),
                                              style: const TextStyle(
                                                 color: Color(0xFFEC8136),
                                                 fontWeight: FontWeight.bold,
                                               ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  
                                  // Show room details
                                  const SizedBox(height: 8),
                                  Text(
                                    'Access: ${room['accessType']} • Status: ${_getBooleanValue(room['isActive']) ? 'Active' : 'Inactive'}',
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                  
                                  // Show participant avatars if any
                                  if (joinedParticipants.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Text(
                                          'Participants: ',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Expanded(
                                          child: Wrap(
                                            spacing: -8,
                                            children: _generateParticipantAvatars(
                                              joinedParticipants, 
                                              isSmallScreen: isSmallScreen
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: _joiningRoomId == roomId
                                          ? null
                                          : () => _joinRoom(roomId, room),
                                      icon: _joiningRoomId == roomId
                                          ? SizedBox(
                                              width: isSmallScreen ? 14 : 16,
                                              height: isSmallScreen ? 14 : 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: isSmallScreen ? 1.5 : 2,
                                                valueColor:
                                                    const AlwaysStoppedAnimation<Color>(
                                                        Colors.white),
                                              ),
                                            )
                                          : Icon(Icons.headset_mic,
                                              size: isSmallScreen ? 18 : 20),
                                      label: Text(
                                        _joiningRoomId == roomId ? "Joining..." : "Join",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: isSmallScreen ? 13 : 14),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                         backgroundColor: Color(0xFFEC8136),
                                         foregroundColor: Colors.white,
                                        padding: EdgeInsets.symmetric(
                                            vertical: isSmallScreen ? 10 : 12),
                                        shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12)),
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
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
