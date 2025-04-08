import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'chatfeature.dart'; // Import your chat widget

// Extension for firstWhereOrNull function
extension IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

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

  // Create a room and start the call as host.
  Future<void> _createRoom() async {
    if (_roomController.text.trim().isEmpty) return;
    setState(() => isCreatingRoom = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      // Create a room document in Firestore.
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

    
      // Use the connected Stream Video client.
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.liveStream(),
        id: roomRef.id,
      );

      // Set call options for the host (enable camera and microphone).
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.enabled(),
        microphone: stream_video.TrackOption.enabled(),
      );

      final result = await call.getOrCreate();
      if (result.isSuccess) {
        await call.join();
        await call.goLive(); // Important for livestreaming

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveStreamView(
              livestreamCall: call,
              roomId: roomRef.id,
              isHost: true,
              hostEmail: user.email,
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error creating room: $e')));
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Live Rooms")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('live_rooms')
            .where('isLive', isEqualTo: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snapshot.data!.docs;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _roomController,
                  decoration: const InputDecoration(
                    hintText: "Enter Room Name",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: isCreatingRoom ? null : _createRoom,
                child: isCreatingRoom
                    ? const CircularProgressIndicator()
                    : const Text("Create Room"),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    final room = rooms[index];
                    return ListTile(
                      title: Text(room['name']),
                      subtitle: Text("Host: ${room['hostName']}"),
                      trailing: ElevatedButton(
                        onPressed: () async {
                          final client = stream_video.StreamVideo.instance;
                          final call = client.makeCall(
                            callType: stream_video.StreamCallType.liveStream(),
                            id: room.id,
                          );
                          // For viewers, disable their own camera and mic.
                          call.connectOptions = stream_video.CallConnectOptions(
                            camera: stream_video.TrackOption.disabled(),
                            microphone: stream_video.TrackOption.disabled(),
                          );
                          final joinResult = await call.join();
                          if (joinResult.isSuccess) {
                            // Update viewer count
                            await FirebaseFirestore.instance
                                .collection('live_rooms')
                                .doc(room.id)
                                .update({
                              'viewerCount': FieldValue.increment(1),
                            });

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LiveStreamView(
                                  livestreamCall: call,
                                  roomId: room.id,
                                  isHost: false,
                                  hostId: room['hostId'],
                                  hostEmail: room['hostEmail'],
                                ),
                              ),
                            );
                          } else {
                            debugPrint(
                                'Failed to join call: ${joinResult.toString()}');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Failed to join call: ${joinResult.toString()}')),
                            );
                          }
                        },
                        child: const Text("Join"),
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

class LiveStreamView extends StatefulWidget {
  final stream_video.Call livestreamCall;
  final String roomId;
  final bool isHost;
  final String? hostId; 
  final String? hostEmail;

const LiveStreamView({
  Key? key,
  required this.livestreamCall,
  required this.roomId,
  required this.isHost,
  this.hostId,
  this.hostEmail,
}) : super(key: key);

  @override
  State<LiveStreamView> createState() => _LiveStreamViewState();
}

class _LiveStreamViewState extends State<LiveStreamView> {
  @override
  void dispose() {
    // For viewers, decrement viewer count when leaving
    if (!widget.isHost) {
      FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.roomId)
          .update({
        'viewerCount': FieldValue.increment(-1),
      }).catchError((error) {
        debugPrint('Error updating viewer count: $error');
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<stream_video.CallState>(
      stream: widget.livestreamCall.state.asStream(),
      builder: (context, snapshot) {
        final callState =
            snapshot.data ?? widget.livestreamCall.state.value;

        if (widget.isHost) {
          // Host view: display own video, room info, and the chat widget
          return Scaffold(
            appBar: AppBar(
              title: const Text("Live Stream (Host)"),
              actions: [
                IconButton(
                  icon: const Icon(Icons.call_end),
                  color: Colors.red,
                  onPressed: () async {
                    // Host leaves the call
                    await widget.livestreamCall.leave();
                    // Update room status in Firestore
                    await FirebaseFirestore.instance
                        .collection('live_rooms')
                        .doc(widget.roomId)
                        .update({
                      'isLive': false,
                      'isActive': false,
                    });
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            ),
            body: Column(
              children: [
                // Video Feed
                Container(
                  width: MediaQuery.of(context).size.width,
                  height: MediaQuery.of(context).size.height * 0.5,
                  color: Colors.black,
                  child: callState.localParticipant != null
                      ? stream_video.StreamVideoRenderer(
                          call: widget.livestreamCall,
                          videoTrackType:
                              stream_video.SfuTrackType.video,
                          participant: callState.localParticipant!,
                        )
                      : const Center(
                          child: Text(
                          "Loading your camera...",
                          style: TextStyle(color: Colors.white),
                        )),
                ),
                const SizedBox(height: 10),
                const Text("You are live streaming",
                    style: TextStyle(color: Colors.white, fontSize: 18)),
                Text("Room ID: ${widget.roomId}",
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 14)),
                // Viewer count display
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('live_rooms')
                      .doc(widget.roomId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      final data = snapshot.data!.data()
                          as Map<String, dynamic>?;
                      final viewerCount = data?['viewerCount'] ?? 0;
                      return Text(
                        "$viewerCount viewers watching",
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14),
                      );
                    }
                    return const SizedBox();
                  },
                ),
                // Chat widget takes up remaining space
                Expanded(
                  child: LiveChatFeature(
    roomId: widget.roomId,
    hostEmail: widget.hostEmail ?? '',
  ),
                ),
              ],
            ),
          );
        }

        // Viewer view: show host's video, room info, and integrated chat
        stream_video.CallParticipantState? hostParticipant;

        // Try to find the host participant by hostId
        if (widget.hostId != null) {
          hostParticipant = callState.callParticipants.firstWhereOrNull(
              (participant) => participant.userId == widget.hostId);
        }
        // If not found, choose any participant that's not local
        if (hostParticipant == null) {
          hostParticipant = callState.callParticipants.firstWhereOrNull(
              (participant) => participant != callState.localParticipant);
        }

        if (hostParticipant == null) {
          // Waiting screen if host's video is not yet available
return Scaffold(
  appBar: AppBar(
    title: const Text("Live Stream (Viewer)"),
    actions: [
      IconButton(
        icon: const Icon(Icons.exit_to_app),
        onPressed: () async {
          await widget.livestreamCall.leave();
          if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
      ),
    ],
  ),
  body: Column(
    children: [
      // Video Feed
      Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height * 0.5,
        color: Colors.black,
        child: hostParticipant != null
            ? stream_video.StreamVideoRenderer(
                call: widget.livestreamCall,
                videoTrackType: stream_video.SfuTrackType.video,
                participant: hostParticipant,
              )
            : const Center(
                child: Text(
                  "Waiting for host video...",
                  style: TextStyle(color: Colors.white),
                ),
              ),
      ),
      const SizedBox(height: 10),
      Text("Room ID: ${widget.roomId}",
          style: const TextStyle(color: Colors.white70, fontSize: 14)),
      // Viewer count display
      StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('live_rooms')
            .doc(widget.roomId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final data =
                snapshot.data!.data() as Map<String, dynamic>?;
            final viewerCount = data?['viewerCount'] ?? 0;
            return Text(
              "$viewerCount viewers watching",
              style:
                  const TextStyle(color: Colors.white70, fontSize: 14),
            );
          }
          return const SizedBox();
        },
      ),
      // Chat widget
      Expanded(
        child: LiveChatFeature(
    roomId: widget.roomId,
    hostEmail: widget.hostEmail ?? '', // Use a fallback if null
  ),
      ),
    ],
  ),
);
        }

        // Viewer view with host's video and chat integration.
        return Scaffold(
          appBar: AppBar(
            title: const Text("Live Stream (Viewer)"),
            actions: [
              IconButton(
                icon: const Icon(Icons.exit_to_app),
                onPressed: () async {
                  await widget.livestreamCall.leave();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Host video feed
              Container(
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.height * 0.5,
                color: Colors.black,
                child: stream_video.StreamVideoRenderer(
                  call: widget.livestreamCall,
                  videoTrackType: stream_video.SfuTrackType.video,
                  participant: hostParticipant,
                ),
              ),
              const SizedBox(height: 10),
              const Text("Viewing host's stream",
                  style: TextStyle(color: Colors.white, fontSize: 18)),
              // Viewer count display
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('live_rooms')
                    .doc(widget.roomId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    final data = snapshot.data!.data()
                        as Map<String, dynamic>?;
                    final viewerCount = data?['viewerCount'] ?? 0;
                    return Text(
                      "$viewerCount viewers watching",
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 14),
                    );
                  }
                  return const SizedBox();
                },
              ),
              // Chat widget takes up remaining space
              Expanded(
                        child: LiveChatFeature(
    roomId: widget.roomId,
    hostEmail: widget.hostEmail ?? '', // Use a fallback if null
  ),
              ),
            ],
          ),
        );
      },
    );
  }
}