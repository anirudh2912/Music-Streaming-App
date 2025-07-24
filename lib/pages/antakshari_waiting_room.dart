import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart';
import 'package:websonix/pages/voicechat.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class WaitingScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final String accessType;
  final int avatarIndex;

  const WaitingScreen({
    Key? key,
    required this.roomId,
    required this.roomName,
    required this.accessType,
    required this.avatarIndex
  }) : super(key: key);

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;
  bool _isNavigated = false;
  final CosmosRestService _cosmosService = CosmosRestService();
  
  // Polling related variables
  Timer? _pollingTimer;
  Map<String, dynamic>? _currentRoomData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  // Start polling every 2 seconds to check for approval
  void _startPolling() {
    print('[WAITING][DEBUG] Starting polling for room ${widget.roomId}');
    
    // Fetch immediately
    _fetchAndCheckApproval();
    
    // Then poll every 2 seconds
    _pollingTimer = Timer.periodic(Duration(seconds: 2), (timer) {
      if (!_isNavigated) {
        print('[WAITING][DEBUG] Polling for approval status...');
        _fetchAndCheckApproval();
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _fetchAndCheckApproval() async {
    try {
      final roomData = await _fetchRoomData();
      
      if (roomData != null) {
        setState(() {
          _currentRoomData = roomData;
          _isLoading = false;
        });
        
        _checkApprovalStatus(roomData);
      }
    } catch (e) {
      print('[WAITING][ERROR] Error fetching room data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _checkApprovalStatus(Map<String, dynamic> roomData) {
    if (_isNavigated || currentUser == null) return;
    
    final List<dynamic> joinedParticipants = roomData['joinedParticipants'] as List<dynamic>? ?? [];
    
    // Check if the current user is approved
    bool isApproved = joinedParticipants.any((participant) {
      return (participant is Map<String, dynamic> && participant['uid'] == currentUser!.uid) ||
             (participant is String && participant == currentUser!.uid);
    });

    print('[WAITING][DEBUG] User approval status: $isApproved');
    
    if (isApproved && !_isNavigated) {
      print('[WAITING][DEBUG] User approved! Navigating to voice chat...');
      _isNavigated = true;
      _pollingTimer?.cancel();
      
      _joinVoiceChat(joinedParticipants);
    }
  }

  Future<void> _joinVoiceChat(List<dynamic> joinedParticipants) async {
    try {
      // Create Stream client and call instance
      final client = StreamVideo.instance;
      final call = client.makeCall(
        callType: StreamCallType.audioRoom(),
        id: widget.roomId,
      );

      // Set up call options
      call.connectOptions = CallConnectOptions(
        camera: TrackOption.disabled(),
        microphone: TrackOption.enabled(),
        screenShare: TrackOption.disabled(),
      );

      print('[WAITING][DEBUG] Joining Stream call...');
      
      // Join the call and navigate to VoiceChatView
      final result = await call.join();
      
      if (result.isSuccess) {
        print('[WAITING][DEBUG] Successfully joined Stream call');
        
        // Convert joined participants to proper format
        List<Map<String, dynamic>> participants = [];
        try {
          participants = joinedParticipants
              .where((p) => p is Map<String, dynamic>)
              .cast<Map<String, dynamic>>()
              .toList();
        } catch (e) {
          print('[WAITING][ERROR] Error parsing participants: $e');
        }
        
        // Navigate to voice chat
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => VoiceChatView(
                call: call,
                roomId: widget.roomId,
                roomName: widget.roomName,
                isCreator: false,
                accessType: widget.accessType,
                joinedParticipants: participants,
              ),
            ),
          );
        }
      } else {
        print('[WAITING][ERROR] Failed to join Stream call: ${result.toString()}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to join call: ${result.toString()}')),
          );
        }
        // Reset navigation flag on failure
        _isNavigated = false;
      }
    } catch (e) {
      print('[WAITING][ERROR] Error joining voice chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error joining voice chat: $e')),
        );
      }
      // Reset navigation flag on error
      _isNavigated = false;
    }
  }

  Future<Map<String, dynamic>?> _fetchRoomData() async {
    try {
      print('[WAITING][DEBUG] Fetching room data for: ${widget.roomId}');
      
      // Use findOne instead of find with query
      final doc = await _cosmosService.findOne('voice_chat_rooms', widget.roomId);
      
      if (doc != null) {
        print('[WAITING][DEBUG] Room data fetched successfully');
        return doc;
      } else {
        print('[WAITING][ERROR] Room not found: ${widget.roomId}');
        return null;
      }
    } catch (e) {
      print('[WAITING][ERROR] Error fetching room data: $e');
      return null;
    }
  }

  /// Called when the user taps the cancel button.
  void _cancelJoinRequest() async {
    if (currentUser == null) return;
    
    try {
      print('[WAITING][DEBUG] Cancelling join request');
      
      // Add partition key header for the update
      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'
      };
      
      await _cosmosService.updateOne(
        'voice_chat_rooms',
        widget.roomId,
        {
          r'$pull': {
            'waitingParticipants': {
              'uid': currentUser!.uid,
              'name': currentUser!.displayName ?? 'Anonymous',
              'avatarIndex': widget.avatarIndex
            }
          }
        },
        extraHeaders: headers,
      );
      
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      print('[WAITING][ERROR] Error cancelling request: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cancelling request: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Waiting for Host Approval"),
        backgroundColor: const Color(0xFF1E1E1E),
        actions: [
          IconButton(
            icon: const Icon(Icons.cancel),
            tooltip: 'Cancel Request',
            onPressed: _cancelJoinRequest,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
              ),
            )
          : _buildWaitingContent(),
    );
  }

  Widget _buildWaitingContent() {
    if (_currentRoomData == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 64),
            SizedBox(height: 16),
            Text(
              "Room not found",
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("Go Back"),
            ),
          ],
        ),
      );
    }

    final List<dynamic> waitingParticipants = _currentRoomData!['waitingParticipants'] as List<dynamic>? ?? [];
    final List<dynamic> joinedParticipants = _currentRoomData!['joinedParticipants'] as List<dynamic>? ?? [];

    // Check if current user is in waiting list
    bool isInWaitingList = waitingParticipants.any((participant) {
      return (participant is Map<String, dynamic> && participant['uid'] == currentUser!.uid) ||
             (participant is String && participant == currentUser!.uid);
    });

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.hourglass_empty, color: Colors.white54, size: 80),
          const SizedBox(height: 20),
          Text(
            isInWaitingList 
                ? "Waiting for host approval..." 
                : "Checking your status...",
            style: TextStyle(color: Colors.white, fontSize: 20),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            "Checking status every 2 seconds",
            style: TextStyle(color: Colors.white54, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          
          // Show waiting participants info
          if (waitingParticipants.isNotEmpty) ...[
            const Text(
              "Your join request has been sent. Please wait until the host approves it.",
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              "Waiting Participants (${waitingParticipants.length}):",
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 10),
            Container(
              constraints: BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: waitingParticipants.length,
                itemBuilder: (context, index) {
                  final participant = waitingParticipants[index];
                  String name = 'Unknown';
                  
                  if (participant is Map<String, dynamic>) {
                    name = participant['name'] ?? 'Unknown';
                  }
                  
                  bool isCurrentUser = false;
                  if (participant is Map<String, dynamic>) {
                    isCurrentUser = participant['uid'] == currentUser!.uid;
                  }
                  
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCurrentUser ? Colors.deepPurple : Colors.grey,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(
                      name + (isCurrentUser ? ' (You)' : ''),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          
          // Show joined participants info
          if (joinedParticipants.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              "Already Joined (${joinedParticipants.length}):",
              style: TextStyle(color: Colors.green, fontSize: 16),
            ),
            const SizedBox(height: 10),
            Container(
              constraints: BoxConstraints(maxHeight: 150),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: joinedParticipants.length,
                itemBuilder: (context, index) {
                  final participant = joinedParticipants[index];
                  String name = 'Unknown';
                  
                  if (participant is Map<String, dynamic>) {
                    name = participant['name'] ?? 'Unknown';
                  }
                  
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Icon(Icons.check, color: Colors.white),
                    ),
                    title: Text(
                      name,
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
