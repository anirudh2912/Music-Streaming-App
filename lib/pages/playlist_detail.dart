import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../components/premium_button_appbar.dart';
import '../providers/music_player_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../components/music_player_bar.dart';
import '../services/artist_stats_service.dart';

class PlaylistDetail extends StatefulWidget {
  final String? playlistName; // For newly created playlists
  final String? playlistId; //For deep linking
  final Map<String, dynamic>? playlist; // For existing playlists

  const PlaylistDetail({
    Key? key,
    this.playlistName,
    this.playlist,
    this.playlistId,
  })  : assert(playlistName != null || playlist != null || playlistId != null),
        super(key: key);

  @override
  State<PlaylistDetail> createState() => _PlaylistDetailState();
}

class _PlaylistDetailState extends State<PlaylistDetail> {
  late String _playlistName;
  String? _playlistId;
  List<DocumentSnapshot> _songs = [];
  bool _isLoading = true;
  String? _coverImageUrl;

  @override
  void initState() {
    super.initState();
    _initializePlaylist();
  }

  Future<void> _initializePlaylist() async {
    // Determine if we're working with a new or existing playlist
    if (widget.playlist != null) {
      // Existing playlist from library
      _playlistName = widget.playlist!['name'];
      _playlistId = widget.playlist!['id'];
      await _fetchSongs(widget.playlist!['songs'] ?? []);
    } else if (widget.playlistId != null) {
      // Case 2: Only playlistId is passed (deep link)
      final docSnapshot = await FirebaseFirestore.instance
          .collection('playlists')
          .doc(widget.playlistId)
          .get();

      if (docSnapshot.exists) {
        final playlistData = docSnapshot.data();
        _playlistName = playlistData?['name'] ?? 'Playlist';
        _playlistId = widget.playlistId;
        await _fetchSongs(playlistData?['songs'] ?? []);
      } else {
        debugPrint('Playlist not found');
      }
    } else {
      // New playlist from CreatePlaylist
      _playlistName = widget.playlistName!;
      await _createNewPlaylist();
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _createNewPlaylist() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        // Create a new playlist document
        final docRef =
            await FirebaseFirestore.instance.collection('playlists').add({
          'name': _playlistName,
          'createdBy': user.email,
          'createdAt': FieldValue.serverTimestamp(),
          'songs': [], // Empty songs array initially
        });

        setState(() {
          _playlistId = docRef.id;
        });
      } catch (e) {
        print("Error creating playlist: $e");
        // Consider showing a snackbar here
      }
    }
  }

  Future<void> _fetchSongs(List<dynamic> songIds) async {
    if (songIds.isEmpty) {
      setState(() {
        _songs = [];
        _isLoading = false;
      });
      return;
    }

    try {
      List<DocumentSnapshot> allDocs = [];

      // Firebase 'whereIn' supports a max of 10 items, so we batch requests
      for (int i = 0; i < songIds.length; i += 10) {
        final batchIds = songIds.sublist(
            i, i + 10 > songIds.length ? songIds.length : i + 10);
        final querySnapshot = await FirebaseFirestore.instance
            .collection('nfts')
            .where(FieldPath.documentId,
                whereIn: batchIds.map((id) => id.toString()).toList())
            .get();

        allDocs.addAll(querySnapshot.docs);
      }

      // Set cover image if we have songs
      if (allDocs.isNotEmpty) {
        final firstSongData = allDocs.first.data() as Map<String, dynamic>;
        final metadata = firstSongData['metadata'] as Map<String, dynamic>?;

        String imageUrl = metadata?['image'] ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }

        setState(() {
          _coverImageUrl = imageUrl;
        });
      }

      setState(() {
        _songs = allDocs;
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching songs: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _addSongToPlaylist(Map<String, dynamic> song) async {
    if (_playlistId == null) return;

    try {
      // Get current playlist
      final docSnapshot = await FirebaseFirestore.instance
          .collection('playlists')
          .doc(_playlistId)
          .get();

      if (!docSnapshot.exists) return;

      List<dynamic> currentSongs = docSnapshot.data()?['songs'] ?? [];

      // Add song ID if not already in the playlist
      if (!currentSongs.contains(song['id'])) {
        currentSongs.add(song['id']);

        // Update playlist document
        await FirebaseFirestore.instance
            .collection('playlists')
            .doc(_playlistId)
            .update({'songs': currentSongs});

        // Refresh song list
        await _fetchSongs(currentSongs);
      }
    } catch (e) {
      print("Error adding song to playlist: $e");
    }
  }

  void _sharePlaylistLink() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Error: You need to be logged in to share your profile')),
        );
        return;
      }

      // Get playlist information (assuming you have playlistId and playlistName)
      final String playlistId =
          widget.playlistId ?? ''; // Use null-aware operator
      final String playlistName =
          widget.playlistName ?? 'Playlist'; // Provide default value

      // Create deep link URL with the playlist ID
      final deepLink = 'websonix://playlist?id=$playlistId';
      final webLink = 'https://websonix.world/playlist?id=$playlistId';

      // Share the link
      final String message =
          'Check out this playlist "$playlistName" on WebSoniX! $webLink';
      Share.share(message, subject: 'WebSoniX Playlist');

      // Update analytics for share (using the artist of the first song if available)
      if (_songs.isNotEmpty) {
        final data = _songs.first.data() as Map<String, dynamic>;
        final username = data['username'] ?? 'Unknown Artist';
        if (username.isNotEmpty) {
          final artistStatsService = ArtistStatsService();
          artistStatsService.updateAnalytics(username, 'shares', delta: 1);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing playlist: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 150,
        toolbarHeight: 70,
        backgroundColor: Color(0xFF140A20),
        leading: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
          child: Row(
            children: [
              Image.asset(
                'lib/assets/logo.png',
                fit: BoxFit.fitHeight,
                // height: 30,
              ),
              Image.asset(
                'lib/assets/websonix.png',
                fit: BoxFit.contain,
                height: 14,
              ),
            ],
          ),
        ),
        actions: [
          PremiumButton(),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(
              Icons.person,
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Column(
                      children: [
                        // Search Bar
                        TextField(
                          decoration: InputDecoration(
                            hintText: "Search here",
                            hintStyle: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                            prefixIcon: Icon(Icons.search, color: Colors.white),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide:
                                  BorderSide(color: Colors.white, width: 1.5),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide:
                                  BorderSide(color: Colors.white, width: 1.5),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                                vertical: 15, horizontal: 20),
                          ),
                          style: TextStyle(color: Colors.white),
                          cursorColor: Colors.white,
                        ),
                        Divider(color: Colors.transparent),

                        // Cover Image
                        GestureDetector(
                          onTap: () {
                            // Play first song if available
                            if (_songs.isNotEmpty) {
                              final data =
                                  _songs.first.data() as Map<String, dynamic>;
                              final metadata =
                                  data['metadata'] as Map<String, dynamic>?;

                              final songTitle =
                                  metadata?['name'] ?? 'Unknown Song';
                              final username =
                                  data['username'] ?? 'Unknown Artist';
                              final musicFileUrl = data['musicFileUrl'] ?? '';

                              String imageUrl = _coverImageUrl ?? '';

                              Provider.of<MusicPlayerProvider>(context,
                                      listen: false)
                                  .playSong(
                                songTitle,
                                username,
                                imageUrl,
                                musicFileUrl,
                                songId: _songs.first.id,
                              );
                            }
                          },
                          child: Container(
                            height: 250,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.blueAccent,
                                    blurRadius: 10,
                                  ),
                                ]),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(30),
                              child: _coverImageUrl != null &&
                                      _coverImageUrl!.isNotEmpty
                                  ? Image.network(
                                      _coverImageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return Image.asset(
                                            'lib/assets/tame.jpg',
                                            fit: BoxFit.cover);
                                      },
                                    )
                                  : Image.asset('lib/assets/tame.jpg',
                                      fit: BoxFit.cover),
                            ),
                          ),
                        ),

                        SizedBox(height: 20),

                        // Playback Controls
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: Icon(Icons.skip_previous,
                                  color: Colors.white, size: 40),
                              onPressed: () {
                                // Handle previous action
                              },
                            ),
                            SizedBox(width: 20),
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: Icon(Icons.play_arrow,
                                    color: Colors.blue, size: 50),
                                onPressed: () {
                                  // Play first song if available
                                  if (_songs.isNotEmpty) {
                                    final data = _songs.first.data()
                                        as Map<String, dynamic>;
                                    final metadata = data['metadata']
                                        as Map<String, dynamic>?;

                                    final songTitle =
                                        metadata?['name'] ?? 'Unknown Song';
                                    final username =
                                        data['username'] ?? 'Unknown Artist';
                                    final musicFileUrl =
                                        data['musicFileUrl'] ?? '';

                                    String imageUrl = _coverImageUrl ?? '';

                                    Provider.of<MusicPlayerProvider>(context,
                                            listen: false)
                                        .playSong(
                                      songTitle,
                                      username,
                                      imageUrl,
                                      musicFileUrl,
                                      songId: _songs.first.id,
                                    );
                                  }
                                },
                              ),
                            ),
                            SizedBox(width: 20),
                            IconButton(
                              icon: Icon(Icons.skip_next,
                                  color: Colors.white, size: 40),
                              onPressed: () {
                                // Handle next action
                              },
                            ),
                          ],
                        ),

                        // Username row
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.blue,
                                child: FutureBuilder<DocumentSnapshot>(
                                  future:
                                      FirebaseAuth.instance.currentUser != null
                                          ? FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(FirebaseAuth
                                                  .instance.currentUser!.uid)
                                              .get()
                                          : null,
                                  builder: (context, snapshot) {
                                    String initial = 'A';
                                    if (snapshot.hasData &&
                                        snapshot.data != null) {
                                      final userData = snapshot.data!.data()
                                          as Map<String, dynamic>?;
                                      final username =
                                          userData?['username'] ?? '';
                                      initial = username.isNotEmpty
                                          ? username[0].toUpperCase()
                                          : 'A';
                                    }
                                    return Text(
                                      initial,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: 10),
                              FutureBuilder<DocumentSnapshot>(
                                future:
                                    FirebaseAuth.instance.currentUser != null
                                        ? FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(FirebaseAuth
                                                .instance.currentUser!.uid)
                                            .get()
                                        : null,
                                builder: (context, snapshot) {
                                  String username = 'User';
                                  if (snapshot.hasData &&
                                      snapshot.data != null) {
                                    final userData = snapshot.data!.data()
                                        as Map<String, dynamic>?;
                                    username = userData?['username'] ??
                                        FirebaseAuth.instance.currentUser
                                            ?.displayName ??
                                        'User';
                                  }
                                  return Text(
                                    username,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        // Playlist Name Header
                        Row(
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16.0),
                              child: Text(
                                _playlistName,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Spacer(),
                            IconButton(
                              icon: Icon(
                                Icons.share,
                                color: Colors.white,
                              ),
                              onPressed: () => _sharePlaylistLink(),
                            )
                          ],
                        ),
                        Row(
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16.0),
                              child: Text(
                                'Public',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10),

                        // Add a song button
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: GestureDetector(
                            onTap: () async {
                              // Display a song browser or search screen
                              final songs = await _showSongBrowser(context);
                              if (songs != null && songs.isNotEmpty) {
                                await _addSongToPlaylist(songs.first);
                              }
                            },
                            child: Row(
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[800],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.add,
                                      color: Colors.white, size: 30),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Add a song',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 20),

                        // Songs List
                        _songs.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Center(
                                  child: Text(
                                    'No songs in this playlist yet. Add some songs!',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 16),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                itemCount: _songs.length,
                                itemBuilder: (context, index) {
                                  final data = _songs[index].data()
                                      as Map<String, dynamic>;
                                  final metadata =
                                      data['metadata'] as Map<String, dynamic>?;

                                  // Extract song details
                                  final songTitle =
                                      metadata?['name'] ?? 'Unknown Song';
                                  final username =
                                      data['username'] ?? 'Unknown Artist';
                                  final musicFileUrl =
                                      data['musicFileUrl'] ?? '';

                                  // Get image URL
                                  String imageUrl = metadata?['image'] ?? '';
                                  if (imageUrl.startsWith('ipfs://')) {
                                    imageUrl = imageUrl.replaceFirst(
                                        'ipfs://', 'https://ipfs.io/ipfs/');
                                  }

                                  return ListTile(
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: imageUrl.isNotEmpty
                                          ? Image.network(
                                              imageUrl,
                                              width: 50,
                                              height: 50,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Container(
                                                  width: 50,
                                                  height: 50,
                                                  color: Colors.grey[800],
                                                  child: Icon(Icons.music_note,
                                                      color: Colors.white),
                                                );
                                              },
                                            )
                                          : Container(
                                              width: 50,
                                              height: 50,
                                              color: Colors.grey[800],
                                              child: Icon(Icons.music_note,
                                                  color: Colors.white),
                                            ),
                                    ),
                                    title: Text(
                                      songTitle,
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white),
                                    ),
                                    subtitle: Text(
                                      username,
                                      style: TextStyle(color: Colors.grey[400]),
                                    ),
                                    trailing: IconButton(
                                      icon: Icon(Icons.play_arrow,
                                          color: Colors.blue, size: 30),
                                      onPressed: () {
                                        // Play the song

                                        final doc = _songs[index];
                                        final generatedId = DateTime.now()
                                            .millisecondsSinceEpoch
                                            .toString();

                                        Provider.of<MusicPlayerProvider>(
                                                context,
                                                listen: false)
                                            .playSong(
                                          songTitle,
                                          username,
                                          imageUrl,
                                          musicFileUrl,
                                          songId: doc.id,
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),

                        // Suggested Songs Header (only show if we have songs in the playlist)
                        if (_songs.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 10),
                            child: Text(
                              'Suggested Songs',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),

                          // Suggested Songs from Firebase
                          FutureBuilder<QuerySnapshot>(
                            future: FirebaseFirestore.instance
                                .collection('nfts')
                                .limit(2)
                                .get(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return SizedBox(
                                    height: 100,
                                    child: Center(
                                        child: CircularProgressIndicator()));
                              }

                              final suggestedSongs = snapshot.data!.docs;

                              return Column(
                                children: List.generate(suggestedSongs.length,
                                    (index) {
                                  final data = suggestedSongs[index].data()
                                      as Map<String, dynamic>;
                                  final metadata =
                                      data['metadata'] as Map<String, dynamic>?;

                                  final songTitle =
                                      metadata?['name'] ?? 'Unknown Song';
                                  final username =
                                      data['username'] ?? 'Unknown Artist';

                                  String imageUrl = metadata?['image'] ?? '';
                                  if (imageUrl.startsWith('ipfs://')) {
                                    imageUrl = imageUrl.replaceFirst(
                                        'ipfs://', 'https://ipfs.io/ipfs/');
                                  }

                                  return ListTile(
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: imageUrl.isNotEmpty
                                          ? Image.network(
                                              imageUrl,
                                              width: 50,
                                              height: 50,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Image.asset(
                                                  'lib/assets/am.jpg',
                                                  width: 50,
                                                  height: 50,
                                                  fit: BoxFit.cover,
                                                );
                                              },
                                            )
                                          : Image.asset(
                                              'lib/assets/am.jpg',
                                              width: 50,
                                              height: 50,
                                              fit: BoxFit.cover,
                                            ),
                                    ),
                                    title: Text(
                                      songTitle,
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(
                                      username,
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                    trailing: CircleAvatar(
                                      backgroundColor: Color(0xffA28DF6),
                                      child: IconButton(
                                        icon: Icon(Icons.add,
                                            color: Colors.white),
                                        onPressed: () {
                                          // Add song to playlist
                                          _addSongToPlaylist({
                                            'id': suggestedSongs[index].id,
                                          });
                                        },
                                      ),
                                    ),
                                  );
                                }),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                // Music Player Bar positioned at the bottom
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Consumer<MusicPlayerProvider>(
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
                ),
              ],
            ),
    );
  }

  // Helper method to show song browser (simplified for this example)
  Future<List<Map<String, dynamic>>?> _showSongBrowser(
      BuildContext context) async {
    List<Map<String, dynamic>>? selectedSongs;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Add Songs",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<QuerySnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('nfts')
                      .limit(15)
                      .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                          child: Text("No songs found",
                              style: TextStyle(color: Colors.white)));
                    }

                    final songs = snapshot.data!.docs;

                    return ListView.builder(
                      itemCount: songs.length,
                      itemBuilder: (context, index) {
                        final data =
                            songs[index].data() as Map<String, dynamic>;
                        final metadata =
                            data['metadata'] as Map<String, dynamic>?;

                        final songTitle = metadata?['name'] ?? 'Unknown Song';
                        final username = data['username'] ?? 'Unknown Artist';

                        String imageUrl = metadata?['image'] ?? '';
                        if (imageUrl.startsWith('ipfs://')) {
                          imageUrl = imageUrl.replaceFirst(
                              'ipfs://', 'https://ipfs.io/ipfs/');
                        }

                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: imageUrl.isNotEmpty
                                ? Image.network(
                                    imageUrl,
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        width: 50,
                                        height: 50,
                                        color: Colors.grey[800],
                                        child: Icon(Icons.music_note,
                                            color: Colors.white),
                                      );
                                    },
                                  )
                                : Container(
                                    width: 50,
                                    height: 50,
                                    color: Colors.grey[800],
                                    child: Icon(Icons.music_note,
                                        color: Colors.white),
                                  ),
                          ),
                          title: Text(
                            songTitle,
                            style: TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            username,
                            style: TextStyle(color: Colors.grey),
                          ),
                          onTap: () {
                            // Set selected song and close
                            selectedSongs = [
                              {
                                'id': songs[index].id,
                              }
                            ];
                            Navigator.pop(context);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    return selectedSongs;
  }
}
