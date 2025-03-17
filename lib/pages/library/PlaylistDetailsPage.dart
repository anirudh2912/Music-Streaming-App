import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/music_player_provider.dart';

class PlaylistDetailsPage extends StatefulWidget {
  final Map<String, dynamic> playlist;

  const PlaylistDetailsPage({Key? key, required this.playlist})
      : super(key: key);

  @override
  State<PlaylistDetailsPage> createState() => _PlaylistDetailsPageState();
}

class _PlaylistDetailsPageState extends State<PlaylistDetailsPage> {
  late Future<List<DocumentSnapshot>> _songsFuture;

  @override
  void initState() {
    super.initState();
    _songsFuture = _fetchSongs(widget.playlist['songs']);
  }

  // Fetch songs from Firestore using the doc IDs in the 'songs' array
  Future<List<DocumentSnapshot>> _fetchSongs(List<dynamic> songIds) async {
    if (songIds.isEmpty) return [];

    List<DocumentSnapshot> allDocs = [];

    // Firebase 'whereIn' supports a max of 10 items, so we batch requests
    for (int i = 0; i < songIds.length; i += 10) {
      final batchIds =
          songIds.sublist(i, i + 10 > songIds.length ? songIds.length : i + 10);
      final querySnapshot = await FirebaseFirestore.instance
          .collection('nfts')
          .where(FieldPath.documentId,
              whereIn: batchIds.map((id) => id.toString()).toList())
          // .orderBy('timestamp', descending: true) // Remove this line if you don't have 'timestamp'
          .get();

      allDocs.addAll(querySnapshot.docs);
    }

    return allDocs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.playlist['name'] ?? 'Playlist'),
        backgroundColor: Colors.black,
      ),
      backgroundColor: Colors.black,
      body: FutureBuilder<List<DocumentSnapshot>>(
        future: _songsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Error: ${snapshot.error}',
                    style: TextStyle(color: Colors.white)));
          }

          final docs = snapshot.data ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text('No songs in this playlist',
                  style: TextStyle(color: Colors.white)),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final metadata = data['metadata'] as Map<String, dynamic>?;

              // Extract the fields you need
              final songTitle = metadata?['name'] ?? 'Unknown Song';
              final artist = data['artist'] ?? 'Unknown Artist';
              final musicFileUrl = data['musicFileUrl'] ?? '';

              // Handle IPFS or normal image URLs
              String imageUrl = metadata?['image'] ?? '';
              if (imageUrl.startsWith('ipfs://')) {
                imageUrl =
                    imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
              }

              return Card(
                color: const Color(0xFF251440),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      imageUrl,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 50,
                          height: 50,
                          color: Colors.grey,
                          child: const Icon(Icons.error),
                        );
                      },
                    ),
                  ),
                  title: Text(songTitle,
                      style: const TextStyle(color: Colors.white)),
                  subtitle: Text(artist,
                      style: const TextStyle(color: Colors.white70)),
                  onTap: () {
                    context.read<MusicPlayerProvider>().playSong(
                          songTitle,
                          artist,
                          imageUrl,
                          musicFileUrl,
                        );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
