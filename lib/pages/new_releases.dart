import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/nft_provider.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/components/music_player_bar.dart';

class NewReleasesScreen extends StatefulWidget {
  const NewReleasesScreen({Key? key}) : super(key: key);

  @override
  State<NewReleasesScreen> createState() => _NewReleasesScreenState();
}

class _NewReleasesScreenState extends State<NewReleasesScreen> {
  String selectedFilter = 'Music'; // Default selected filter

  @override
  void initState() {
    super.initState();
    // Fetch NFTs when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nftProvider = Provider.of<NftProvider>(context, listen: false);
      if (!nftProvider.hasLoaded && !nftProvider.isLoading) {
        nftProvider.fetchNfts();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 15, 9, 26), // Dark purple background
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 60,
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'New Release',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New Releases',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'The new releases from artist and shows and meetups.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          _buildFilterChip('Music'),
                          SizedBox(width: 10),
                          _buildFilterChip('Album'),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Consumer<NftProvider>(
                    builder: (context, nftProvider, child) {
                      if (nftProvider.isLoading) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: Colors.white,
                          ),
                        );
                      }

                      if (nftProvider.error != null) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error, color: Colors.white, size: 48),
                              SizedBox(height: 16),
                              Text(
                                'Error loading music',
                                style: TextStyle(color: Colors.white, fontSize: 18),
                              ),
                              SizedBox(height: 8),
                              Text(
                                nftProvider.error!,
                                style: TextStyle(color: Colors.white70, fontSize: 14),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () => nftProvider.fetchNfts(),
                                child: Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }

                      if (nftProvider.nfts.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.music_note, color: Colors.white70, size: 48),
                              SizedBox(height: 16),
                              Text(
                                'No music available',
                                style: TextStyle(color: Colors.white, fontSize: 18),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Check back later for new releases',
                                style: TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                            ],
                          ),
                        );
                      }

                      // Filter music based on selected filter
                      List<Map<String, dynamic>> filteredMusic = _getFilteredMusic(nftProvider.nfts);

                      // Show filtered music for both Music and Album tabs
                      return ListView.builder(
                        padding: EdgeInsets.only(bottom: 80), // Add padding for music player bar
                        itemCount: filteredMusic.length,
                        itemBuilder: (context, index) {
                          return _buildReleaseItem(filteredMusic[index]);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Music Player Bar at the bottom
          Consumer<MusicPlayerProvider>(
            builder: (context, musicPlayer, _) {
              if (musicPlayer.currentSongName != null &&
                  musicPlayer.currentUsername != null &&
                  musicPlayer.currentImageUrl != null &&
                  musicPlayer.currentMusicFileUrl != null) {
                return Padding(
                  padding: EdgeInsets.only(left: 0, right: 0, bottom: 0),
                  child: MusicPlayerBar(
                    lyrics: musicPlayer.lyrics ?? '',
                    songName: musicPlayer.currentSongName!,
                    artistName: musicPlayer.currentUsername!,
                    imageUrl: musicPlayer.currentImageUrl!,
                    musicFileUrl: musicPlayer.currentMusicFileUrl!,
                    audioPlayer: musicPlayer.audioPlayer,
                    songId: musicPlayer.currentSongId,
                    username: musicPlayer.currentUsername!,
                    isExclusiveDropPreview: musicPlayer.isExclusiveDropPreview,
                    onBuyBundle: null,
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredMusic(List<Map<String, dynamic>> allMusic) {
    if (selectedFilter == 'Music') {
      // Show all individual songs with musicFileUrl
      return allMusic.where((music) => 
        music['musicFileUrl'] != null && 
        music['musicFileUrl'].toString().isNotEmpty
      ).toList();
    } else if (selectedFilter == 'Album') {
      // Group songs by album name
      Map<String, List<Map<String, dynamic>>> albumGroups = {};
      
      for (var music in allMusic) {
        // Check if song has album field
        if (music['album'] != null && music['album'].toString().isNotEmpty) {
          String albumName = music['album'].toString();
          
          if (!albumGroups.containsKey(albumName)) {
            albumGroups[albumName] = [];
          }
          albumGroups[albumName]!.add(music);
        }
      }
      
      // Convert grouped data to a format that can be displayed
      List<Map<String, dynamic>> albumList = [];
      albumGroups.forEach((albumName, songs) {
        if (songs.isNotEmpty) {
          // Use the first song as the album representative
          Map<String, dynamic> albumData = Map<String, dynamic>.from(songs.first);
          albumData['albumName'] = albumName;
          albumData['songCount'] = songs.length;
          albumData['allSongs'] = songs;
          albumList.add(albumData);
        }
      });
      
      return albumList;
    }
    return [];
  }

  Widget _buildFilterChip(String label) {
    final isSelected = selectedFilter == label;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = label;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildReleaseItem(Map<String, dynamic> music) {
    final musicPlayerProvider = Provider.of<MusicPlayerProvider>(context, listen: false);
    
    if (selectedFilter == 'Album') {
      // For album view, use album information
      String albumName = music['albumName'] ?? 'Unknown Album';
      String artist = music['artist'] ?? 'Unknown Artist';
      String imageUrl = music['imageUrl'] ?? music['metadata']?['image'] ?? '';
      int songCount = music['songCount'] ?? 0;
      List<Map<String, dynamic>> allSongs = List<Map<String, dynamic>>.from(music['allSongs'] ?? []);
      
      // Handle IPFS URLs
      if (imageUrl.startsWith('ipfs://')) {
        imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
      }
      
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: DecorationImage(
                image: imageUrl.isNotEmpty 
                  ? NetworkImage(imageUrl) 
                  : const AssetImage('lib/assets/music.png') as ImageProvider,
                fit: BoxFit.cover,
              ),
            ),
          ),
          title: Text(
            albumName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                artist,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),
              Text(
                '$songCount songs',
                style: const TextStyle(
                  color: Colors.orange,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(
              Icons.play_arrow,
              color: Colors.white,
              size: 30,
            ),
            onPressed: () {
              // Show album songs when clicked
              _showAlbumSongs(allSongs, musicPlayerProvider);
            },
          ),
        ),
      );
    } else {
      // For music view, use individual song information
      String title = music['metadata']?['name'] ?? 'Unknown Title';
      String artist = music['artist'] ?? 'Unknown Artist';
      String imageUrl = music['imageUrl'] ?? music['metadata']?['image'] ?? '';
      String musicFileUrl = music['musicFileUrl'] ?? '';
      
      // Handle IPFS URLs
      if (imageUrl.startsWith('ipfs://')) {
        imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
      }
      
      // Check if this is the currently playing song
      bool isCurrentlyPlaying = musicPlayerProvider.currentMusicFileUrl == musicFileUrl && 
                               musicPlayerProvider.isPlaying;

      return Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 64,
                              height: 64,
                              color: Colors.grey.shade800,
                              child: Icon(Icons.music_note, color: Colors.white),
                            );
                          },
                        )
                      : Container(
                          width: 64,
                          height: 64,
                          color: Colors.grey.shade800,
                          child: Icon(Icons.music_note, color: Colors.white),
                        ),
                ),
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add,
                      size: 16,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'New',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                      Icon(
                        Icons.more_vert,
                        color: Colors.white60,
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2),
                  Text(
                    artist,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                if (musicFileUrl.isNotEmpty) {
                  _playMusic(music, musicPlayerProvider);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('No audio file available for this track')),
                  );
                }
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isCurrentlyPlaying ? Colors.green : Colors.pink,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCurrentlyPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  void _playMusic(Map<String, dynamic> music, MusicPlayerProvider musicPlayerProvider) {
    try {
      String musicFileUrl = music['musicFileUrl'] ?? '';
      String title = music['metadata']?['name'] ?? 'Unknown Title';
      String artist = music['artist'] ?? 'Unknown Artist';
      String imageUrl = music['imageUrl'] ?? music['metadata']?['image'] ?? '';
      String songId = music['id'] ?? '';
      
      if (imageUrl.startsWith('ipfs://')) {
        imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
      }

      // Check if this is the currently playing song
      if (musicPlayerProvider.currentMusicFileUrl == musicFileUrl) {
        // Toggle play/pause for current song
        if (musicPlayerProvider.isPlaying) {
          musicPlayerProvider.pauseSong();
        } else {
          musicPlayerProvider.resumeSong();
        }
      } else {
        // Play new song
        musicPlayerProvider.playSong(
          title,
          artist,
          imageUrl,
          musicFileUrl,
          songId: songId,
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error playing music: $e')),
      );
    }
  }

  void _showAlbumSongs(List<Map<String, dynamic>> songs, MusicPlayerProvider musicPlayerProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Album Songs',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    final song = songs[index];
                    String title = song['metadata']?['name'] ?? 'Unknown Title';
                    String artist = song['artist'] ?? 'Unknown Artist';
                    String imageUrl = song['imageUrl'] ?? song['metadata']?['image'] ?? '';
                    
                    if (imageUrl.startsWith('ipfs://')) {
                      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                    }
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey[900],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            image: DecorationImage(
                              image: imageUrl.isNotEmpty 
                                ? NetworkImage(imageUrl) 
                                : const AssetImage('lib/assets/music.png') as ImageProvider,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        title: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          artist,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        trailing: GestureDetector(
                          onTap: () => _playMusic(song, musicPlayerProvider),
                          child: Container(
                            width: 35,
                            height: 35,
                            decoration: BoxDecoration(
                              color: musicPlayerProvider.currentMusicFileUrl == song['musicFileUrl'] && 
                                     musicPlayerProvider.isPlaying
                                  ? Colors.orange
                                  : Colors.grey[800],
                              borderRadius: BorderRadius.circular(17.5),
                            ),
                            child: Icon(
                              musicPlayerProvider.currentMusicFileUrl == song['musicFileUrl'] && 
                              musicPlayerProvider.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}