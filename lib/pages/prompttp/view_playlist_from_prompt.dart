import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/music_player_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../playlist_detail.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class ViewPlaylistFromPrompt extends StatefulWidget {
  final List<String> songNames; // Receive playlist song names

  const ViewPlaylistFromPrompt({super.key, required this.songNames});

  @override
  State<ViewPlaylistFromPrompt> createState() => _ViewPlaylistFromPromptState();
}

class _ViewPlaylistFromPromptState extends State<ViewPlaylistFromPrompt> {
  List<Map<String, dynamic>> songs = [];
  bool _loading = true;
  int? _currentPlayingIndex;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _fetchSongsFromFirebase();
  }

  Future<void> _fetchSongsFromFirebase() async {
    List<Map<String, dynamic>> matchedSongs = [];
    for (int i = 0; i < widget.songNames.length; i += 10) {
      final batchNames = widget.songNames.sublist(
        i,
        i + 10 > widget.songNames.length ? widget.songNames.length : i + 10,
      );
      final docs = await _cosmosService.queryCosmos(
        url: '/nfts/batch',
        method: 'POST',
        body: {'names': batchNames},
      );
      matchedSongs.addAll(List<Map<String, dynamic>>.from(docs));
    }
    setState(() {
      songs = matchedSongs;
      _loading = false;
    });
  }

  void _playSong(int index) {
    if (index < 0 || index >= songs.length) return;

    final data = songs[index];
    final metadata = data['metadata'] as Map<String, dynamic>?;

    final songTitle = metadata?['name'] ?? 'Unknown Song';
    final username = data['username'] ?? 'Unknown Artist';
    final musicFileUrl = data['musicFileUrl'] ?? '';

    String imageUrl = metadata?['image'] ?? '';
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    // Use MusicPlayerProvider to play the song
    Provider.of<MusicPlayerProvider>(context, listen: false).playSong(
      songTitle,
      username,
      imageUrl,
      musicFileUrl,
    );

    setState(() {
      _currentPlayingIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFF3A1100),
        body: Column(
          children: [
            // Back button and title
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      "Generated Playlist",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 48), // Balance the layout
                ],
              ),
            ),

            // Main Playlist Card
            Container(
              width: double.infinity,
              height: 200,
              color: const Color(0xFF3A1100),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'lib/assets/chaleya.png', // This could be changed to dynamic cover art
                    width: 150,
                    height: 193,
                  ),
                  Positioned(
                    right: 15,
                    bottom: 0,
                    child: InkWell(
                      onTap: () {
                        // Play all songs starting from the first one
                        if (songs.isNotEmpty) {
                          _playSong(0);
                        }
                      },
                      child: CircleAvatar(
                        backgroundColor: Color(0xFF000000),
                        radius: 25,
                        child: const Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Loading Indicator or Song List
            if (_loading)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              )
            else if (songs.isEmpty)
              const Expanded(
                child: Center(
                  child: Text(
                    "No songs found in NFT collection.",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: songs.length,
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  itemBuilder: (context, index) {
                    final data = songs[index];
                    final metadata = data['metadata'] as Map<String, dynamic>?;

                    final songTitle = metadata?['name'] ?? 'Unknown Song';
                    final username = data['username'] ?? 'Unknown Artist';

                    String imageUrl = metadata?['image'] ?? '';
                    if (imageUrl.startsWith('ipfs://')) {
                      imageUrl = imageUrl.replaceFirst(
                          'ipfs://', 'https://ipfs.io/ipfs/');
                    }

                    return Card(
                      color: _currentPlayingIndex == index
                          ? const Color(0xFF000000)
                          : const Color(0xFF3A1100),
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 4.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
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
                                child: const Icon(Icons.music_note),
                              );
                            },
                          ),
                        ),
                        title: Text(
                          songTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          username,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        trailing: _currentPlayingIndex == index
                            ? const Icon(Icons.pause_circle_filled,
                                color: Colors.white, size: 32)
                            : const Icon(Icons.play_circle_filled,
                                color: Colors.white, size: 32),
                        onTap: () => _playSong(index),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
        floatingActionButton: (!_loading && songs.isNotEmpty)
            ? FloatingActionButton.extended(
                backgroundColor: Color(0xFF000000),
                icon: Icon(Icons.save),
                label: Text('Save Playlist'),
                onPressed: () async {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content:
                              Text('You must be logged in to save playlists.')),
                    );
                    return;
                  }
                  // Auto-generate playlist name
                  final now = DateTime.now();
                  final playlistName = 'AI Playlist - '
                      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
                      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
                  // Get song IDs
                  final songIds =
                      songs.map((doc) => doc['_id']?.toString() ?? '').toList();
                  // Save to Firestore
                  final coll = await _cosmosService.queryCosmos(
                    url: '/playlists',
                    method: 'POST',
                    body: {
                      'name': playlistName,
                      'createdBy': user.email,
                      'createdAt': DateTime.now().toIso8601String(),
                      'songs': songIds,
                    },
                  );
                  // Fetch the saved playlist data
                  final playlistData = await _cosmosService.queryCosmos(
                    url: '/playlists/${coll['_id']}',
                    method: 'GET',
                  );
                  // Show confirmation
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Playlist saved!')),
                  );
                  // Navigate to PlaylistDetail for consistent UI
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlaylistDetail(
                        playlist: {
                          'id': playlistData?['_id']?.toString() ?? '',
                          'name': playlistName,
                          'songs': songIds,
                        },
                      ),
                    ),
                  );
                },
              )
            : null,
      ),
    );
  }
}