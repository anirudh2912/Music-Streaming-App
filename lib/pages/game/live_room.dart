import 'package:flutter/material.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LiveRoomScreen extends StatefulWidget {
  const LiveRoomScreen({super.key});

  @override
  State<LiveRoomScreen> createState() => _LiveRoomScreenState();
}

class _LiveRoomScreenState extends State<LiveRoomScreen> {
  final TextEditingController _roomIdController = TextEditingController();
  bool isCreatingRoom = false;

  @override
  void dispose() {
    _roomIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF140A20),
      appBar: AppBar(
        title: const Text('Live Rooms'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Room Creation Section
            const Text(
              'Create a Room',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _roomIdController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter Room Name',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: const Color(0xFF251440),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isCreatingRoom ? null : _createRoom,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isCreatingRoom
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Create Room'),
              ),
            ),
            const SizedBox(height: 32),

            // Active Rooms Section
            const Text(
              'Active Rooms',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('live_rooms')
                    .where('isActive', isEqualTo: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Error loading rooms',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rooms = snapshot.data!.docs;

                  if (rooms.isEmpty) {
                    return const Center(
                      child: Text(
                        'No active rooms',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: rooms.length,
                    itemBuilder: (context, index) {
                      final room = rooms[index].data() as Map<String, dynamic>;
                      return _buildRoomCard(
                        roomName: room['name'] ?? 'Unnamed Room',
                        hostName: room['hostName'] ?? 'Unknown Host',
                        viewerCount: room['viewerCount'] ?? 0,
                        onJoin: () => _joinRoom(rooms[index].id),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomCard({
    required String roomName,
    required String hostName,
    required int viewerCount,
    required VoidCallback onJoin,
  }) {
    return Card(
      color: const Color(0xFF251440),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        title: Text(
          roomName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          'Host: $hostName',
          style: const TextStyle(color: Colors.white70),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$viewerCount viewers',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: onJoin,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Join'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createRoom() async {
    if (_roomIdController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a room name')),
      );
      return;
    }

    setState(() => isCreatingRoom = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      // Create room in Firebase
      final roomRef =
          await FirebaseFirestore.instance.collection('live_rooms').add({
        'name': _roomIdController.text,
        'hostName': user?.displayName ?? 'Anonymous',
        'hostId': user?.uid,
        'isActive': true,
        'isLive': true,
        'viewerCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Initialize Stream video call
      final call = StreamVideo.instance.makeCall(
        callType: StreamCallType.liveStream(),
        id: roomRef.id,
      );

      // Set up call options for host
      call.connectOptions = CallConnectOptions(
        camera: TrackOption.enabled(),
        microphone: TrackOption.enabled(),
      );

      final result = await call.getOrCreate();

      if (!mounted) return;

      if (result.isSuccess) {
        await call.join();
        await call.goLive();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveStreamView(
              livestreamCall: call,
              roomId: roomRef.id,
              isHost: true,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating room: $e')),
      );
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  Future<void> _joinRoom(String roomId) async {
    try {
      final call = StreamVideo.instance.makeCall(
        callType: StreamCallType.liveStream(),
        id: roomId,
      );

      // Set up call options for viewer
      call.connectOptions = CallConnectOptions(
        camera: TrackOption.disabled(),
        microphone: TrackOption.disabled(),
      );

      final result = await call.getOrCreate();

      if (!mounted) return;

      if (result.isSuccess) {
        await call.join();

        // Update viewer count
        await FirebaseFirestore.instance
            .collection('live_rooms')
            .doc(roomId)
            .update({
          'viewerCount': FieldValue.increment(1),
        });

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveStreamView(
              livestreamCall: call,
              roomId: roomId,
              isHost: false,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining room: $e')),
      );
    }
  }
}

class LiveStreamView extends StatefulWidget {
  final Call livestreamCall;
  final String roomId;
  final bool isHost;

  const LiveStreamView({
    super.key,
    required this.livestreamCall,
    required this.roomId,
    required this.isHost,
  });

  @override
  State<LiveStreamView> createState() => _LiveStreamViewState();
}

class _LiveStreamViewState extends State<LiveStreamView> {
  bool isMicEnabled = true;
  bool isCameraEnabled = true;

  @override
  void initState() {
    super.initState();
    if (widget.isHost) {
      _setupHostStream();
    }
  }

  Future<void> _setupHostStream() async {
    // Enable camera and microphone for host
    await widget.livestreamCall.setCameraEnabled(enabled: true);
    await widget.livestreamCall.setMicrophoneEnabled(enabled: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: StreamBuilder(
          stream: widget.livestreamCall.state.valueStream,
          initialData: widget.livestreamCall.state.value,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final callState = snapshot.data!;

            // Show appropriate message if no stream is available
            if (callState.callParticipants.isEmpty) {
              return const Center(
                child: Text(
                  'Waiting for stream to start...',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            return Stack(
              children: [
                // Main video stream
                StreamVideoRenderer(
                  call: widget.livestreamCall,
                  videoTrackType: SfuTrackType.video,
                  participant: widget.isHost
                      ? callState.localParticipant ??
                          callState.callParticipants.first
                      : callState.callParticipants.first,
                ),

                // Viewer count
                Positioned(
                  top: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Viewers: ${callState.callParticipants.length - 1}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),

                // Host controls
                if (widget.isHost)
                  Positioned(
                    bottom: 16,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Microphone toggle
                        IconButton(
                          icon: Icon(
                            isMicEnabled ? Icons.mic : Icons.mic_off,
                            color: Colors.white,
                          ),
                          onPressed: () async {
                            setState(() => isMicEnabled = !isMicEnabled);
                            await widget.livestreamCall
                                .setMicrophoneEnabled(enabled: isMicEnabled);
                          },
                        ),
                        // Camera toggle
                        IconButton(
                          icon: Icon(
                            isCameraEnabled
                                ? Icons.videocam
                                : Icons.videocam_off,
                            color: Colors.white,
                          ),
                          onPressed: () async {
                            setState(() => isCameraEnabled = !isCameraEnabled);
                            await widget.livestreamCall
                                .setCameraEnabled(enabled: isCameraEnabled);
                          },
                        ),
                        // End stream button
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () => _endStream(context),
                        ),
                      ],
                    ),
                  ),

                // Viewer close button
                if (!widget.isHost)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => _leaveStream(context),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _endStream(BuildContext context) async {
    try {
      // Update room status
      await FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.roomId)
          .update({
        'isActive': false,
        'isLive': false,
      });

      // End the call
      await widget.livestreamCall.end();

      if (context.mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error ending stream: $e')),
        );
      }
    }
  }

  Future<void> _leaveStream(BuildContext context) async {
    try {
      // Update viewer count
      await FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.roomId)
          .update({
        'viewerCount': FieldValue.increment(-1),
      });

      // Leave the call
      await widget.livestreamCall.leave();

      if (context.mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error leaving stream: $e')),
        );
      }
    }
  }
}
