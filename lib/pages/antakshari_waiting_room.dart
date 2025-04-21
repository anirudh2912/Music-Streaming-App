import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart';
import 'package:websonix/pages/voicechat.dart';

class WaitingScreen extends StatefulWidget {
  final String roomId;
  final String roomName; // can be used for display purposes
  final String accessType;
  final int avatarIndex;

  const WaitingScreen(
      {Key? key,
      required this.roomId,
      required this.roomName,
      required this.accessType,
      required this.avatarIndex})
      : super(key: key);

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;
  bool _isNavigated = false;
  bool _autoJoinCalled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Waiting for Host Approval"),
        backgroundColor: const Color(0xFF1E1E1E),
        actions: [
          // Optionally allow the waiting user to cancel their join request.
          IconButton(
            icon: const Icon(Icons.cancel),
            tooltip: 'Cancel Request',
            onPressed: _cancelJoinRequest,
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('voice_chat_rooms')
            .doc(widget.roomId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
            ));
          }
          final data = snapshot.data!.data() as Map<String, dynamic>?;

          // Retrieve waiting and approved lists.
          final List<dynamic> waitingParticipants =
              data?['waitingParticipants'] as List<dynamic>? ?? [];
          final List<dynamic> joinedParticipants =
              data?['joinedParticipants'] as List<dynamic>? ?? [];

          // Check if the current user is approved
          bool isApproved = joinedParticipants.any((participant) {
            return (participant is Map<String, dynamic> &&
                    participant['uid'] == currentUser!.uid) ||
                (participant is String && participant == currentUser!.uid);
          });

          // If approved and not navigated, handle navigation
          if (isApproved && !_isNavigated) {
            _isNavigated = true; // Set flag to prevent multiple navigations

            // Wait for the UI to update, then navigate
            Future.delayed(Duration(milliseconds: 500), () {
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

              // Join the call and navigate to VoiceChatView
              call.join().then((result) async {
                if (result.isSuccess) {
                  try {
                    final doc = await FirebaseFirestore.instance
                                .collection('voice_chat_rooms')
                                .doc(widget.roomId)
                                .get();                         

                    List<Map<String, dynamic>> joinedParticipants = [];

                    if (doc.exists && doc.data()?['joinedParticipants'] != null) {
                      joinedParticipants = List<Map<String, dynamic>>.from(
                        doc.data()!['joinedParticipants'],
                      );
                    }
                    // Navigate with the fetched participants
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => VoiceChatView(
                          call: call,
                          roomId: widget.roomId,
                          roomName: widget.roomName,
                          isCreator: false,
                          accessType: widget.accessType,
                          joinedParticipants: joinedParticipants,
                        ),
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error fetching participants: $e')),
                    );    
                  }                  
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Failed to join: ${result.toString()}')),
                  );
                }
              });
            });
          }

          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.hourglass_empty,
                    color: Colors.white54, size: 80),
                const SizedBox(height: 20),
                const Text(
                  "Waiting for host approval...",
                  style: TextStyle(color: Colors.white, fontSize: 20),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                if (waitingParticipants.isNotEmpty)
                  Column(
                    children: [
                      const Text(
                        "Your join request has been sent. Please wait until the host approves it.",
                        style: TextStyle(color: Colors.white70),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Waiting Participants:",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      ListView.builder(
                        shrinkWrap: true,
                        itemCount: waitingParticipants.length,
                        itemBuilder: (context, index) {
                          final participant = waitingParticipants[index];
                          return ListTile(
                            title: Text(
                              participant['name'] ?? 'Unknown',
                              style: TextStyle(color: Colors.white),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Called when the user taps the cancel button.
  void _cancelJoinRequest() async {
    if (currentUser == null) return;
    try {
      debugPrint("Cancelled joining request");
      await FirebaseFirestore.instance
          .collection('voice_chat_rooms')
          .doc(widget.roomId)
          .update({
        'waitingParticipants': FieldValue.arrayRemove([
          {
            'uid': currentUser!.uid,
            'name': currentUser!.displayName ?? 'Anonymous',
            'avatarIndex': widget.avatarIndex
          }
        ]),
      });
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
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
      });

      final roomSnapshot = await roomRef.get();
      final joinedParticipants = List<Map<String, dynamic>>.from(
        roomSnapshot.data()?['joinedParticipants'] ?? [],
      );

      // Create a call instance for the approved participant
      final client = StreamVideo.instance;
      final call = client.makeCall(
        callType: StreamCallType.audioRoom(),
        id: widget.roomId,
      );

      // Set call options
      call.connectOptions = CallConnectOptions(
        camera: TrackOption.disabled(),
        microphone: TrackOption.enabled(),
        screenShare: TrackOption.disabled(),
      );

      // Join the call for the approved participant
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        // Navigate to the VoiceChatView for the approved participant
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => VoiceChatView(
              call: call,
              roomId: widget.roomId,
              roomName: widget.roomName,
              isCreator: false,
              accessType: widget.accessType,
              joinedParticipants: joinedParticipants
            )
          ),
        );
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Approved ${participant['name']}')));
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
                        onPressed: () {
                          // Call the approve function here
                          _approveParticipant(participant);
                        },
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
}
