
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
    // Only fetch NFTs once in initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nftProvider = Provider.of<NftProvider>(context, listen: false);
      if (!nftProvider.hasLoaded && !nftProvider.isLoading) {
        nftProvider.fetchNfts();
      }
      
      // Fetch artists data
      final artistProvider = Provider.of<ArtistProvider>(context, listen: false);
      if (!artistProvider.hasLoaded && !artistProvider.isLoading) {
        artistProvider.fetchArtists();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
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
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Grid view for top items
                  GridView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 3.0,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                    ),
                    itemCount: 6,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        // Liked Songs item
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                    const LikedSongsScreen()));
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Color(0xFF000000),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.only(left: 8.0),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 45,
                                  height: 45,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.asset(
                                      "lib/assets/likedsongs.png",
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Container(
                                          color: Colors.grey[800],
                                          child: Icon(
                                            Icons.music_note,
                                            color: Colors.white,
                                            size: 25,
                                          ),
                                        );
                                      },
                                    ),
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
                                          "Liked Songs",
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
                      } else {
                        // Artist items
                        return Consumer<ArtistProvider>(
                          builder: (context, artistProvider, child) {
                            if (artistProvider.isLoading || !artistProvider.hasLoaded) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: Color(0xFF000000),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            }

                            final artists = artistProvider.allArtists
                                .where((artist) {
                                  final username = artist['username'] ?? '';
                                  final artistName = artist['artistName'] ?? artist['stageName'] ?? '';
                                  return username.isNotEmpty && 
                                         !username.toLowerCase().contains('varun') &&
                                         !username.toLowerCase().contains('padha') &&
                                         !artistName.toLowerCase().contains('varun') &&
                                         !artistName.toLowerCase().contains('padha');
                                })
                                .toList();

                            if (artists.isEmpty || index - 1 >= artists.length) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: Color(0xFF000000),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 60,
                                      height: 60,
                                      child: Container(
                                        color: Colors.grey[800],
                                        child: Icon(
                                          Icons.person,
                                          color: Colors.white,
                                          size: 30,
                                        ),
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
                                              "Artist",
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
                              );
                            }

                            final artist = artists[index - 1];
                            final username = artist['username'] ?? 'Unknown Artist';
                            final profilePic = artist['profilePicture'] ?? '';

                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ArtistDetails(
                                      artistName: username,
                                      artistImage: profilePic,
                                      artistData: artist,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Color(0xFF000000),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 60,
                                      height: 60,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(30),
                                        child: profilePic.isNotEmpty
                                            ? Image.network(
                                                profilePic,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error, stackTrace) {
                                                  return Container(
                                                    color: Colors.grey[800],
                                                    child: Icon(
                                                      Icons.person,
                                                      color: Colors.white,
                                                      size: 30,
                                                    ),
                                                  );
                                                },
                                              )
                                            : Container(
                                                color: Colors.grey[800],
                                                child: Icon(
                                                  Icons.person,
                                                  color: Colors.white,
                                                  size: 30,
                                                ),
                                              ),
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
                                              username,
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
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 20),

                  // Top songs banner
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

                  // New Releases section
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
                    child: Consumer<NftProvider>(
                      builder: (context, nftProvider, child) {
                        // Show loading indicator
                        if (nftProvider.isLoading && !nftProvider.hasLoaded) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        // Show error state
                        if (nftProvider.error != null) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.error_outline,
                                    color: Colors.red, size: 48),
                                SizedBox(height: 16),
                                Text('Error loading NFTs',
                                    style: TextStyle(color: Colors.white)),
                                SizedBox(height: 8),
                                Text('${nftProvider.error}',
                                    style: TextStyle(color: Colors.white70),
                                    textAlign: TextAlign.center),
                                SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () => nftProvider.refreshNfts(),
                                  child: Text('Retry'),
                                ),
                              ],
                            ),
                          );
                        }

                        final nfts = nftProvider.nfts;
                        print('NFTs in provider (list): ${nfts.length}');

                        if (nfts.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.music_note_outlined,
                                    color: Colors.white70, size: 64),
                                SizedBox(height: 16),
                                Text('No NFTs found',
                                    style: TextStyle(color: Colors.white70)),
                              ],
                            ),
                          );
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

                  // Horizontal music sections
                  Consumer<NftProvider>(
                    builder: (context, nftProvider, child) {
                      final nfts = nftProvider.nfts;
                      return Column(
                        children: [
                          HorizontalMusicSection(title: 'Happy', nfts: nfts),
                          HorizontalMusicSection(title: 'Party', nfts: nfts),
                          HorizontalMusicSection(title: 'Recents', nfts: nfts),
                          HorizontalMusicSection(title: 'Your Top Mixes', nfts: nfts),
                          HorizontalMusicSection(title: 'Today\'s biggest hits', nfts: nfts),
                          HorizontalMusicSection(title: 'Throwback', nfts: nfts),
                          HorizontalMusicSection(title: 'Based on recent listening', nfts: nfts),
                          HorizontalMusicSection(title: 'Recommended station', nfts: nfts),
                        ],
                      );
                    },
                  ),

                                     // Bottom banner
                   Consumer<ArtistProvider>(
                     builder: (context, artistProvider, child) {
                       final artists = artistProvider.allArtists
                           .where((artist) {
                             final username = artist['username'] ?? '';
                             final artistName = artist['artistName'] ?? artist['stageName'] ?? '';
                             return username.isNotEmpty && 
                                    !username.toLowerCase().contains('varun') &&
                                    !username.toLowerCase().contains('padha') &&
                                    !artistName.toLowerCase().contains('varun') &&
                                    !artistName.toLowerCase().contains('padha');
                           })
                           .take(3) // Show first 3 artists
                           .toList();

                       return Container(
                         width: double.infinity,
                         height: MediaQuery.of(context).size.width,
                         color: Colors.teal,
                         child: Stack(
                           children: [
                             Image.asset(
                               'lib/assets/homesinger.png',
                               fit: BoxFit.cover,
                             ),
                                                           // Artist names overlay
                              Positioned(
                                top: 20,
                                left: 20,
                                right: 20,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Featured Artists',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        shadows: [
                                          Shadow(
                                            offset: Offset(1, 1),
                                            blurRadius: 3,
                                            color: Colors.black.withOpacity(0.7),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    if (artists.isNotEmpty)
                                      ...artists.map((artist) {
                                        final username = artist['username'] ?? 'Unknown Artist';
                                        return Padding(
                                          padding: EdgeInsets.only(bottom: 4),
                                          child: Text(
                                            '• $username',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              shadows: [
                                                Shadow(
                                                  offset: Offset(1, 1),
                                                  blurRadius: 2,
                                                  color: Colors.black.withOpacity(0.7),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    if (artists.isEmpty)
                                      Text(
                                        'Loading artists...',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          shadows: [
                                            Shadow(
                                              offset: Offset(1, 1),
                                              blurRadius: 2,
                                              color: Colors.black.withOpacity(0.7),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                           ],
                         ),
                       );
                     },
                   ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _fetchArtistData(String username) async {
    try {
      final artistDataList = await _cosmosService.find('artists', {'username': username});
      if (artistDataList.isNotEmpty) {
        return artistDataList.first;
      }
      return {
        'stageName': username,
        'profilePicture': 'lib/assets/default_artist.png',
      };
    } catch (e) {
      print('Error fetching artist data: $e');
      return {
        'stageName': username,
        'profilePicture': 'lib/assets/default_artist.png',
      };
    }
  }

  Widget _buildNFTCardFromMap(Map<String, dynamic> data) {
    final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
    String nftId = data['id'] ?? data['_id']?.toString() ?? '';
    String imageUrl = metadata['image'] ?? '';
    String musicFileUrl = data['musicFileUrl'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String username = data['username'] ?? 'Unknown Artist';

    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    // Parse artist names - split by comma and trim whitespace
    List<String> artistNames = username.split(',').map((name) => name.trim()).toList();
    String firstArtistName = artistNames.isNotEmpty ? artistNames[0] : 'Unknown Artist';
    String remainingArtists = artistNames.length > 1 ? artistNames.skip(1).join(', ') : '';

    return FutureBuilder<Map<String, dynamic>>(
      future: _fetchArtistData(firstArtistName),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: 140,
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Container(
            width: 140,
            height: 200,
            child: Center(child: Text('Error loading artist')),
          );
        }

        final artistData = snapshot.data!;
        String stageName = artistData['stageName'] ?? firstArtistName;
        String profilePic = artistData['profilePicture'] ?? 'lib/assets/default_artist.png';

        return GestureDetector(
          onTap: () {
            String encodedMusicFileUrl = Uri.encodeFull(musicFileUrl);
            print('Trying to play: songName=$songName, musicFileUrl=$encodedMusicFileUrl, imageUrl=$imageUrl, songId=$nftId');
            context.read<MusicPlayerProvider>().playSong(
                  songName,
                  username, // Use full username with all artists instead of stageName
                  imageUrl,
                  encodedMusicFileUrl,
                  songId: nftId,
                );
          },
          child: Container(
            width: 140,
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFEC8136),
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
                      color: Colors.black,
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
                        child: Text.rich(
                                                        TextSpan(
                                children: [
                                  // First artist name - clickable
                                  WidgetSpan(
                                    child: GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => ArtistDetails(
                                              artistName: stageName,
                                              artistImage: profilePic,
                                              artistData: artistData,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        stageName,
                                        style: const TextStyle(
                                          color: Colors.black87,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Comma separator
                                  if (remainingArtists.isNotEmpty)
                                    TextSpan(
                                      text: ', ',
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  // Remaining artists - static text
                                  if (remainingArtists.isNotEmpty)
                                    TextSpan(
                                      text: remainingArtists,
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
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
      },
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

  Future<Map<String, dynamic>> _fetchArtistData(String username) async {
    try {
      final cosmosService = CosmosRestService();
      final artistDataList = await cosmosService.find('artists', {'username': username});
      if (artistDataList.isNotEmpty) {
        return artistDataList.first;
      }
      return {
        'stageName': username,
        'profilePicture': 'lib/assets/default_artist.png',
      };
    } catch (e) {
      print('Error fetching artist data: $e');
      return {
        'stageName': username,
        'profilePicture': 'lib/assets/default_artist.png',
      };
    }
  }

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
          const Center(child: Text('No NFTs found',
              style: TextStyle(color: Colors.white70))),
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

  Widget _buildNFTCardHorizontal(BuildContext context, Map<String, dynamic> data) {
    final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
    String nftId = data['id'] ?? data['_id']?.toString() ?? '';
    String imageUrl = metadata['image'] ?? '';
    String musicFileUrl = data['musicFileUrl'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String username = data['username'] ?? 'Unknown Artist';

    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    // Parse artist names - split by comma and trim whitespace
    List<String> artistNames = username.split(',').map((name) => name.trim()).toList();
    String firstArtistName = artistNames.isNotEmpty ? artistNames[0] : 'Unknown Artist';
    String remainingArtists = artistNames.length > 1 ? artistNames.skip(1).join(', ') : '';

    return FutureBuilder<Map<String, dynamic>>(
      future: _fetchArtistData(firstArtistName),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: 140,
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Container(
            width: 140,
            height: 200,
            child: Center(child: Text('Error loading artist',
                style: TextStyle(color: Colors.white70))),
          );
        }

        final artistData = snapshot.data!;
        String stageName = artistData['stageName'] ?? firstArtistName;
        String profilePic = artistData['profilePicture'] ?? 'lib/assets/default_artist.png';

        return GestureDetector(
          onTap: () {
            String encodedMusicFileUrl = Uri.encodeFull(musicFileUrl);
            print('Trying to play horizontal: songName=$songName, musicFileUrl=$encodedMusicFileUrl, imageUrl=$imageUrl, songId=$nftId');
            context.read<MusicPlayerProvider>().playSong(
                  songName,
                  username, // Use full username with all artists instead of stageName
                  imageUrl,
                  encodedMusicFileUrl,
                  songId: nftId,
                );
          },
          child: Container(
            width: 140,
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFEC8136),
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
                        color: Colors.grey[800],
                        child: const Icon(Icons.music_note, color: Colors.white),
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
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      Row(
                        children: [
                          // First artist name - clickable
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ArtistDetails(
                                      artistName: stageName,
                                      artistImage: profilePic,
                                      artistData: artistData,
                                    ),
                                  ),
                                );
                              },
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    // First artist name - clickable
                                    WidgetSpan(
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => ArtistDetails(
                                                artistName: stageName,
                                                artistImage: profilePic,
                                                artistData: artistData,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Text(
                                          stageName,
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Comma separator
                                    if (remainingArtists.isNotEmpty)
                                      TextSpan(
                                        text: ', ',
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 14,
                                        ),
                                      ),
                                    // Remaining artists - static text
                                    if (remainingArtists.isNotEmpty)
                                      TextSpan(
                                        text: remainingArtists,
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 14,
                                        ),
                                      ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          // Remaining artists - static text (only if there are remaining artists)
                          if (remainingArtists.isNotEmpty)
                            Expanded(
                              child: Text(
                                ', $remainingArtists',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
