import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:websonix/pages/liked_songs_screen.dart';
import '../pages/artist_details.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../pages/playlist_detail.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 3.0,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: musicItems.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () async {
                        if (index == 0) {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      const LikedSongsScreen()));
                        } else {
                          // Check if user has any playlists
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            try {
                              final userPlaylists = await FirebaseFirestore.instance
                                  .collection('playlists')
                                  .where('createdBy', isEqualTo: user.email)
                                  .get();

                              if (userPlaylists.docs.isEmpty) {
                                // If user has no playlists, show the Websonix playlist
                                final websonixPlaylist = await FirebaseFirestore.instance
                                    .collection('playlists')
                                    .where('name', isEqualTo: 'Websonix')
                                    .get()
                                    .then((snapshot) => snapshot.docs.first);

                                print('Using Websonix playlist: ${websonixPlaylist['name']} (ID: ${websonixPlaylist.id})');

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PlaylistDetail(
                                      playlist: {
                                        'id': websonixPlaylist.id,
                                        'name': websonixPlaylist['name'] ?? 'Websonix Playlist',
                                        'image': 'lib/assets/chaleya.png',
                                        'songs': websonixPlaylist['songs'] ?? [],
                                      },
                                    ),
                                  ),
                                );
                              } else {
                                // User has playlists, navigate to their playlist
                                final playlist = userPlaylists.docs.first;
                                print('Using user playlist: ${playlist['name']} (ID: ${playlist.id})');

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PlaylistDetail(
                                      playlist: {
                                        'id': playlist.id,
                                        'name': playlist['name'],
                                        'image': 'lib/assets/chaleya.png',
                                        'songs': playlist['songs'] ?? [],
                                      },
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              // Show error message if something goes wrong
                              print('Error loading playlist: $e');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error loading playlist: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } else {
                            // Show message if user is not logged in
                            print('User not logged in');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Please log in to view playlists'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Color(0xFF2D1E5E),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            // Square image container on the left
                            SizedBox(
                              width: 60,
                              height: 60,
                              child: Image.asset(
                                musicItems[index].imageAsset,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  // Fallback for missing images
                                  return Icon(
                                    Icons.music_note,
                                    color: Colors.white,
                                    size: 30,
                                  );
                                },
                              ),
                            ),

                            // Text section
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      musicItems[index].title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),

                // Highlighted Section
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [Color(0xff4f4138), Color(0xff040404)]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  height: 150,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          flex: 2, // Takes 2/3rd of the available space
                          child: Text(
                            'Top Songs of the week...',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 10,
                        ),
                        Expanded(
                          flex: 1, // Takes 1/3rd of the available space
                          child: Image.asset('lib/assets/dragons.png',
                              height: 200, fit: BoxFit.fitHeight),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // New Releases Section
                const Text(
                  'New Releases',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  height: 420,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('nfts')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                            child: Text('Something went wrong'));
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data?.docs ?? [];

                      return ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: (docs.length / 2).ceil(),
                        itemBuilder: (context, colIndex) {
                          int firstIndex = colIndex * 2;
                          int secondIndex = firstIndex + 1;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (firstIndex < docs.length)
                                  _buildNFTCard(docs[firstIndex]),
                                const SizedBox(height: 8),
                                if (secondIndex < docs.length)
                                  _buildNFTCard(docs[secondIndex]),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                SizedBox(height: 10),

                // Using our new reusable component for all horizontal sections
                const HorizontalMusicSection(title: 'Happy'),

                const HorizontalMusicSection(title: 'Party'),

                const HorizontalMusicSection(title: 'Recents'),

                const HorizontalMusicSection(title: 'Your Top Mixes'),

                const HorizontalMusicSection(title: 'Today\'s biggest hits'),

                const HorizontalMusicSection(title: 'Throwback'),

                const HorizontalMusicSection(
                    title: 'Based on recent listening'),

                const HorizontalMusicSection(title: 'Recommended station'),

                Stack(
                  children: [
                    // Background color and silhouette image
                    Container(
                      width: double.infinity,
                      height: MediaQuery.of(context)
                          .size
                          .width, // Square aspect ratio
                      color: Colors.teal,
                      child: Image.asset(
                        'lib/assets/random_image.png',
                        fit: BoxFit.cover,
                      ),
                    ),

                    // ListTile for album info
                    Positioned(
                      top: 20,
                      left: 20,
                      right: 20,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.asset(
                            'lib/assets/taylor.png',
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                          ),
                        ),
                        title: Text(
                          'Bollywood Sundowner',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        subtitle: Text(
                          'Playlist WebSonix',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.black87,
                          ),
                        ),
                        trailing: Icon(
                          Icons.add_circle_outline,
                          color: Colors.black,
                          size: 32,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Music Player Bar positioned at the bottom
        ],
      ),
    );
  }

  Widget _buildNFTCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final metadata = data['metadata'] as Map<String, dynamic>;

    String nftId = doc.id;
    String imageUrl = metadata['image'] ?? '';
    String musicFileUrl = data['musicFileUrl'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String artistName = data['artist'] ?? 'Unknown Artist';

    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    return GestureDetector(
      onTap: () {
        // Update the MusicPlayerProvider with the selected song details
        context.read<MusicPlayerProvider>().playSong(
              songName,
              artistName,
              imageUrl,
              musicFileUrl,
              songId: nftId,
            );
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF251440), // Card background color
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: Image.network(
                imageUrl,
                width: 140,
                height: 140,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 140,
                    height: 140,
                    color: Colors.grey,
                    child: const Icon(Icons.error),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    songName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  GestureDetector(
                    onTap: () async {
                      try {
                        final artistName = data['artist'] ?? 'Unknown Artist';

                        // Fetch artist data from Firestore based on the artist name
                        final artistQuery = await FirebaseFirestore.instance
                            .collection('artists')
                            .where('stageName', isEqualTo: artistName)
                            .get();

                        if (artistQuery.docs.isNotEmpty) {
                          final artistData = artistQuery.docs.first.data()
                              as Map<String, dynamic>;
                          final artistImage = artistData['profilePicture'] ??
                              'default_image_url';

                          // Navigate to the artist details page
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ArtistDetails(
                                artistName:
                                    artistData['stageName'] ?? 'Unknown Artist',
                                artistImage: artistImage,
                                artistData: artistData,
                              ),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Artist not found'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('Error navigating to artist details: $e'),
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
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HorizontalMusicSection extends StatelessWidget {
  final String title;
  final String collection;
  final int limit;
  final Query? customQuery;

  const HorizontalMusicSection({
    super.key,
    required this.title,
    this.collection = 'nfts',
    this.limit = 10,
    this.customQuery,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 200,
          child: StreamBuilder<QuerySnapshot>(
            stream: customQuery != null
                ? customQuery!.snapshots()
                : FirebaseFirestore.instance
                    .collection(collection)
                    .limit(limit)
                    .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('Something went wrong'));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  return _buildNFTCardHorizontal(context, docs[index]);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildNFTCardHorizontal(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final metadata = data['metadata'] as Map<String, dynamic>;

    String imageUrl = metadata['image'] ?? '';
    String musicFileUrl = data['musicFileUrl'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String artistName = data['artist'] ?? 'Unknown Artist';

    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    return GestureDetector(
      onTap: () {
        // Update the MusicPlayerProvider with the selected song details
        context.read<MusicPlayerProvider>().playSong(
              songName,
              artistName,
              imageUrl,
              musicFileUrl,
            );
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF251440), // Card background color
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: Image.network(
                imageUrl,
                width: 140,
                height: 140,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 140,
                    height: 140,
                    color: Colors.grey,
                    child: const Icon(Icons.error),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    songName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  _buildArtistName(context, artistName, data),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtistName(
      BuildContext context, String artistName, Map<String, dynamic> data) {
    return GestureDetector(
      onTap: () async {
        try {
          // Fetch artist data from Firestore based on the artist name
          final artistQuery = await FirebaseFirestore.instance
              .collection('artists')
              .where('stageName', isEqualTo: artistName)
              .get();

          if (artistQuery.docs.isNotEmpty) {
            final artistData =
                artistQuery.docs.first.data() as Map<String, dynamic>;
            final artistImage =
                artistData['profilePicture'] ?? 'default_image_url';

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
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
    );
  }
}

// Keep the MusicItemModel class and musicItems list unchanged
class MusicItemModel {
  final String title;
  final String subtitle;
  final String imageAsset;

  MusicItemModel({
    required this.title,
    required this.subtitle,
    required this.imageAsset,
  });
}

final List<MusicItemModel> musicItems = [
  MusicItemModel(
    title: "Liked Songs",
    subtitle: "Your favorite tracks",
    imageAsset: "lib/assets/liked_songs.png",
  ),
  MusicItemModel(
    title: "Most Played Artist",
    subtitle: "Travis Scott",
    imageAsset: "lib/assets/nature.png",
  ),
  MusicItemModel(
    title: "Your Blend",
    subtitle: "Custom playlist for you",
    imageAsset: "lib/assets/nature.png",
  ),
  MusicItemModel(
    title: "Recently Played",
    subtitle: "Kendrick Lamar - N95",
    imageAsset: "lib/assets/nature.png",
  ),
  MusicItemModel(
    title: "Most Common",
    subtitle: "Your go-to playlist",
    imageAsset: "lib/assets/nature.png",
  ),
  MusicItemModel(
    title: "Discover Weekly",
    subtitle: "New music for you",
    imageAsset: "lib/assets/nature.png",
  ),
];