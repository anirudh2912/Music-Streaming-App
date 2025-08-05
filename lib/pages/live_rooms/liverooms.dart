import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video/stream_video.dart' hide ConnectionState;
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;

import 'live_stream_screen.dart';
import '../../services/stream_video_helper.dart';
import '../../services/cosmos_rest_service.dart';
import 'live_room.dart';

class JoinLiveRoomsScreen extends StatefulWidget {
  const JoinLiveRoomsScreen({Key? key}) : super(key: key);

  @override
  _JoinLiveRoomsScreenState createState() => _JoinLiveRoomsScreenState();
}

class _JoinLiveRoomsScreenState extends State<JoinLiveRoomsScreen> {
  final _cosmosService = CosmosRestService();   // keep one instance
  String _selectedFilter = 'Ongoing';
  bool _isJoining = false;
  late Future<List<LiveRoom>> _roomsFuture;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  void _loadRooms() {
    _roomsFuture = _fetchActiveRooms();
    setState(() {});
  }

  /* ───────────────────────── COSMOS QUERY ───────────────────────── */

  /// Returns every document where `isActive` == true.
  Future<List<LiveRoom>> _fetchActiveRooms() async {
    try {
      final url = '${_cosmosService.baseUrl}/dbs/musicAppDB/colls/live_rooms/docs';
      final body = {
        'query'     : 'SELECT * FROM c WHERE c.isActive = true',
        'parameters': []
      };

      final result = await _cosmosService.queryCosmos(
        url: url,
        method: 'POST',
        body: body,
      );

      final docs = (result['Documents'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      return docs.map(LiveRoom.fromJson).toList();
    } catch (e, st) {
      debugPrint('Error fetching active rooms: $e\n$st');
      return [];
    }
  }

  /* ───────────────────────── join room logic ────────────────────── */

  Future<void> _joinRoom(String roomId, LiveRoom room) async {
    setState(() => _isJoining = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      /* add viewer to participants */
      final participant = {
        'userId'   : user.uid,
        'userName' : user.displayName ?? 'User ${user.uid.substring(0, 6)}',
        'role'     : 'viewer',
        'joinedAt' : DateTime.now().toIso8601String(),
      };

      await _cosmosService.updateOne(
        'live_rooms',
        roomId,
        {r'$push': {'participants': participant}},
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$roomId"]'},
      );

      /* join Stream call */
      final call = StreamVideo.instance.makeCall(
        callType: StreamCallType.liveStream(),
        id: roomId,
      )..connectOptions = CallConnectOptions(
          camera: TrackOption.disabled(),
          microphone: TrackOption.disabled(),
        );

      final result = await call.join();
      if (!result.isSuccess) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to join room: $result')),
          );
        }
        return;
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveStreamScreen(
            call     : call,
            isHost   : false,
            roomId   : room.id,
            roomTitle: room.title,
            hostName : room.hostName,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error joining room: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error joining room: $e')));
      }
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  /* ------------- helper to create a dummy room for testing -------- */

  Future<void> _createTestRoom() async {
    try {
      final roomId = 'test-room-${DateTime.now().millisecondsSinceEpoch}';
      final testRoom = {
        'id'        : roomId,
        'title'     : 'Test Live Room',
        'hostName'  : 'Test Host',
        'isActive'  : true,
        'isLive'    : true,
        'createdAt' : DateTime.now().toIso8601String(),
        'participants': [],
      };

      await _cosmosService.insertOne(
        'live_rooms',
        testRoom,
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$roomId"]'},
      );

      _loadRooms();
    } catch (e) {
      debugPrint('Error creating test room: $e');
    }
  }

  /* ──────────────────────────  UI widgets  ──────────────────────── */

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.pinkAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.pinkAccent : Colors.grey,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildRoomCard(LiveRoom room) {
    final diff = DateTime.now().difference(room.createdAt);
    final timeAgo = diff.inMinutes < 60
        ? '${diff.inMinutes} min ago'
        : diff.inHours < 24
            ? '${diff.inHours} hr ago'
            : '${diff.inDays} day ago';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        color: Colors.grey[900],
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              /* thumbnail */
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  children: [
                    const Align(
                      alignment: Alignment.center,
                      child: Icon(Icons.live_tv, size: 40, color: Colors.grey),
                    ),
                    if (room.isLive)
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'LIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              /* details */
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Hosted by ${room.username ?? room.hostName}',
                      style: TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: room.isLive ? Colors.red : Colors.grey,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            room.isLive ? 'LIVE' : 'ENDED',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(timeAgo,
                            style: TextStyle(
                                color: Colors.grey[500], fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              /* join button */
              GestureDetector(
                onTap: _isJoining ? null : () => _joinRoom(room.id, room),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: _isJoining ? Colors.grey : Colors.pinkAccent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: _isJoining
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Join',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /* ───────────────────────── Scaffold / FutureBuilder ──────────── */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Interactive Rooms',
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Create Test Room',
            onPressed: _createTestRoom,
          )
        ],
        elevation: 0,
      ),
      body: Column(
        children: [
          /* filter chips */
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _buildFilterChip('Ongoing'),
                const SizedBox(width: 12),
                _buildFilterChip('Upcoming'),
                const SizedBox(width: 12),
                _buildFilterChip('Superfans'),
              ],
            ),
          ),
          /* refresh */
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Refresh',
              onPressed: _loadRooms,
            ),
          ),
          /* list */
          Expanded(
            child: FutureBuilder<List<LiveRoom>>(
              future: _roomsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child:
                          CircularProgressIndicator(color: Colors.pinkAccent));
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Error loading rooms: ${snapshot.error}',
                            style: const TextStyle(color: Colors.white),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadRooms, child: const Text('Retry')),
                      ],
                    ),
                  );
                }
                final rooms = snapshot.data ?? [];
                if (rooms.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.live_tv_outlined,
                            size: 64, color: Colors.grey[600]),
                        const SizedBox(height: 16),
                        Text('No ${_selectedFilter.toLowerCase()} rooms available',
                            style:
                                TextStyle(color: Colors.grey[400], fontSize: 16)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _createTestRoom,
                          child: const Text('Create Test Room'),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: rooms.length,
                  itemBuilder: (_, i) => _buildRoomCard(rooms[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
