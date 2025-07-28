import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:websonix/components/music_player_bar.dart';
import 'package:websonix/pages/playlist_detail.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/providers/playlist_provider.dart';
import 'package:websonix/providers/artist_provider.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/providers/nft_provider.dart';

class MyLibrary extends StatefulWidget {
  const MyLibrary({super.key});

  @override
  State<MyLibrary> createState() => _MyLibraryState();
}

class _MyLibraryState extends State<MyLibrary> {
  int _selectedIndex = 0;
  final List<String> _tabs = ['Playlist', 'Songs', 'Artist'];
  List<Map<String, dynamic>> _recentlyPlayedSongs = [];
  bool _isLoadingRecent = true;
  Map<String, dynamic> _songCache = {};

  @override
  void initState() {
    super.initState();
    _loadRecentlyPlayedSongs();
  }

  Future<Map<String, dynamic>> _getSongDetails(String songName, {String? songId}) async {
    final cacheKey = songId ?? songName;
    if (_songCache.containsKey(cacheKey)) {
      return _songCache[cacheKey]!;
    }

    try {
      final cosmos = CosmosRestService();
      final response = await cosmos.findOne(
        'nfts',
        songId ?? songName,
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${songId ?? songName}"]'
        },
      );

      if (response != null) {
        String imageUrl = response['image']?.toString() ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }

        final songDetails = {
          'imageUrl': imageUrl,
          'artist': response['username']?.toString() ?? 'Unknown Artist',
          'name': response['name']?.toString() ?? songName,
        };

        _songCache[cacheKey] = songDetails;
        return songDetails;
      }

