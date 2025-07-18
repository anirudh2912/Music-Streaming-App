import 'package:flutter/material.dart';
import 'package:websonix/pages/liked_songs_screen.dart';
import '../pages/artist_details.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../pages/playlist_detail.dart';
import 'package:websonix/providers/nft_provider.dart';
import 'package:websonix/providers/artist_provider.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final CosmosRestService _cosmosService = CosmosRestService();
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<NftProvider>(context, listen: false).fetchNfts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final nftProvider = Provider.of<NftProvider>(context);
    print('NFTs in provider (build): ${nftProvider.nfts.length}');
    if (nftProvider.isLoading && !nftProvider.hasLoaded) {
      nftProvider.fetchNfts();
      return const Center(child: CircularProgressIndicator());
    }
    final nfts = nftProvider.nfts;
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
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            try {
                              final userPlaylists = await _cosmosService
                                  .find('playlists', {'createdBy': user.email});
                              if (userPlaylists.isEmpty) {
                                final websonixPlaylistList =
                                    await _cosmosService.find(
                                        'playlists', {'name': 'Websonix'});
                                if (websonixPlaylistList.isNotEmpty) {
                                  final websonixPlaylist =
                                      websonixPlaylistList.first;
                                  print(
                                      'Using Websonix playlist: ${websonixPlaylist['name']} (ID: ${websonixPlaylist['id'] ?? websonixPlaylist['_id']})');
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PlaylistDetail(
                                        playlist: {
                                          'id': websonixPlaylist['id'] ??
                                              websonixPlaylist['_id'],
                                          'name': websonixPlaylist['name'] ??
                                              'Websonix Playlist',
                                          'image': 'lib/assets/chaleya.png',
                                          'songs':
                                              websonixPlaylist['songs'] ?? [],
                                        },
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                final playlist = userPlaylists.first;
                                print(
                                    'Using user playlist: ${playlist['name']} (ID: ${playlist['id'] ?? playlist['_id']})');
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PlaylistDetail(
                                      playlist: {
                                        'id': playlist['id'] ?? playlist['_id'],
                                        'name': playlist['name'],
                                        'image': 'lib/assets/chaleya.png',
                                        'songs': playlist['songs'] ?? [],
                                      },
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              print('Error loading playlist: $e');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error loading playlist: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } else {
                            print('User not logged in');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text('Please log in to view playlists'),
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
                            SizedBox(
                              width: 60,
                              height: 60,
                              child: Image.asset(
                                musicItems[index].imageAsset,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.music_note,
                                    color: Colors.white,
                                    size: 30,
                                  );
                                },
                              ),
                            ),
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
                          flex: 2,
                          child: Text(
                            'Top Songs of the week...',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          flex: 1,
                          child: Image.asset('lib/assets/dragons.png',
                              height: 200, fit: BoxFit.fitHeight),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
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
                  child: Builder(
                    builder: (context) {
                      if (nftProvider.isLoading && !nftProvider.hasLoaded) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final nfts = nftProvider.nfts;
                      print('NFTs in provider (list): ${nfts.length}');
                      if (nfts.isEmpty) {
                        return const Center(child: Text('No NFTs found'));
                      }
                      return ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: (nfts.length / 2).ceil(),
                        itemBuilder: (context, colIndex) {
                          int firstIndex = colIndex * 2;
                          int secondIndex = firstIndex + 1;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (firstIndex < nfts.length)
                                  _buildNFTCardFromMap(nfts[firstIndex]),
                                const SizedBox(height: 8),
                                if (secondIndex < nfts.length)
                                  _buildNFTCardFromMap(nfts[secondIndex]),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                SizedBox(height: 10),
                HorizontalMusicSection(title: 'Happy', nfts: nfts),
                HorizontalMusicSection(title: 'Party', nfts: nfts),
                HorizontalMusicSection(title: 'Recents', nfts: nfts),
                HorizontalMusicSection(title: 'Your Top Mixes', nfts: nfts),
                HorizontalMusicSection(
                    title: 'Today\'s biggest hits', nfts: nfts),
                HorizontalMusicSection(title: 'Throwback', nfts: nfts),
                HorizontalMusicSection(
                    title: 'Based on recent listening', nfts: nfts),
                HorizontalMusicSection(
                    title: 'Recommended station', nfts: nfts),
                Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: MediaQuery.of(context).size.width,
                      color: Colors.teal,
                      child: Image.asset(
                        'lib/assets/random_image.png',
                        fit: BoxFit.cover,
                      ),
                    ),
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
        ],
      ),
    );
  }

// Updated _buildNFTCardFromMap method in Homepage
Widget _buildNFTCardFromMap(Map<String, dynamic> data) {
  final metadata = data['metadata'] as Map<String, dynamic>;
  String nftId = data['id'] ?? data['_id']?.toString() ?? '';
  String imageUrl = metadata['image'] ?? '';
  String musicFileUrl = data['musicFileUrl'] ?? '';
  String songName = metadata['name'] ?? 'Unknown';
  String username = data['username'] ?? 'Unknown Artist';
  
  if (imageUrl.startsWith('ipfs://')) {
    imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
  }
  
  final artistProvider = Provider.of<ArtistProvider>(context, listen: false);
  final artistData = artistProvider.getArtistByUsername(username);
  final stageName = artistData?['stageName'] ?? username;
  final profilePic = artistData?['profilePicture'] ?? '';
  
  return GestureDetector(
    onTap: () {
      String encodedMusicFileUrl = Uri.encodeFull(musicFileUrl);
      print('Trying to play: songName=$songName, musicFileUrl=$encodedMusicFileUrl, imageUrl=$imageUrl, songId=$nftId');
      
      context.read<MusicPlayerProvider>().playSong(
        songName,
        stageName,
        imageUrl,
        encodedMusicFileUrl,
        songId: nftId, // Add the songId parameter here
      );
    },
    child: Container(
      width: 140,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF251440),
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
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              imageUrl,
              width: 140,
              height: 120,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: Colors.grey[800],
                width: 140,
                height: 120,
                child: const Icon(Icons.music_note, color: Colors.white),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              songName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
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
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

// Updated _buildNFTCardHorizontal method in HorizontalMusicSection
Widget _buildNFTCardHorizontal(BuildContext context, Map<String, dynamic> data) {
  final metadata = data['metadata'] as Map<String, dynamic>;
  String nftId = data['id'] ?? data['_id']?.toString() ?? '';
  String imageUrl = metadata['image'] ?? '';
  String musicFileUrl = data['musicFileUrl'] ?? '';
  String songName = metadata['name'] ?? 'Unknown';
  String username = data['username'] ?? 'Unknown Artist';
  
  if (imageUrl.startsWith('ipfs://')) {
    imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
  }
  
  // For artist info, you can use a provider or a FutureBuilder if needed
  // For now, just show the username as stageName
  String stageName = username;
  
  return GestureDetector(
    onTap: () {
      String encodedMusicFileUrl = Uri.encodeFull(musicFileUrl);
      print('Trying to play horizontal: songName=$songName, musicFileUrl=$encodedMusicFileUrl, imageUrl=$imageUrl, songId=$nftId');
      
      context.read<MusicPlayerProvider>().playSong(
        songName,
        stageName,
        imageUrl,
        encodedMusicFileUrl,
        songId: nftId, // Add the songId parameter here
      );
    },
    child: Container(
      width: 140,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF251440),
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
                Text(
                  stageName,
                  style: const TextStyle(
                    color: Color(0xFF706687),
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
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
  final List<Map<String, dynamic>> nfts;
  final int limit;

  const HorizontalMusicSection({
    super.key,
    required this.title,
    required this.nfts,
    this.limit = 10,
  });

  @override
  Widget build(BuildContext context) {
    final docs = nfts.take(limit).toList();
    if (docs.isEmpty) {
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
          const Center(child: Text('No NFTs found')),
          const SizedBox(height: 20),
        ],
      );
    }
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
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: docs.length,
            itemBuilder: (context, index) {
              return _buildNFTCardHorizontal(context, docs[index]);
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildNFTCardHorizontal(
      BuildContext context, Map<String, dynamic> data) {
    final metadata = data['metadata'] as Map<String, dynamic>;
    String nftId = data['id'] ?? data['_id']?.toString() ?? '';
    String imageUrl = metadata['image'] ?? '';
    String musicFileUrl = data['musicFileUrl'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String username = data['username'] ?? 'Unknown Artist';
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }
    // For artist info, you can use a provider or a FutureBuilder if needed
    // For now, just show the username as stageName
    String stageName = username;
    return GestureDetector(
      onTap: () {
        String encodedMusicFileUrl = Uri.encodeFull(musicFileUrl);
        context.read<MusicPlayerProvider>().playSong(
              songName,
              stageName,
              imageUrl,
              encodedMusicFileUrl,
              songId: nftId,
            );
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF251440),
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
                  Text(
                    stageName,
                    style: const TextStyle(
                      color: Color(0xFF706687),
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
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
