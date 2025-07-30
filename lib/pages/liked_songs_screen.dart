import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/providers/liked_songs_provider.dart';
import 'package:websonix/providers/artist_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LikedSongsScreen extends StatelessWidget {
  const LikedSongsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final likedSongsProvider = Provider.of<LikedSongsProvider>(context);
    if (!likedSongsProvider.hasLoaded && !likedSongsProvider.isLoading) {
      likedSongsProvider.startListening();
    }
    final likedSongIds = likedSongsProvider.likedSongIds.toList();
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100),
              Color(0xFF000000),
            ],
          ),
        ),
        child: Column(
          children: [
            // Custom AppBar
            Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 10,
                bottom: 10,
                left: 16,
                right: 16,
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(
                    'Liked Songs',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: likedSongsProvider.isLoading && !likedSongsProvider.hasLoaded
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : likedSongIds.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.favorite_border,
                                size: 80,
                                color: Colors.white.withOpacity(0.5),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No liked songs yet',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Songs you like will appear here',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      : FutureBuilder<List<Map<String, dynamic>>>(
                          future: _fetchLikedSongDocs(likedSongIds),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(
                                  child:
                                      CircularProgressIndicator(color: Colors.white));
                            }
                            if (snapshot.hasError || !snapshot.hasData) {
                              print('Error loading liked songs: \\${snapshot.error}');
                              return Center(
                                  child: Text(
                                    'Error loading liked songs: \\${snapshot.error ?? 'Unknown error'}',
                                    style: TextStyle(color: Colors.white),
                                  ));
                            }
                            final docs = snapshot.data!;
                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                return _buildSongListTile(context, docs[index]);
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

  Future<List<Map<String, dynamic>>> _fetchLikedSongDocs(
      List<String> songIds) async {
    if (songIds.isEmpty) return [];
    final cosmosService = CosmosRestService();
    // CosmosDB SQL IN clause for id and _id
    final inClause =
        songIds.map((id) => "'${id.replaceAll("'", "''")}'").join(', ');
    final sql =
        "SELECT * FROM c WHERE c.id IN ($inClause) OR c._id IN ($inClause)";
    final url = '${cosmosService.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/nfts/docs';
final docs = await cosmosService.queryCosmos(
  url: url,
  method: 'POST',
  body: {'query': sql, 'parameters': []},
);
    return (docs['Documents'] ?? docs['documents'] ?? [])
        .cast<Map<String, dynamic>>();
  }

  Widget _buildSongListTile(BuildContext context, Map<String, dynamic> data) {
    final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
    final songId = data['_id'] ?? '';
    String imageUrl = metadata['image'] ?? data['image'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String username = data['username'] ?? 'Unknown Artist';
    String musicFileUrl = data['musicFileUrl'] ?? '';

    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    final artistProvider = Provider.of<ArtistProvider>(context, listen: false);
    final artistData = artistProvider.getArtistByUsername(username);
    final stageName = artistData?['stageName'] ?? username;
    final profilePic = artistData?['profilePicture'] ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF000000),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            imageUrl,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: 56,
                height: 56,
                color: Colors.grey.shade800,
                child: const Icon(Icons.music_note, color: Colors.white),
              );
            },
          ),
        ),
        title: Text(
          songName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Row(
          children: [
            if (profilePic.isNotEmpty)
              CircleAvatar(
                backgroundImage: NetworkImage(profilePic),
                radius: 10,
              ),
            if (profilePic.isNotEmpty) SizedBox(width: 6),
            Expanded(
              child: Text(
                stageName,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        trailing: LikeButton(
          songId: songId,
        ),
        onTap: () {
          context.read<MusicPlayerProvider>().playSong(
                songName,
                stageName,
                imageUrl,
                musicFileUrl,
              );
        },
      ),
    );
  }
}

class LikeButton extends StatefulWidget {
  final String songId;

  const LikeButton({
    super.key,
    required this.songId,
  });

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton> {
  bool _isLiked = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final likedSongsProvider =
        Provider.of<LikedSongsProvider>(context, listen: false);
    _isLiked = likedSongsProvider.isSongLiked(widget.songId);
  }

  @override
  Widget build(BuildContext context) {
    final likedSongsProvider = Provider.of<LikedSongsProvider>(context);
    _isLiked = likedSongsProvider.isSongLiked(widget.songId);
    return IconButton(
      icon: _isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(
              _isLiked ? Icons.favorite : Icons.favorite_border,
              color: _isLiked ? Colors.red : Colors.white,
            ),
      onPressed: _isLoading
          ? null
          : () async {
              setState(() {
                _isLoading = true;
              });
              try {
                await likedSongsProvider.toggleLike(widget.songId);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error updating like status: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              } finally {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                  });
                }
              }
            },
    );
  }
}
