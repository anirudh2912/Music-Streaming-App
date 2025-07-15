import 'package:flutter/material.dart';
import 'package:websonix/components/artist_bio.dart';
import 'package:websonix/components/artist_crowdfunding.dart';
import 'package:provider/provider.dart';
import 'package:websonix/pages/buy_superfan/superfandescription.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/pages/superfanscommunityscreen/sfcsscreen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'song_announcement_card.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:audioplayers/audioplayers.dart';
import 'album.dart';
import '../components/music_player_bar.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class ArtistDetails extends StatefulWidget {
  final String artistName; // stageName for display to users
  final String artistImage;
  final Map<String, dynamic> artistData; // Contains username, stageName, etc.

  const ArtistDetails({
    Key? key,
    required this.artistName,
    required this.artistImage,
    required this.artistData,
  }) : super(key: key);

  @override
  _ArtistDetailsState createState() => _ArtistDetailsState();
}

class _ArtistDetailsState extends State<ArtistDetails> {
  int selectedIndex = 0;
  bool isSuperFan = false;
  bool isLoading = true;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _showAllSongs = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _checkSuperFanStatus();
  }

  Future<void> _checkSuperFanStatus() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userDocs =
            await _cosmosService.find('users', {'userId': user.uid});
        if (userDocs.isNotEmpty) {
          final userDoc = userDocs.first;
          final superfans = List<String>.from(userDoc['superfans'] ?? []);
          final artistId =
              widget.artistData['id'] ?? widget.artistData['username'] ?? '';
          setState(() {
            isSuperFan = superfans.contains(artistId);
            isLoading = false;
          });
        } else {
          setState(() {
            isSuperFan = false;
            isLoading = false;
          });
        }
      } else {
        setState(() {
          isSuperFan = false;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error checking SuperFan status: $e');
      setState(() {
        isSuperFan = false;
        isLoading = false;
      });
    }
  }

  void _handleSuperFanAction() async {
    if (isSuperFan) {
      // Navigate to community screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SfcsContent(
            artistId: widget.artistData['id'] ?? widget.artistData['username'],
            artistImage: widget.artistImage,
            artistName: widget.artistName,
            superFanMode: true,
          ),
        ),
      );
    } else {
      // Navigate to SuperFan description page
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SuperfandescriptionPage(
            image: widget.artistImage,
            artistName: widget.artistName,
            artistId:
                widget.artistData['id'] ?? widget.artistData['username'] ?? '',
            artistData: widget.artistData,
          ),
        ),
      );
      // Refresh SuperFan status after returning from purchase
      _checkSuperFanStatus();
    }
  }

  void _playNewSong(String musicFileUrl) {
    _audioPlayer.setSourceUrl(musicFileUrl);
    _audioPlayer.resume();
  }

  Future<List<Map<String, dynamic>>> _fetchWebSoniXSongs() async {
    final docs = await _cosmosService.find('nfts', {'artist': 'websonix'});
    return docs.map((doc) => doc).where((data) {
      final artistRoot = (data['artist'] ?? '').toString().trim().toLowerCase();
      final artistProp =
          (data['properties']?['artist'] ?? '').toString().trim().toLowerCase();
      final artistPropName = (data['properties']?['artist_name'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      return artistRoot == 'websonix' ||
          artistProp == 'websonix' ||
          artistPropName == 'websonix';
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.artistName), // Displays stageName
      ),
      body: Consumer<MusicPlayerProvider>(
        builder: (context, musicPlayer, child) {
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    left: 10.0,
                    right: 10.0,
                    top: 10.0,
                    bottom: 10.0,
                  ),
                  child: Column(
                    children: [
                      // Search bar at the top
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search',
                            hintStyle:
                                TextStyle(color: Colors.black, fontSize: 20),
                            prefixIcon: Icon(Icons.search,
                                color: Colors.black, size: 28),
                            filled: true,
                            fillColor:
                                Color.lerp(Colors.black, Colors.white, 0.25),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: EdgeInsets.symmetric(
                                vertical: 6, horizontal: 16),
                          ),
                          style: TextStyle(color: Colors.black, fontSize: 20),
                        ),
                      ),
                      // Profile section
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Larger, left-aligned profile image with margin
                          Container(
                            margin: EdgeInsets.only(
                                left: 8, right: 20, top: 8, bottom: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(67.5),
                              child: Image.network(
                                widget.artistImage,
                                width: 135,
                                height: 135,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 135,
                                    height: 135,
                                    color: Colors.grey,
                                    child: const Icon(Icons.error),
                                  );
                                },
                              ),
                            ),
                          ),
                          // Artist info and button
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Artist",
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  widget.artistName, // Displays stageName
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.verified,
                                        color: Colors.blue, size: 18),
                                    SizedBox(width: 5),
                                    Text(
                                      "Verified Artist",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 16),
                                // Smaller, rounded Join/SuperFan button
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: _handleSuperFanAction,
                                      child: _buildButton(
                                        isLoading
                                            ? "Loading..."
                                            : (isSuperFan
                                                ? "Superfan Community"
                                                : "Join"),
                                        null,
                                        isSuperfan: isSuperFan,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Add more space before the tabs
                      SizedBox(height: 32),

                      Row(
                        children: [
                          _buildTab("Bio", 0),
                          const SizedBox(width: 16),
                          _buildTab("Crowdfunding", 1),
                          const SizedBox(width: 16),
                          _buildTab("Community", 2),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (selectedIndex == 0)
                        ArtistBio(artistData: widget.artistData),
                      if (selectedIndex == 1) ArtistCrowdfunding(),
                      if (selectedIndex == 2)
                        SfcsContent(
                            artistId: widget.artistData['id'] ??
                                widget.artistData['username'],
                            superFanMode: false),
                    ],
                  ),
                ),
              ),
              if (selectedIndex == 0 &&
                  musicPlayer.currentSongName != null &&
                  musicPlayer.currentUsername != null &&
                  musicPlayer.currentImageUrl != null &&
                  musicPlayer.currentMusicFileUrl != null)
                MusicPlayerBar(
                  lyrics: musicPlayer.lyrics!,
                  songName: musicPlayer.currentSongName!,
                  artistName: musicPlayer.currentUsername!,
                  imageUrl: musicPlayer.currentImageUrl!,
                  musicFileUrl: musicPlayer.currentMusicFileUrl!,
                  audioPlayer: musicPlayer.audioPlayer,
                  songId: musicPlayer.currentSongId,
                  username: musicPlayer.currentUsername!,
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: _artistDetailsNavBar(context),
    );
  }

  Widget _artistDetailsNavBar(BuildContext context) {
    return BottomNavigationBar(
      backgroundColor: Color(0xff140A20),
      currentIndex: 0,
      onTap: (index) {
        // Navigate to the main TabsScreen with the selected index
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => TabsScreen(selectedIndex: index),
          ),
        );
      },
      items: [
        BottomNavigationBarItem(
          icon: Image.asset(
            'lib/assets/icons/home.png',
            height: 24,
            width: 24,
          ),
          activeIcon: Image.asset(
            'lib/assets/icons/home_active.png',
            height: 24,
            width: 24,
          ),
          backgroundColor: Color(0xFF140A20),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(
            Icons.search,
            color: const Color(0xFF786F8C),
          ),
          activeIcon: Icon(
            Icons.search,
          ),
          backgroundColor: Color(0xFF140A20),
          label: 'Search',
        ),
        BottomNavigationBarItem(
          icon: Image.asset(
            'lib/assets/icons/vibe.png',
            height: 24,
            width: 24,
          ),
          activeIcon: Image.asset(
            'lib/assets/icons/vibe_active.png',
            height: 24,
            width: 24,
          ),
          backgroundColor: Color(0xFF362551),
          label: 'Vibe',
        ),
        BottomNavigationBarItem(
          icon: Icon(
            Icons.library_add,
            color: const Color(0xFF786F8C),
          ),
          activeIcon: Icon(
            Icons.library_add,
          ),
          backgroundColor: Color(0xFF140A20),
          label: 'Library',
        ),
      ],
    );
  }

  Widget _buildTab(String text, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedIndex = index;
        });
      },
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white70,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          decoration: selectedIndex == index
              ? TextDecoration.underline
              : TextDecoration.none,
          decorationColor: Colors.white,
          decorationThickness: 2,
        ),
      ),
    );
  }

  Widget _buildButton(String text, IconData? icon, {bool isSuperfan = false}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: isSuperfan ? Color(0xFF443E4E) : null,
        gradient: isSuperfan
            ? null
            : LinearGradient(
                colors: [Color(0xFF36215A), Color(0xFF7447C0)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
        borderRadius: BorderRadius.circular(18),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 18),
            SizedBox(width: 6),
          ],
          Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class TopPlaylistsSection extends StatefulWidget {
  final String artistName;
  const TopPlaylistsSection({required this.artistName});
  @override
  State<TopPlaylistsSection> createState() => TopPlaylistsSectionState();
}

class TopPlaylistsSectionState extends State<TopPlaylistsSection> {
  bool _showAll = false;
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
    final docs = await _cosmosService
        .find('nfts', {'artist': widget.artistName.trim().toLowerCase()});
    final artistNameLower = widget.artistName.trim().toLowerCase();
    print('DEBUG: Searching for artist: "' + artistNameLower + '"');
    _songs = docs.map((doc) => doc).where((data) {
      final artistRoot = (data['artist'] ?? '').toString().trim().toLowerCase();
      final artistProp =
          (data['properties']?['artist'] ?? '').toString().trim().toLowerCase();
      final artistPropName = (data['properties']?['artist_name'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      print('DEBUG: Found artist fields: artist="' +
          artistRoot +
          '", properties.artist="' +
          artistProp +
          '", properties.artist_name="' +
          artistPropName +
          '"');
      return artistRoot == artistNameLower ||
          artistProp == artistNameLower ||
          artistPropName == artistNameLower;
    }).toList();
    print('DEBUG: Matched songs count: ' + _songs.length.toString());
    setState(() {
      _loading = false;
    });
  }

  void _playSong(Map<String, dynamic> song) {
    final url = song['musicFileUrl'] ?? song['properties']?['Song_url'] ?? '';
    if (url.isNotEmpty) {
      // Use the same logic as New Releases
      // You may want to use a provider or global player for actual playback
      // For now, just print or show a snackbar
      print('Playing song: $url');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Playing: ' + (song['name'] ?? 'Song'))),
      );
      // TODO: Integrate with your actual music player logic
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }
    if (_songs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Text('No songs found for this artist.',
            style: TextStyle(color: Colors.white70)),
      );
    }
    final displaySongs = _showAll ? _songs : _songs.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Top Playlists',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20)),
            if (_songs.length > 6)
              TextButton(
                onPressed: () {
                  setState(() {
                    _showAll = !_showAll;
                  });
                },
                child: Text(_showAll ? 'Show less' : 'View all',
                    style: TextStyle(color: Colors.white)),
              ),
          ],
        ),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: displaySongs.length,
            itemBuilder: (context, index) {
              final song = displaySongs[index];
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
              print(
                  'DEBUG: Displaying song: title="$title", artist="$artist", url="$url", coverUrl="$coverUrl"');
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
                  margin: EdgeInsets.only(right: 14),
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
                      SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text(
                          title,
                          style: TextStyle(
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
                          style: TextStyle(color: Colors.white70, fontSize: 12),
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
      ],
    );
  }
}
