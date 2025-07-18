import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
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
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    if (_roomController.text.isEmpty) {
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
        'name': _roomController.text,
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
            builder: (context) => LiveStreamScreen(
              call: call,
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

  Future<void> _joinRoom(String roomId) async {
    try {
      final room = await _cosmosService.findOne('live_rooms', roomId);
      if (room == null || room['isLive'] != true) {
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
        // Increment viewerCount using REST API
        await _cosmosService.updateOne('live_rooms', roomId,
            {'viewerCount': (room['viewerCount'] ?? 0) + 1},
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$roomId"]'});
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
          SnackBar(
              content: Text('Failed to join call: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error joining room: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error joining room: $e')));
    }
  }

  Future<List<Map<String, dynamic>>> _fetchLiveRooms() async {
    final rooms = await _cosmosService.find('live_rooms', {'isLive': true});
    return rooms;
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
                          borderSide:
                              const BorderSide(color: Colors.pinkAccent),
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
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
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchLiveRooms(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(
                          child:
                              CircularProgressIndicator(color: Colors.white));
                    }
                    final rooms = snapshot.data!;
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
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 16),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Host: ${room['hostName']}",
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 14),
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
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 6),
                                ),
                                onPressed: () => _joinRoom(room['_id']),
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
