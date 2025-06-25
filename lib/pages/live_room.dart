import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:stream_video/stream_video.dart';
import '../pages/live_rooms/live_stream_screen.dart';
import '../pages/live_rooms/host_live_stream_screen.dart'; 

class LiveRoomScreen extends StatefulWidget {
  const LiveRoomScreen({Key? key}) : super(key: key);

  @override
  State<LiveRoomScreen> createState() => _LiveRoomScreenState();
}

class _LiveRoomScreenState extends State<LiveRoomScreen> {
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

Future<void> _createRoom() async {
  if (_roomController.text.trim().isEmpty) return;
  setState(() => isCreatingRoom = true);
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('User not logged in');

    final roomRef = await FirebaseFirestore.instance.collection('live_rooms').add({
      'name': _roomController.text.trim(),
      'hostName': user.displayName ?? 'Anonymous',
      'hostId': user.uid,
      'hostEmail': user.email,
      'isActive': true,
      'isLive': true,
      'viewerCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });

    final client = StreamVideo.instance;
    final call = client.makeCall(
      callType: StreamCallType.liveStream(),
      id: roomRef.id,
    );

    call.connectOptions = CallConnectOptions(
      camera: TrackOption.enabled(),
      microphone: TrackOption.enabled(),
    );

    // Initialize call with creator as host
    final result = await call.getOrCreate(
      members: [
        MemberRequest(
          userId: user.uid,
          role: 'host',
        ),
      ],
      custom: {
        'created_by_id': user.uid,
      },
    );

    if (result.isSuccess) {
      await call.join();
      await call.goLive();

      // Set creator as host in Firestore
      await FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(roomRef.id)
          .collection('participants')
          .doc(user.uid)
          .set({
        'userId': user.uid,
        'role': 'host',
        'active': true,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HostLiveStreamScreen(
            call: call,
            isHost: true,
          ),
        ),
      );
    } else {
      debugPrint('Failed to create call: ${result.toString()}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create call: ${result.toString()}')),
      );
    }
  } catch (e) {
    debugPrint('Error creating room: $e');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creating room: $e')));
  } finally {
    if (mounted) setState(() => isCreatingRoom = false);
  }
}

  Future<void> _joinRoom(String roomId) async {
    try {
      final roomSnapshot =
          await FirebaseFirestore.instance.collection('live_rooms').doc(roomId).get();
      if (!roomSnapshot.exists || roomSnapshot.data()?['isLive'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This room is no longer live.')),
        );
        return;
      }

      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.liveStream(),
        id: roomId,
      );
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.disabled(),
      );
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        await FirebaseFirestore.instance.collection('live_rooms').doc(roomId).update({
          'viewerCount': FieldValue.increment(1),
        });
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveStreamScreen(
              call: call,
              isHost: false,
            ),
          ),
        );
      } else {
        debugPrint('Failed to join call: ${joinResult.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join call: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error joining room: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error joining room: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E102A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E102A),
        title: const Text(
          'Live Rooms',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _roomController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Enter Room Name',
                        hintStyle: const TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(color: Colors.white),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(color: Colors.white),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(color: Colors.pinkAccent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7A45E5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onPressed: isCreatingRoom ? null : _createRoom,
                    child: isCreatingRoom
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Create Room"),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('live_rooms')
                      .where('isLive', isEqualTo: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator(color: Colors.white));
                    }
                    final rooms = snapshot.data!.docs;
                    if (rooms.isEmpty) {
                      return const Center(
                        child: Text(
                          "No ongoing live rooms",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: rooms.length,
                      itemBuilder: (context, index) {
                        final room = rooms[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8.0),
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFF30164F),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      room['name'],
                                      style: const TextStyle(color: Colors.white, fontSize: 16),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Host: ${room['hostName']}",
                                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF7A45E5),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                ),
                                onPressed: () => _joinRoom(room.id),
                                child: const Text("Join"),
                              ),
                            ],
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