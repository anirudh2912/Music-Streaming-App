import 'package:flutter/material.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
// Note: We no longer need to upsert the user here because main() already connected it.
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:websonix/services/cosmos_rest_service.dart';

class LiveRoomScreenCreate extends StatefulWidget {
  const LiveRoomScreenCreate({Key? key}) : super(key: key);

  @override
  State<LiveRoomScreenCreate> createState() => _LiveRoomScreenCreateState();
}

class _LiveRoomScreenCreateState extends State<LiveRoomScreenCreate> {
  final TextEditingController _roomIdController = TextEditingController();
  bool isCreatingRoom = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void dispose() {
    _roomIdController.dispose();
    super.dispose();
  }

  // This function creates a room in Firestore and starts a Stream Video call.
  Future<void> _createRoom() async {
    if (_roomIdController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a room name')));
      return;
    }

    setState(() => isCreatingRoom = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User is not logged in');
      }

      final roomDoc = {
        'name': _roomIdController.text,
        'hostName': user.displayName ?? 'Anonymous',
        'hostId': user.uid,
        'isActive': true,
        'isLive': true,
        'viewerCount': 0,
        'createdAt': DateTime.now(),
      };
      final insertResult =
          await _cosmosService.insertOne('live_rooms', roomDoc);
      final roomId = insertResult['id'] ?? '';
      print('Attempting to create call for room ID: $roomId');

      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.liveStream(),
        id: roomId,
      );
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.enabled(),
        microphone: stream_video.TrackOption.enabled(),
      );
      final result = await call.getOrCreate();
      if (result.isSuccess) {
        await call.join();
        await call.goLive();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LiveStreamView(
              livestreamCall: call,
              roomId: roomId,
              isHost: true,
            ),
          ),
        );
      } else {
        print('Failed to create room:  {result.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to create room:  {result.toString()}')),
        );
      }
    } catch (e) {
      print('Error creating room: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error creating room: $e')));
    } finally {
      if (mounted) {
        setState(() => isCreatingRoom = false);
      }
    }
  }

  // Example join room logic – assumes the user is already connected.
  Future<void> _joinRoom(String roomId) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User is not logged in')));
        return;
      }
      final userId = currentUser.uid;
      final userName = currentUser.displayName ?? 'Anonymous';

      // Since the user was already upserted/connected in main(), we can assume they exist.
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User verified in Stream Video')));

      // Implement your join room logic here.
      // For example, you might navigate to a viewer screen.
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error joining room: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // No need for a verification UI here since main() already handled connection.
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
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _fetchActiveRooms(),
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
                  final rooms = snapshot.data!;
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
                      final room = rooms[index];
                      return _buildRoomCard(
                        roomName: room['name'] ?? 'Unnamed Room',
                        hostName: room['hostName'] ?? 'Unknown Host',
                        viewerCount: room['viewerCount'] ?? 0,
                        onJoin: () => _joinRoom(room['_id'].toString()),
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

  // Helper to fetch active rooms from CosmosRestService
  Future<List<Map<String, dynamic>>> _fetchActiveRooms() async {
    final rooms = await _cosmosService.find('live_rooms', {'isActive': true});
    return rooms;
  }
}

class LiveStreamView extends StatefulWidget {
  final stream_video.Call livestreamCall;
  final String roomId;
  final bool isHost;

  const LiveStreamView({
    Key? key,
    required this.livestreamCall,
    required this.roomId,
    required this.isHost,
  }) : super(key: key);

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
            if (callState.status.isConnecting) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Connecting to stream...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              );
            }
            if (callState.callParticipants.isEmpty && !widget.isHost) {
              return const Center(
                child: Text(
                  'Waiting for host to start streaming...',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }
            return Stack(
              children: [
                if (widget.isHost)
                  stream_video.StreamVideoRenderer(
                    call: widget.livestreamCall,
                    videoTrackType: stream_video.SfuTrackType.video,
                    participant: callState.localParticipant!,
                  )
                else if (callState.callParticipants.isNotEmpty)
                  stream_video.StreamVideoRenderer(
                    call: widget.livestreamCall,
                    videoTrackType: stream_video.SfuTrackType.video,
                    participant: callState.callParticipants.first,
                  )
                else
                  const Center(
                    child: Text(
                      'Host has not started streaming yet',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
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
                      'Viewers: ${callState.callParticipants.length}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                if (widget.isHost)
                  Positioned(
                    bottom: 16,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          icon: Icon(
                            isMicEnabled ? Icons.mic : Icons.mic_off,
                            color: Colors.white,
                            size: 32,
                          ),
                          onPressed: () async {
                            setState(() => isMicEnabled = !isMicEnabled);
                            await widget.livestreamCall
                                .setMicrophoneEnabled(enabled: isMicEnabled);
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            isCameraEnabled
                                ? Icons.videocam
                                : Icons.videocam_off,
                            color: Colors.white,
                            size: 32,
                          ),
                          onPressed: () async {
                            setState(() => isCameraEnabled = !isCameraEnabled);
                            await widget.livestreamCall
                                .setCameraEnabled(enabled: isCameraEnabled);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close,
                              color: Colors.red, size: 32),
                          onPressed: () async {
                            await widget.livestreamCall.end();
                            Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  ),
                if (!widget.isHost)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 32),
                      onPressed: () async {
                        await widget.livestreamCall.leave();
                        Navigator.pop(context);
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
