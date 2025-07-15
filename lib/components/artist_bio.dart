import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../pages/album.dart';
import '../providers/music_player_provider.dart';
import '../pages/artist_details.dart';
import '../components/music_player_bar.dart'; // Added import for MusicPlayerBar
import '../services/cosmos_rest_service.dart'; // Use CosmosRestService for REST API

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

  // For See more/less logic
  bool _showAllPlaylists = false;
  bool _showAllDrops = false;
  static const int _rowItemCount = 6;

  @override
  void initState() {
    super.initState();
    // Set up the future to query songs by username using CosmosRestService
    _songsFuture = _fetchSongsByUsername(widget.artistData['username']);
  }

  Future<List<Map<String, dynamic>>> _fetchSongsByUsername(
      String username) async {
    final cosmos = CosmosRestService();
    final docs = await cosmos.queryCosmos(
      url: '/nfts?username=${Uri.encodeComponent(username)}',
      method: 'GET',
    );
    return List<Map<String, dynamic>>.from(docs);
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
        Row(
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
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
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
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Display top playlists
        _TopPlaylistsSection(
          artistName: widget.artistData['stageName'] ?? 'Unknown Artist',
          showAll: _showAllPlaylists,
          onToggle: () =>
              setState(() => _showAllPlaylists = !_showAllPlaylists),
        ),
        const SizedBox(height: 20),

        // Exclusive Drops Section
        Row(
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
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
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
            ),
          ],
        ),
        const SizedBox(height: 10),
        _ExclusiveDropsSection(
          showAll: _showAllDrops,
        ),
        const SizedBox(height: 20),

        // Fetch and display songs uploaded by the artist
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Songs',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              'View all',
              style: TextStyle(
                fontSize: 18,
                decoration: TextDecoration.underline,
                decorationColor: Colors.white,
                decorationThickness: 0.5,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        FutureBuilder<List<Map<String, dynamic>>>(
          future: _songsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Center(child: Text('Error fetching songs'));
            }

            final songs = snapshot.data ?? [];

            return ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final songData = songs[index];
                final metadata = songData['metadata'] as Map<String, dynamic>;

                String imageUrl = metadata['image'] ?? '';
                if (imageUrl.startsWith('ipfs://')) {
                  imageUrl =
                      imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: GestureDetector(
                    onTap: () {
                      final artistName = widget.artistData['stageName'] ??
                          widget.artistData['username'] ??
                          'Unknown Artist';
                      final songId = songData['id'] ??
                          songData['nftId'] ??
                          songData['musicFileUrl'] ??
                          'unknown_id';
                      context.read<MusicPlayerProvider>().playSong(
                            metadata['name'] ?? 'Unknown Song',
                            artistName,
                            imageUrl,
                            songData['musicFileUrl'] ?? '',
                            songId: songId,
                          );
                    },
                    child: Card(
                      // color: const Color(0xFF251440), // Remove solid color
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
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
                          title: Text(
                            metadata['name'] ?? 'Unknown Song',
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            widget.artistData['stageName'] ?? 'Unknown Artist',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          trailing: metadata['duration'] != null
                              ? Text(
                                  _formatDuration(metadata['duration']),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16),
                                )
                              : Text(
                                  "4:00", // Dummy duration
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
      ],
    );
  }
}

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
  final bool showAll;
  final VoidCallback onToggle;
  const _TopPlaylistsSection(
      {required this.artistName,
      required this.showAll,
      required this.onToggle});
  @override
  State<_TopPlaylistsSection> createState() => _TopPlaylistsSectionState();
}

class _TopPlaylistsSectionState extends State<_TopPlaylistsSection> {
  List<Map<String, dynamic>> _songs = [];
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _fetchSongs();
  }

  Future<void> _fetchSongs() async {
    setState(() {
      _loading = true;
    });
    final artistNameLower = widget.artistName.trim().toLowerCase();
    final cosmos = CosmosRestService();
    final docs = await cosmos.queryCosmos(
      url: '/nfts?artist=${Uri.encodeComponent(artistNameLower)}',
      method: 'GET',
    );
    _songs = List<Map<String, dynamic>>.from(docs).where((data) {
      final artistRoot = (data['artist'] ?? '').toString().trim().toLowerCase();
      final artistProp =
          (data['properties']?['artist'] ?? '').toString().trim().toLowerCase();
      final artistPropName = (data['properties']?['artist_name'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      return artistRoot == artistNameLower ||
          artistProp == artistNameLower ||
          artistPropName == artistNameLower;
    }).toList();
    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_songs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12.0),
        child: Text('No songs found for this artist.',
            style: TextStyle(color: Colors.white70)),
      );
    }
    final rowCount = widget.showAll ? ((_songs.length + 5) ~/ 6) : 1;
    return Column(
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
                final title = song['name'] ??
                    song['properties']?['name'] ??
                    song['metadata']?['name'] ??
                    'Song';
                final artist = song['artist'] ??
                    song['properties']?['artist'] ??
                    song['properties']?['artist_name'] ??
                    song['metadata']?['artist'] ??
                    '';
                final imageUrl = song['image'] ??
                    song['coverImage'] ??
                    song['properties']?['coverImage'] ??
                    song['metadata']?['image'] ??
                    '';
                final coverUrl = imageUrl.toString().startsWith('ipfs://')
                    ? 'https://ipfs.io/ipfs/' + imageUrl.toString().substring(7)
                    : imageUrl;
                final url = song['musicFileUrl'] ??
                    song['properties']?['Song_url'] ??
                    song['metadata']?['media_url'] ??
                    '';
                return GestureDetector(
                  onTap: () =>
                      Provider.of<MusicPlayerProvider>(context, listen: false)
                          .playSong(
                    title,
                    artist,
                    coverUrl,
                    url,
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
                          child: coverUrl.isNotEmpty
                              ? Image.network(
                                  coverUrl,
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
    );
  }
}

// Exclusive Drops Section with See more/less and two rows
class _ExclusiveDropsSection extends StatelessWidget {
  final bool showAll;
  const _ExclusiveDropsSection({required this.showAll});
  static const int _rowItemCount = 6;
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
    return Column(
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
