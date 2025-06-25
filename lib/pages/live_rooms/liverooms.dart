import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:websonix/pages/live_rooms/highlights.dart';
import 'package:websonix/pages/live_rooms/live_stream_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:stream_video/stream_video.dart';

class InteractiveRoomsScreen extends StatefulWidget {
  const InteractiveRoomsScreen({super.key});

  @override
  State<InteractiveRoomsScreen> createState() => _InteractiveRoomsScreenState();
}

class _InteractiveRoomsScreenState extends State<InteractiveRoomsScreen> {
  bool isUpcomingSelected = true;
  String? _joiningRoomId;

  final List<String> roomList = List.generate(6, (index) => 'Aniruth Ravi');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E102A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Interactive Rooms",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  )
                ],
              ),

              const SizedBox(height: 16),

              // Tabs
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isUpcomingSelected = true;
                      });
                    },
                    child: _buildTabButton("Upcoming", isUpcomingSelected),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isUpcomingSelected = false;
                      });
                    },
                    child: _buildTabButton("Ongoing", !isUpcomingSelected),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Content in Expanded to make it scrollable and sized properly
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('live_rooms')
                      .where('isLive', isEqualTo: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final rooms = snapshot.data!.docs;
                    if (rooms.isEmpty) {
                      return const Center(
                        child: Text(
                          "No live rooms right now.",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: rooms.length,
                      itemBuilder: (context, index) {
                        final room = rooms[index];
                        final data = room.data() as Map<String, dynamic>?;
                        if (data == null || !data.containsKey('hostEmail')) {
                          return SizedBox.shrink();
                        }
                        final hostEmail = data['hostEmail'];
                        return FutureBuilder<QuerySnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('artists')
                              .where('email', isEqualTo: hostEmail)
                              .limit(1)
                              .get(),
                          builder: (context, artistSnap) {
                            if (!artistSnap.hasData ||
                                artistSnap.data!.docs.isEmpty) {
                              // fallback UI if artist not found
                              return SizedBox.shrink();
                            }
                            final artist = artistSnap.data!.docs.first;
                            final profilePic = artist['profilePicture'] ?? '';
                            final artistName = artist['artistName'] ?? 'Artist';
                            final viewers = 0;
                            final title = room['title'] ?? 'Live Show';
                            return _buildRoomCard(
                              context,
                              profilePic,
                              viewers,
                              artistName,
                              title,
                              room['isLive'] == true,
                              room.id,
                              _joiningRoomId == room.id,
                            );
                          },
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

  Widget _buildTabButton(String title, bool selected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? Colors.pinkAccent : Colors.transparent,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white),
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRoomCard(
    BuildContext context,
    String profilePic,
    int viewers,
    String artistName,
    String eventTitle,
    bool isLive,
    String roomId,
    bool isLoading,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF30164F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Profile Picture
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: profilePic.isNotEmpty
                      ? Image.network(
                          profilePic,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 60,
                          height: 60,
                          color: Colors.grey[300],
                          child: const Icon(Icons.person, size: 40),
                        ),
                ),
                if (isLive)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        "LIVE",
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
          // Info
          Expanded(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eventTitle,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    artistName,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.remove_red_eye,
                          color: Colors.pinkAccent, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        "$viewers watching",
                        style: const TextStyle(
                            color: Colors.pinkAccent, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Join Button
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onPressed: isLoading ? null : () => _joinRoom(roomId),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text("Join"),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _joinRoom(String roomId) async {
    setState(() {
      _joiningRoomId = roomId;
    });
    try {
      final roomSnapshot = await FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(roomId)
          .get();
      if (!roomSnapshot.exists || roomSnapshot.data()?['isLive'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This room is no longer live.')),
        );
        return;
      }

      final client = StreamVideo.instance;
      final call = client.makeCall(
        callType: StreamCallType.liveStream(),
        id: roomId,
      );
      call.connectOptions = CallConnectOptions(
        camera: TrackOption.disabled(),
        microphone: TrackOption.disabled(),
      );
      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        await FirebaseFirestore.instance
            .collection('live_rooms')
            .doc(roomId)
            .update({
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
          SnackBar(
              content: Text('Failed to join call: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error joining room: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error joining room: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _joiningRoomId = null;
        });
      }
    }
  }
}
