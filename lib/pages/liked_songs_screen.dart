import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/services/like_song_service.dart';

class LikedSongsScreen extends StatelessWidget {
  const LikedSongsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final likeService = LikeSongService();

    return Scaffold(
      backgroundColor: const Color(0xFF1A0E2E), // Dark purple background
      appBar: AppBar(
        backgroundColor: const Color(0xFF251440),
        title: const Text(
          'Liked Songs',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: likeService.getLikedSongs(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading liked songs',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          
          if (docs.isEmpty) {
            return Center(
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
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              return _buildSongListTile(context, docs[index], likeService);
            },
          );
        },
      ),
    );
  }

  Widget _buildSongListTile(
      BuildContext context, DocumentSnapshot doc, LikeSongService likeService) {
    final data = doc.data() as Map<String, dynamic>;
    final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
    final songId = doc.id;

    String imageUrl = metadata['image'] ?? data['image'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String artistName = data['artist'] ?? 'Unknown Artist';
    String musicFileUrl = data['musicFileUrl'] ?? '';

    // Convert IPFS URLs to HTTP URLs if needed
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF251440),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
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
        subtitle: GestureDetector(
          onTap: () async {
            try {
              // Fetch artist data from Firestore based on the artist name
              final artistQuery = await FirebaseFirestore.instance
                  .collection('artists')
                  .where('stageName', isEqualTo: artistName)
                  .get();

              if (artistQuery.docs.isNotEmpty) {
                final artistData = artistQuery.docs.first.data();
                final artistImage = artistData['profilePicture'] ?? 'default_image_url';

                // Navigate to the artist details page
                Navigator.pushNamed(
                  context,
                  '/artist-details',
                  arguments: {
                    'artistName': artistData['stageName'] ?? 'Unknown Artist',
                    'artistImage': artistImage,
                    'artistData': artistData,
                  },
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Artist not found'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error navigating to artist details: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          child: Text(
            artistName,
            style: const TextStyle(
              color: Color(0xFF706687),
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: LikeButton(
          songId: songId,
          likeService: likeService,
        ),
        onTap: () {
          // Update the MusicPlayerProvider with the selected song details
          context.read<MusicPlayerProvider>().playSong(
                songName,
                artistName,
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
  final LikeSongService likeService;

  const LikeButton({
    super.key,
    required this.songId,
    required this.likeService,
  });

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton> {
  bool _isLiked = true; 
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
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
                await widget.likeService.toggleLike(widget.songId);
                // No need to update state here as the list will refresh from the stream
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