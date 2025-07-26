import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../pages/album.dart';
import '../providers/music_player_provider.dart';
import '../pages/artist_details.dart';
import '../components/music_player_bar.dart';
import '../services/cosmos_rest_service.dart';

class ArtistBio extends StatefulWidget {
  final Map<String, dynamic> artistData;

  const ArtistBio({
    Key? key,
    required this.artistData,
  }) : super(key: key);

  @override
  State<ArtistBio> createState() => _ArtistBioState();
}

class _ArtistBioState extends State<ArtistBio> {
  bool isExpanded = false;
  final int maxLength = 60;
  late Future<List<Map<String, dynamic>>> _songsFuture;
  
  // Add this line - declare the CosmosRestService instance
  final CosmosRestService _cosmosService = CosmosRestService();
  
  // For See more/less logic
  bool _showAllPlaylists = false;
  bool _showAllDrops = false;
  static const int _rowItemCount = 6;

  @override
  void initState() {
    super.initState();
    _songsFuture = _fetchSongsByUsername(widget.artistData['username']);
  }

  Future<List<Map<String, dynamic>>> _fetchSongsByUsername(String username) async {
    try {
      print('[SONGS][DEBUG] Fetching songs for username: $username');
      
      // Use proper Cosmos DB find method with username filter
      final allNfts = await _cosmosService.find('nfts');
      
      // Filter songs by username
      final userSongs = allNfts.where((nft) {
        final nftUsername = nft['username']?.toString().toLowerCase() ?? '';
        final nftArtist = nft['artist']?.toString().toLowerCase() ?? '';
        final nftCreator = nft['creator']?.toString().toLowerCase() ?? '';
        final targetUsername = username.toLowerCase();
        
        return nftUsername == targetUsername || 
               nftArtist == targetUsername || 
               nftCreator == targetUsername;
      }).toList();

      print('[SONGS][DEBUG] Found ${userSongs.length} songs for user $username');
      
      return userSongs;
    } catch (e) {
      print('[SONGS][ERROR] Error fetching songs: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Fetching the bio from artistData
    String bioText = widget.artistData['bio'] ?? 'No bio available';
    String displayBio = isExpanded
        ? bioText
        : (bioText.length > maxLength
            ? "${bioText.substring(0, maxLength)}..."
            : bioText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bio text with padding
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.white, fontSize: 16),
              children: [
                TextSpan(text: displayBio),
                WidgetSpan(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        isExpanded = !isExpanded;
                      });
                    },
                    child: Text(
                      isExpanded ? " Read less" : " Read more..",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Top Playlists Section Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              const Text(
                'Top Playlists',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () =>
                    setState(() => _showAllPlaylists = !_showAllPlaylists),
                child: Text(
                  _showAllPlaylists ? 'See less' : 'See more',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Display top playlists
        _TopPlaylistsSection(
          artistName: widget.artistData['stageName'] ?? widget.artistData['username'] ?? 'Unknown Artist',
          artistUsername: widget.artistData['username'] ?? '',
          showAll: _showAllPlaylists,
          onToggle: () =>
              setState(() => _showAllPlaylists = !_showAllPlaylists),
        ),
        const SizedBox(height: 20),

        // Exclusive Drops Section
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.yellow[700],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'New',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Exclusive Drops',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _showAllDrops = !_showAllDrops),
                child: Text(
                  _showAllDrops ? 'See less' : 'See more',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _ExclusiveDropsSection(
          showAll: _showAllDrops,
        ),
        const SizedBox(height: 20),

        // Fetch and display songs uploaded by the artist
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Songs',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Text(
                'View all',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white,
                  decorationThickness: 0.5,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _songsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error fetching songs: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              final songs = snapshot.data ?? [];

              if (songs.isEmpty) {
                return const Center(
                  child: Text(
                    'No songs found for this artist',
                    style: TextStyle(color: Colors.white70),
                  ),
                );
              }

              return ListView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: songs.length,
                itemBuilder: (context, index) {
                  final songData = songs[index];
                  final metadata = songData['metadata'] as Map<String, dynamic>? ?? {};

                  String imageUrl = metadata['image'] ?? songData['coverImage'] ?? songData['image'] ?? '';
                  if (imageUrl.startsWith('ipfs://')) {
                    imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                  }

                  final songName = metadata['name'] ?? songData['name'] ?? 'Unknown Song';
                  final artistName = widget.artistData['stageName'] ?? widget.artistData['username'] ?? 'Unknown Artist';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: GestureDetector(
                      onTap: () {
                        final songId = songData['id'] ?? songData['nftId'] ?? songData['musicFileUrl'] ?? 'unknown_id';
                        context.read<MusicPlayerProvider>().playSong(
                              songName,
                              artistName,
                              imageUrl,
                              songData['musicFileUrl'] ?? '',
                              songId: songId,
                            );
                      },
                      child: Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF36215A), Color(0xFF7447C0)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: imageUrl.isNotEmpty
                                  ? Image.network(
                                      imageUrl,
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Container(
                                          width: 50,
                                          height: 50,
                                          color: Colors.grey,
                                          child: const Icon(Icons.music_note, color: Colors.white),
                                        );
                                      },
                                    )
                                  : Container(
                                      width: 50,
                                      height: 50,
                                      color: Colors.grey,
                                      child: const Icon(Icons.music_note, color: Colors.white),
                                    ),
                            ),
                            title: Text(
                              songName,
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              artistName,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: Text(
                              metadata['duration'] != null
                                  ? _formatDuration(metadata['duration'])
                                  : "4:00",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
} // Add this closing brace for _ArtistBioState class

// Helper to format duration in seconds to mm:ss
String _formatDuration(dynamic duration) {
  if (duration == null) return '';
  int seconds;
  if (duration is int) {
    seconds = duration;
  } else if (duration is String) {
    seconds = int.tryParse(duration) ?? 0;
  } else {
    return '';
  }
  final minutes = seconds ~/ 60;
  final secs = seconds % 60;
  return '${minutes.toString().padLeft(1, '0')}:${secs.toString().padLeft(2, '0')}';
}

// Top Playlists Section with See more/less and two rows
class _TopPlaylistsSection extends StatefulWidget {
  final String artistName;
  final String artistUsername;
  final bool showAll;
  final VoidCallback onToggle;
  
  const _TopPlaylistsSection({
    required this.artistName,
    required this.artistUsername,
    required this.showAll,
    required this.onToggle,
  });
  
  @override
  State<_TopPlaylistsSection> createState() => _TopPlaylistsSectionState();
}

class _TopPlaylistsSectionState extends State<_TopPlaylistsSection> {
  List<Map<String, dynamic>> _songs = [];
  bool _loading = true;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _fetchSongs();
  }

  Future<void> _fetchSongs() async {
    setState(() {
      _loading = true;
    });
    
    try {
      print('[PLAYLISTS][DEBUG] Fetching songs for artist: ${widget.artistName}, username: ${widget.artistUsername}');
      
      // Use proper Cosmos DB find method
      final allNfts = await _cosmosService.find('nfts');
      
      // Filter songs by artist name or username
      final artistNameLower = widget.artistName.trim().toLowerCase();
      final artistUsernameLower = widget.artistUsername.trim().toLowerCase();
      
      _songs = allNfts.where((nft) {
        // Check multiple possible fields for artist name matching
        final artistRoot = (nft['artist'] ?? '').toString().trim().toLowerCase();
        final artistProp = (nft['properties']?['artist'] ?? '').toString().trim().toLowerCase();
        final artistPropName = (nft['properties']?['artist_name'] ?? '').toString().trim().toLowerCase();
        final username = (nft['username'] ?? '').toString().trim().toLowerCase();
        final creator = (nft['creator'] ?? '').toString().trim().toLowerCase();
        final metadataArtist = (nft['metadata']?['artist'] ?? '').toString().trim().toLowerCase();
        
        // Check if any of the artist fields match the artist name or username
        return artistRoot == artistNameLower ||
            artistProp == artistNameLower ||
            artistPropName == artistNameLower ||
            username == artistUsernameLower ||
            creator == artistUsernameLower ||
            metadataArtist == artistNameLower ||
            artistRoot == artistUsernameLower ||
            username == artistNameLower;
      }).toList();
      
      // Sort by creation date (newest first)
      _songs.sort((a, b) {
        final aTime = DateTime.tryParse(a['createdAt'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['createdAt'] ?? '') ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });
      
      print('[PLAYLISTS][DEBUG] Found ${_songs.length} songs for artist');
    } catch (e) {
      print('[PLAYLISTS][ERROR] Error fetching songs: $e');
      _songs = [];
    }
      
    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_songs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
        child: Text(
          'No songs found for this artist.',
          style: TextStyle(color: Colors.white70)
        ),
      );
    }
    
    final rowCount = widget.showAll ? ((_songs.length + 5) ~/ 6) : 1;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(rowCount, (rowIdx) {
          final start = rowIdx * 6;
          final end = (start + 6).clamp(0, _songs.length);
          final rowSongs = _songs.sublist(start, end);
          
          return Padding(
            padding: EdgeInsets.only(bottom: rowIdx < rowCount - 1 ? 10 : 0),
            child: SizedBox(
              height: 150,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: rowSongs.length,
                itemBuilder: (context, index) {
                  final song = rowSongs[index];
                  final metadata = song['metadata'] as Map<String, dynamic>? ?? {};
                  
                  final title = metadata['name'] ?? song['name'] ?? song['properties']?['name'] ?? 'Unknown Song';
                  final artist = song['artist'] ?? song['username'] ?? metadata['artist'] ?? widget.artistName;
                  
                  String imageUrl = metadata['image'] ?? song['coverImage'] ?? song['image'] ?? song['properties']?['coverImage'] ?? '';
                  if (imageUrl.startsWith('ipfs://')) {
                    imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                  }
                  
                  final musicUrl = song['musicFileUrl'] ?? song['properties']?['Song_url'] ?? '';
                  
                  return GestureDetector(
                    onTap: () =>
                        Provider.of<MusicPlayerProvider>(context, listen: false)
                            .playSong(
                      title,
                      artist,
                      imageUrl,
                      musicUrl,
                    ),
                    child: Container(
                      width: 120,
                      margin: const EdgeInsets.only(right: 14),
                      decoration: BoxDecoration(
                        color: Color(0xFF251440),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: imageUrl.isNotEmpty
                                ? Image.network(
                                    imageUrl,
                                    height: 90,
                                    width: 120,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Container(
                                      height: 90,
                                      width: 120,
                                      color: Colors.grey[800],
                                      child: Icon(Icons.music_note,
                                          color: Colors.white, size: 40),
                                    ),
                                  )
                                : Container(
                                    height: 90,
                                    width: 120,
                                    color: Colors.grey[800],
                                    child: Icon(Icons.music_note,
                                        color: Colors.white, size: 40),
                                  ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              title,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              artist,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }),
      ),
    );
  }
}

// Exclusive Drops Section with See more/less and two rows
class _ExclusiveDropsSection extends StatelessWidget {
  final bool showAll;
  const _ExclusiveDropsSection({required this.showAll});
  
  @override
  Widget build(BuildContext context) {
    // Dummy data for now
    final drops = [
      {'title': 'Chaleya', 'image': 'lib/assets/chaleya.png'},
      {'title': 'Yeh Jawaani', 'image': 'lib/assets/dragons.jpg'},
      {'title': 'Arijit Live', 'image': 'lib/assets/arijit.jpg'},
      {'title': 'Event 1', 'image': 'lib/assets/event1.png'},
      {'title': 'Event 2', 'image': 'lib/assets/event2.png'},
      {'title': 'Tame', 'image': 'lib/assets/tame.jpg'},
      {'title': 'Starboy', 'image': 'lib/assets/starboy.png'},
      {'title': 'Goa', 'image': 'lib/assets/goa.jpg'},
    ];
    
    final rowCount = showAll ? ((drops.length + 5) ~/ 6) : 1;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(rowCount, (rowIdx) {
          final start = rowIdx * 6;
          final end = (start + 6).clamp(0, drops.length);
          final rowDrops = drops.sublist(start, end);
          
          return Padding(
            padding: EdgeInsets.only(bottom: rowIdx < rowCount - 1 ? 10 : 0),
            child: SizedBox(
              height: 150,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: rowDrops
                    .map((drop) =>
                        _buildExclusiveDropCard(drop['title']!, drop['image']!))
                    .toList(),
              ),
            ),
          );
        }),
      ),
    );
  }
}

Widget _buildExclusiveDropCard(String title, String imagePath) {
  return Container(
    width: 120,
    height: 150,
    margin: const EdgeInsets.only(right: 14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.asset(
        imagePath,
        width: 120,
        height: 150,
        fit: BoxFit.cover,
      ),
    ),
  );
}