      return _getDefaultSongDetails(songName);
    } catch (e) {
      print('Error fetching song details: $e');
      return _getDefaultSongDetails(songName);
    }
  }

  Map<String, dynamic> _getDefaultSongDetails(String songName) {
    return {
      'imageUrl': 'assets/default_cover.png',
      'artist': 'Unknown Artist',
      'name': songName,
    };
  }

  void _loadRecentlyPlayedSongs() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      setState(() {
        _isLoadingRecent = true;
      });
      try {
        final cosmos = CosmosRestService();
        final response = await cosmos.findOne(
          'userListeningHistory',
          user.email!,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["${user.email}"]'
          },
        );
        List<Map<String, dynamic>> songs = [];
        if (response != null && response['songs'] is List) {
          songs = List<Map<String, dynamic>>.from(response['songs']);
        }
        songs.sort((a, b) {
          final at = a['timestamp'] is DateTime
              ? a['timestamp']
              : DateTime.tryParse(a['timestamp'].toString()) ?? DateTime(1970);
          final bt = b['timestamp'] is DateTime
              ? b['timestamp']
              : DateTime.tryParse(b['timestamp'].toString()) ?? DateTime(1970);
          return bt.compareTo(at);
        });
        final limitedSongs = songs.take(10).toList(); // Take up to 10 songs
        final songDetailsFutures = limitedSongs.map((song) => _getSongDetails(song['songName'], songId: song['songId']?.toString())).toList();
        final songDetailsList = await Future.wait(songDetailsFutures);
        for (int i = 0; i < limitedSongs.length; i++) {
          limitedSongs[i]['details'] = songDetailsList[i];
        }
        setState(() {
          _recentlyPlayedSongs = limitedSongs.reversed.toList(); // Reverse for right-to-left scrolling
          _isLoadingRecent = false;
        });
      } catch (e) {
        print('Error loading recently played songs: $e');
        setState(() {
          _isLoadingRecent = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlistProvider = Provider.of<PlaylistProvider>(context);
    if (!playlistProvider.hasLoaded && !playlistProvider.isLoading) {
      final user = FirebaseAuth.instance.currentUser;
      playlistProvider.fetchPlaylists(userEmail: user?.email);
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3A1100), Color(0xFF000000)],
            ),
          ),
          child: Stack(alignment: Alignment.bottomCenter, children: [
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_tabs.length, (index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _selectedIndex = index;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedIndex == index ? Color(0xFFEC8136) : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          ),
                          child: Text(
                            _tabs[index],
                            style: TextStyle(
                              color: _selectedIndex == index ? Colors.white : Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(
                  child: playlistProvider.isLoading && !playlistProvider.hasLoaded
                      ? const Center(child: CircularProgressIndicator())
                      : _buildSelectedView(playlistProvider.playlists),
                ),
              ],
            ),
            Consumer<MusicPlayerProvider>(
              builder: (context, musicPlayer, _) {
                if (musicPlayer.currentSongName != null &&
                    musicPlayer.currentUsername != null &&
                    musicPlayer.currentImageUrl != null &&
                    musicPlayer.currentMusicFileUrl != null) {
                  return MusicPlayerBar(
                    lyrics: musicPlayer.lyrics!,
                    songName: musicPlayer.currentSongName!,
                    artistName: musicPlayer.currentUsername!,
                    imageUrl: musicPlayer.currentImageUrl!,
                    musicFileUrl: musicPlayer.currentMusicFileUrl!,
                    audioPlayer: musicPlayer.audioPlayer,
                    songId: musicPlayer.currentSongId,
                    username: musicPlayer.currentUsername!,
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildSelectedView(List<Map<String, dynamic>> playlists) {
    switch (_selectedIndex) {
      case 0:
        return PlaylistView(
          playlists: playlists,
          recentlyPlayedSongs: _recentlyPlayedSongs,
          isLoadingRecent: _isLoadingRecent,
        );
      case 1:
        return const SongsView();
      case 2:
        return const ArtistView();
      default:
        return PlaylistView(
          playlists: playlists,
          recentlyPlayedSongs: _recentlyPlayedSongs,
          isLoadingRecent: _isLoadingRecent,
        );
    }
  }
}

class SongsView extends StatelessWidget {
  const SongsView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Most Played song', true),
          _buildSongList(3),
          _buildSectionHeader('Liked song', true),
          _buildSongList(3),
          _buildSectionHeader('Saved song', true),
          _buildSongList(3),
          SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool showViewAll) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (showViewAll)
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              child: const Text(
                'View all',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSongList(int count) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      itemBuilder: (context, index) {
        return ListTile(
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'lib/assets/chaleya.png',
              width: 50,
              height: 50,
              fit: BoxFit.cover,
            ),
          ),
          title: const Text(
            'Song Name',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: const Text(
            'Artist Name',
            style: TextStyle(
              color: Colors.grey,
            ),
          ),
        );
      },
    );
  }
}

class PlaylistView extends StatelessWidget {
  final List<Map<String, dynamic>> playlists;
  final List<Map<String, dynamic>> recentlyPlayedSongs;
  final bool isLoadingRecent;

  const PlaylistView({
    super.key,
    required this.playlists,
    required this.recentlyPlayedSongs,
    required this.isLoadingRecent,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Recently Played'),
          if (isLoadingRecent)
            const Center(child: CircularProgressIndicator())
          else if (recentlyPlayedSongs.isEmpty)
            const Text('No recently played songs', style: TextStyle(color: Colors.white))
          else
            SizedBox(
              height: 200, // Adjust height as needed
              child: ListView.builder(
                reverse: true, // Enables right-to-left scrolling
                scrollDirection: Axis.horizontal,
                itemCount: recentlyPlayedSongs.length,
                itemBuilder: (context, index) {
                  final song = recentlyPlayedSongs[index];
                  final details = song['details'] as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Container(
                      width: 150,
                      child: Column(
                        children: [
                          Container(
                            height: 150,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                details['imageUrl'],
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey[800],
                                    child: const Icon(Icons.music_note, color: Colors.white),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            details['name'],
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            details['artist'],
                            style: const TextStyle(color: Colors.grey, fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          _buildSectionHeader('My Collection'),
          _buildMyCollection(context),
          _buildLikedSongsSection(),
          SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String fetchFirstSongImageFromNfts(List<dynamic> songIds, List<Map<String, dynamic>> nfts) {
    if (songIds.isEmpty) return 'lib/assets/chaleya.png';
    final String firstSongId = songIds.first.toString();
    final nft = nfts.firstWhere(
      (n) => n['id'] == firstSongId || n['_id']?.toString() == firstSongId,
      orElse: () => {},
    );
    if (nft.isNotEmpty) {
      final Map<String, dynamic>? metadata = nft['metadata'] as Map<String, dynamic>?;
      String imageUrl = metadata?['image'] ?? 'lib/assets/chaleya.png';
      if (imageUrl.startsWith('ipfs://')) {
        imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
      }
      return imageUrl;
    }
    return 'lib/assets/chaleya.png';
  }

  Widget _buildMyCollection(BuildContext context) {
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    final nfts = nftProvider.nfts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var playlist in playlists)
          ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                fetchFirstSongImageFromNfts(playlist['songs'], nfts),
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Image.asset(
                    'lib/assets/chaleya.png',
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                  );
                },
              ),
            ),
            title: Text(
              playlist['name'],
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Builder(
              builder: (context) {
                final firstSongId = (playlist['songs'] as List).isNotEmpty ? playlist['songs'][0] : null;
                if (firstSongId == null) {
                  return Text('Playlist | 0 songs', style: const TextStyle(color: Colors.grey));
                }
                final nft = nfts.firstWhere(
                  (n) => n['id'] == firstSongId || n['_id']?.toString() == firstSongId.toString(),
                  orElse: () => {},
                );
                final username = nft.isNotEmpty ? (nft['username'] ?? 'Unknown Artist') : 'Unknown Artist';
                return Text('Playlist | ${playlist['songs'].length} songs • $username', style: const TextStyle(color: Colors.grey));
              },
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaylistDetail(playlist: playlist),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildLikedSongsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < 3; i++)
          ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'lib/assets/goa.jpg',
                width: 50,
                height: 50,
                fit: BoxFit.cover,
              ),
            ),
            title: const Text(
              'Liked Songs',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: const Text(
              'Playlist | 5 songs',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          ),
      ],
    );
  }
}

class ArtistView extends StatelessWidget {
  const ArtistView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Your Favorite Artist'),
          _buildArtistGrid(4),
          _buildSectionHeader('Your Super Artist'),
          _buildArtistGrid(4),
          _buildSectionHeader('Most Famous Artist'),
          _buildArtistGrid(4),
          SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildArtistGrid(int count) {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: count,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              children: [
                ClipOval(
                  child: Image.asset(
                    'lib/assets/arijit.jpg',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Arijit Singh',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
                const Text(
                  'Artist',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}