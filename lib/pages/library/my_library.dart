import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:websonix/components/music_player_bar.dart';
import 'package:websonix/pages/playlist_detail.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/providers/playlist_provider.dart';
import 'package:websonix/providers/artist_provider.dart';

class MyLibrary extends StatefulWidget {
  const MyLibrary({super.key});

  @override
  State<MyLibrary> createState() => _MyLibraryState();
}

class _MyLibraryState extends State<MyLibrary> {
  int _selectedIndex = 0;
  final List<String> _tabs = ['Playlist', 'Songs', 'Artist'];

  @override
  void initState() {
    super.initState();
    // No need to fetch playlists here; will be handled in build
  }

  @override
  Widget build(BuildContext context) {
    final playlistProvider = Provider.of<PlaylistProvider>(context);
    if (!playlistProvider.hasLoaded && !playlistProvider.isLoading) {
      final user = FirebaseAuth.instance.currentUser;
      playlistProvider.fetchPlaylists(userEmail: user?.email);
    }
    return Scaffold(
      backgroundColor: const Color(0xFF140A20),
      body: SafeArea(
        child: Stack(alignment: Alignment.bottomCenter, children: [
          Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                          backgroundColor: _selectedIndex == index
                              ? Colors.pink
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                        ),
                        child: Text(
                          _tabs[index],
                          style: TextStyle(
                            color: _selectedIndex == index
                                ? Colors.white
                                : Colors.black,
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
              // Only show the player bar if a song is set and properly initialized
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
    );
  }

  Widget _buildSelectedView(List<Map<String, dynamic>> playlists) {
    switch (_selectedIndex) {
      case 0: // Playlist
        return PlaylistView(playlists: playlists);
      case 1: // Songs
        return const SongsView();
      case 2: // Artist
        return const ArtistView();
      default:
        return PlaylistView(playlists: playlists);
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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

  const PlaylistView({super.key, required this.playlists});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Recently Played'),
          _buildPlaylistGrid(2),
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

  Widget _buildPlaylistGrid(int count) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.0,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: count,
      itemBuilder: (context, index) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'lib/assets/goa.jpg',
            fit: BoxFit.cover,
          ),
        );
      },
    );
  }

  Future<String> fetchFirstSongImage(List<dynamic> songIds) async {
    if (songIds.isEmpty)
      return 'lib/assets/chaleya.png'; // Changed to match MyProfile default

    try {
      final String firstSongId = songIds.first.toString();
      final DocumentSnapshot songDoc = await FirebaseFirestore.instance
          .collection('nfts')
          .doc(firstSongId)
          .get();

      if (songDoc.exists) {
        final data = songDoc.data() as Map<String, dynamic>;
        final Map<String, dynamic>? metadata =
            data['metadata'] as Map<String, dynamic>?;
        String imageUrl = metadata?['image'] ?? 'lib/assets/chaleya.png';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }
        return imageUrl;
      }
    } catch (e) {
      print("Error fetching song image: $e");
    }

    return 'lib/assets/chaleya.png'; // Return the default image if anything fails
  }

  Widget _buildMyCollection(BuildContext context) {
    final artistProvider = Provider.of<ArtistProvider>(context, listen: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var playlist in playlists)
          ListTile(
            leading: FutureBuilder<String>(
              future: fetchFirstSongImage(playlist['songs']),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    width: 50,
                    height: 50,
                    color: Colors.grey.shade300,
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: snapshot.hasData && snapshot.data != null
                      ? Image.network(
                          snapshot.data!,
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
                        )
                      : Image.asset(
                          'lib/assets/chaleya.png',
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
                );
              },
            ),
            title: Text(
              playlist['name'],
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Builder(
              builder: (context) {
                // Show artist info for the first song in the playlist
                final firstSong = (playlist['songs'] as List).isNotEmpty
                    ? playlist['songs'][0]
                    : null;
                if (firstSong == null) {
                  return Text('Playlist | 0 songs',
                      style: const TextStyle(color: Colors.grey));
                }
                // You may want to fetch the NFT and get the username, but for now, just show song count
                return Text('Playlist | ${playlist['songs'].length} songs',
                    style: const TextStyle(color: Colors.grey));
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
