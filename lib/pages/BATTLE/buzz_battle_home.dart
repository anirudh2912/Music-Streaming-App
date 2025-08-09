import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import '../live_rooms/live_stream_screen.dart';
import '../live_rooms/liverooms.dart';

class BuzzBattleHome extends StatelessWidget {
  final String artistId;
  const BuzzBattleHome({Key? key, required this.artistId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('artists').doc(artistId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF3A1100), Color(0xFF000000)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: const Center(child: CircularProgressIndicator()),
            ),
          );
        }
        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final profilePic = data?['profilePicture'] ?? '';
        final name = data?['stageName'] ?? 'Artist';
        return Scaffold(
          body: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF3A1100), Color(0xFF000000)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 24),
                    CircleAvatar(
                      radius: 48,
                      backgroundImage: profilePic.isNotEmpty
                          ? NetworkImage(profilePic)
                          : AssetImage('lib/assets/avatar8.png') as ImageProvider,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 200,
                      height: 38,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (context) => const JoinLiveRoomsScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF3EDB),
                          shape: const StadiumBorder(),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Rejoin Stream',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Live Battles',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Live Battles List
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('battles').where('isLive', isEqualTo: true).snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError) {
                            return const Center(child: Text('Error loading battles', style: TextStyle(color: Colors.white70)));
                          }
                          final battles = snapshot.data?.docs ?? [];
                          if (battles.isEmpty) {
                            return const Center(child: Text('No live battles', style: TextStyle(color: Colors.white70)));
                          }
                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: battles.length,
                            itemBuilder: (context, index) {
                              final battle = battles[index];
                              final data = battle.data() as Map<String, dynamic>;
                              final List participants = data['participants'] ?? [];
                              return FutureBuilder<List<Map<String, dynamic>>>(
                                future: _fetchArtists(participants),
                                builder: (context, artistSnap) {
                                  if (!artistSnap.hasData) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 12),
                                      child: Center(child: CircularProgressIndicator()),
                                    );
                                  }
                                  final artists = artistSnap.data!;
                                  return Card(
                                    color: const Color(0xFF2D1152),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    margin: const EdgeInsets.symmetric(vertical: 8),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Row(
                                        children: [
                                          if (artists.isNotEmpty)
                                            CircleAvatar(
                                              radius: 28,
                                              backgroundImage: artists[0]['profilePicture'].isNotEmpty
                                                  ? NetworkImage(artists[0]['profilePicture'])
                                                  : AssetImage('lib/assets/avatar8.png') as ImageProvider,
                                            ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                Text(
                                                  artists.isNotEmpty ? artists[0]['name'] : 'Artist',
                                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                                ),
                                                const Text('vs', style: TextStyle(color: Colors.white70)),
                                                Text(
                                                  artists.length > 1 ? artists[1]['name'] : 'Artist',
                                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          if (artists.length > 1)
                                            CircleAvatar(
                                              radius: 28,
                                              backgroundImage: artists[1]['profilePicture'].isNotEmpty
                                                  ? NetworkImage(artists[1]['profilePicture'])
                                                  : AssetImage('lib/assets/avatar8.png') as ImageProvider,
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _fetchArtists(List participantIds) async {
    List<Map<String, dynamic>> artists = [];
    for (final id in participantIds.take(2)) {
      final doc = await FirebaseFirestore.instance.collection('artists').doc(id).get();
      final data = doc.data();
      artists.add({
        'name': data?['stageName'] ?? 'Artist',
        'profilePicture': data?['profilePicture'] ?? '',
      });
    }
    return artists;
  }
} 