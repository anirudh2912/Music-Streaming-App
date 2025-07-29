import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../components/premium_button_appbar.dart';
import '../providers/music_player_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../components/music_player_bar.dart';
import '../services/artist_stats_service.dart';
import 'package:websonix/providers/playlist_provider.dart';
import '../services/cosmos_rest_service.dart';
import 'package:websonix/providers/nft_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AddSongsToPlaylist extends StatefulWidget {
  final String playlistName;
  final String playlistId;
  const AddSongsToPlaylist(
      {Key? key, required this.playlistName, required this.playlistId})
      : super(key: key);

  @override
  State<AddSongsToPlaylist> createState() => _AddSongsToPlaylistState();
}

class _AddSongsToPlaylistState extends State<AddSongsToPlaylist> {
  Set<int> addedSongs = {};
  bool showTopNotification = false;
  bool playlistCreated = false;

  // Helper to get selected song IDs
  List<String> getSelectedSongIds(List<Map<String, dynamic>> allNfts) {
    return addedSongs
        .map((index) {
          final nft = allNfts[index];
          return nft['id']?.toString() ?? nft['_id']?.toString() ?? '';
        })
        .where((id) => id.isNotEmpty)
        .toList();
  }

  void _showTopNotification() {
    setState(() {
      showTopNotification = true;
      playlistCreated = true;
    });
    Future.delayed(Duration(seconds: 2), () {
      setState(() {
        showTopNotification = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final nftProvider = Provider.of<NftProvider>(context);
    final allNfts = nftProvider.nfts;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16.0, horizontal: 16),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        SizedBox(width: 8),
                        Image.asset('lib/assets/add_to_play.png',
                            height: 28, width: 28),
                        SizedBox(width: 8),
                        Text("Make Playlist",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Center(
                      child: SizedBox(
                        width: 120,
                        height: 32,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: () {},
                          child: Text("Add Playlist",
                              style:
                                  TextStyle(color: Colors.white, fontSize: 13)),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Row(
                      children: [
                        Text("Saved",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.white,
                          child: Icon(Icons.favorite, color: Colors.pink),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                            child: Text("Liked Song",
                                style: TextStyle(color: Colors.white))),
                        Radio<int>(value: 1, groupValue: 1, onChanged: (_) {}),
                      ],
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
                    child: Row(
                      children: [
                        Text("Songs",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: allNfts.length,
                      itemBuilder: (context, index) {
                        final data = allNfts[index];
                        final metadata =
                            data['metadata'] as Map<String, dynamic>?;
                        final songTitle = metadata?['name'] ?? 'Unknown Song';
                        final artist = data['username'] ?? 'Unknown Artist';
                        String imageUrl = metadata?['image'] ?? '';
                        if (imageUrl.startsWith('ipfs://')) {
                          imageUrl = imageUrl.replaceFirst(
                              'ipfs://', 'https://ipfs.io/ipfs/');
                        }
                        void openPlayback() {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SongPlaybackPage(
                                songTitle: songTitle,
                                artistName: artist,
                                albumArtPath: imageUrl.isNotEmpty
                                    ? imageUrl
                                    : 'lib/assets/starboy.png',
                              ),
                            ),
                          );
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24.0, vertical: 4),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: openPlayback,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: imageUrl.isNotEmpty
                                      ? Image.network(
                                          imageUrl,
                                          width: 40,
                                          height: 40,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                                width: 40,
                                                height: 40,
                                                color: Colors.white24);
                                          },
                                        )
                                      : Container(
                                          width: 40,
                                          height: 40,
                                          color: Colors.white24),
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: openPlayback,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(songTitle,
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold)),
                                      Text(artist,
                                          style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                              playlistCreated && addedSongs.contains(index)
                                  ? IconButton(
                                      icon: Icon(Icons.play_arrow,
                                          color: Colors.blue),
                                      onPressed: openPlayback,
                                    )
                                  : IconButton(
                                      icon: Icon(
                                        addedSongs.contains(index)
                                            ? Icons.check
                                            : Icons.add_circle_outline,
                                        color: Colors.pink,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          if (addedSongs.contains(index)) {
                                            addedSongs.remove(index);
                                          } else {
                                            addedSongs.add(index);
                                          }
                                        });
                                      },
                                    ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: SizedBox(
                      width: 200,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFEC8136),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                        onPressed: () {
                          final selectedSongIds = getSelectedSongIds(allNfts);
                          print(
                              '[PLAYLIST][SONGSELECT][DEBUG] selectedSongIds: $selectedSongIds');
                          Navigator.pop(context, selectedSongIds);
                        },
                        child:
                            Text("Done", style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showTopNotification)
              Positioned(
                top: 20,
                left: 20,
                right: 20,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset('lib/assets/Bell.png', height: 24, width: 24),
                        SizedBox(width: 12),
                        Text(
                          "Your playlist is successfully created!",
                          style: TextStyle(
                              color: Colors.black, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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
  List<Map<String, dynamic>> _songs = [];
  bool _isLoading = true;
  String? _coverImageUrl;

  Timer? _pollingTimer;
  String? _lastKnownUpdate;

  @override
  void initState() {
    super.initState();
    _initializePlaylist();
    _startPollingForUpdates();
  }

  void _startPollingForUpdates() {
    _pollingTimer = Timer.periodic(Duration(seconds: 4), (_) async {
      if (_playlistId == null) return;
      final cosmos = CosmosRestService();
      String baseUrl = cosmos.baseUrl;
      if (!baseUrl.startsWith('http')) {
        baseUrl = 'https://' +
            baseUrl.replaceAll(RegExp(r'^https?://'), '') +
            '.documents.azure.com:443/';
      }
      final url = (baseUrl.endsWith('/') ? baseUrl : baseUrl + '/') +
          'dbs/' +
          dotenv.env['COSMOSDB_DATABASE']! +
          '/colls/playlists/docs/' +
          _playlistId!;
      try {
        final doc = await cosmos.queryCosmos(
          url: url,
          method: 'GET',
        );
        final lastUpdated = doc['lastUpdated'];
        if (lastUpdated != null && lastUpdated != _lastKnownUpdate) {
          _lastKnownUpdate = lastUpdated;
          await _fetchSongs(doc['songs'] ?? []);
        }
      } catch (e) {
        print('Polling error: $e');
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializePlaylist() async {
    if (widget.playlist != null) {
      _playlistName = widget.playlist!['name'];
      _playlistId = widget.playlist!['id'];
      await _fetchSongs(widget.playlist!['songs'] ?? []);
    } else if (widget.playlistId != null) {
      final cosmos = CosmosRestService();
      // Always fetch the latest playlist from CosmosDB
      // Build the full CosmosDB URL
      String baseUrl = cosmos.baseUrl;
      if (!baseUrl.startsWith('http')) {
        baseUrl = 'https://' +
            baseUrl.replaceAll(RegExp(r'^https?://'), '') +
            '.documents.azure.com:443/';
      }
      final url = baseUrl +
          'dbs/' +
          dotenv.env['COSMOSDB_DATABASE']! +
          '/colls/playlists/docs/' +
          widget.playlistId!;
      final docSnapshot = await cosmos.queryCosmos(
        url: url,
        method: 'GET',
      );
      if (docSnapshot != null) {
        final playlistData = docSnapshot;
        _playlistName = playlistData['name'] ?? 'Playlist';
        _playlistId = widget.playlistId;
        await _fetchSongs(playlistData['songs'] ?? []);
      } else {
        debugPrint('Playlist not found');
      }
    } else {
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
        final cosmos = CosmosRestService();
        await cosmos.queryCosmos(
          url: '/playlists',
          method: 'POST',
          body: {
            'name': _playlistName,
            'createdBy': user.email,
            'createdAt': DateTime.now().toIso8601String(),
            'songs': [],
          },
        );
        // Fetch the playlist just created to get its _id
        final docs = await cosmos.queryCosmos(
          url:
              '/playlists?name=${Uri.encodeComponent(_playlistName)}&createdBy=${Uri.encodeComponent(user.email!)}',
          method: 'GET',
        );
        final doc = (docs is List && docs.isNotEmpty) ? docs.first : null;
        setState(() {
          _playlistId = doc != null ? doc['_id']?.toString() : null;
        });
      } catch (e) {
        print("Error creating playlist: $e");
      }
    }
  }

  Future<void> _fetchSongs(List<dynamic> songIds) async {
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    List<Map<String, dynamic>> allNfts = nftProvider.nfts;
    List<Map<String, dynamic>> fetchedSongs = [];
    for (var id in songIds) {
      final nft = allNfts.firstWhere(
        (n) =>
            n['id']?.toString() == id.toString() ||
            n['_id']?.toString() == id.toString(),
        orElse: () => {},
      );
      if (nft.isNotEmpty) {
        fetchedSongs.add(Map<String, dynamic>.from(nft));
      }
    }
    setState(() {
      _songs = fetchedSongs;
      // Set cover image from first song if available
      if (_songs.isNotEmpty) {
        final metadata = _songs.first['metadata'] as Map<String, dynamic>?;
        String? imageUrl = metadata?['image'];
        if (imageUrl != null && imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }
        _coverImageUrl = imageUrl ?? '';
      } else {
        _coverImageUrl = '';
      }
    });
  }

Future<void> _addSongToPlaylist(Map<String, dynamic> song) async {
  if (_playlistId == null) return;
  try {
    final cosmos = CosmosRestService();
    final songId = song['id']?.toString() ?? song['_id']?.toString();
    if (songId == null) {
      print('Song ID is null, cannot add to playlist');
      return;
    }
    
    // Build the full CosmosDB URL
    String baseUrl = cosmos.baseUrl;
    if (!baseUrl.startsWith('http')) {
      baseUrl = 'https://' +
          baseUrl.replaceAll(RegExp(r'^https?://'), '') +
          '.documents.azure.com:443/';
    }
    
    final url = (baseUrl.endsWith('/') ? baseUrl : baseUrl + '/') +
        'dbs/' +
        dotenv.env['COSMOSDB_DATABASE']! +
        '/colls/playlists/docs/' +
        _playlistId!;
        
    // Set partition key in headers
    final headers = {
      'x-ms-version': '2018-12-31',
      'x-ms-documentdb-partitionkey': '["' + _playlistId! + '"]',
      'Content-Type': 'application/json-patch+json'
    };
    
    print('Sending PATCH request to: $url');
    print('With partition key: ${headers['x-ms-documentdb-partitionkey']}');
    
    // First, try to get the current document to check if lastUpdated exists
    try {
      final currentDoc = await cosmos.queryCosmos(
        url: url,
        method: 'GET',
        extraHeaders: headers,
      );
      
      final bool hasLastUpdated = currentDoc != null && currentDoc['lastUpdated'] != null;
      
      // Prepare the patch operations
      final List<Map<String, dynamic>> patchOperations = [
        {
          'op': 'add',
          'path': '/songs/-',
          'value': songId
        }
      ];
      
      // Only update lastUpdated if it exists, otherwise add it
      patchOperations.add({
        'op': hasLastUpdated ? 'replace' : 'add',
        'path': '/lastUpdated',
        'value': DateTime.now().toIso8601String()
      });
      
      // Send the PATCH request
// In the _addSongToPlaylist method, after successful PATCH request:
final response = await cosmos.queryCosmos(
  url: url,
  method: 'PATCH',
  body: patchOperations,
  extraHeaders: headers,
);

print('PATCH response: $response');

// Update local state immediately
if (mounted) {
  final playlistProvider = Provider.of<PlaylistProvider>(context, listen: false);
  final currentPlaylist = playlistProvider.playlists.firstWhere(
    (p) => p['id'] == _playlistId,
    orElse: () => <String, dynamic>{},
  );
  
  if (currentPlaylist != null) {
    final updatedSongs = List<dynamic>.from(currentPlaylist['songs'] ?? [])..add(songId);
    playlistProvider.updatePlaylistLocally(_playlistId!, updatedSongs);
  }
}

// Refresh the songs list
await _fetchSongs([..._songs.map((s) => s['id']?.toString() ?? s['_id']?.toString()), songId]);
      
    } catch (e) {
      print("Error in PATCH request: $e");
      // Fallback to PUT if PATCH fails
      await _addSongToPlaylistFallback(song);
    }
  } catch (e) {
    print("Error adding song to playlist: $e");
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error adding song to playlist: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

  // Fallback method using PUT with full document
  Future<void> _addSongToPlaylistFallback(Map<String, dynamic> song) async {
    if (_playlistId == null) return;
    try {
      final cosmos = CosmosRestService();
      final songId = song['id'] ?? song['_id']?.toString();
      if (songId == null) {
        print('Song ID is null, cannot add to playlist (fallback)');
        return;
      }
      String baseUrl = cosmos.baseUrl;
      if (!baseUrl.startsWith('http')) {
        baseUrl = 'https://' +
            baseUrl.replaceAll(RegExp(r'^https?://'), '') +
            '.documents.azure.com:443/';
      }
final url = (baseUrl.endsWith('/') ? baseUrl : baseUrl + '/') +
          'dbs/' +
          dotenv.env['COSMOSDB_DATABASE']! +
          '/colls/playlists/docs/' +
          _playlistId!;
      // Fetch the full document
      final docSnapshot = await cosmos.queryCosmos(
        url: url,
        method: 'GET',
      );
      if (docSnapshot == null) {
        print('Playlist not found for id: ${_playlistId} (fallback)');
        return;
      }
      List<dynamic> currentSongs = List.from(docSnapshot['songs'] ?? []);
      if (!currentSongs.contains(songId)) {
        currentSongs.add(songId);
        docSnapshot['songs'] = currentSongs;
        final response = await cosmos.queryCosmos(
          url: url,
          method: 'PATCH',
          body: [
            {"op": "add", "path": "/songs/-", "value": songId},
            {"op": "replace", "path": "/lastUpdated", "value": DateTime.now().toIso8601String()}
          ] as dynamic,
        );
        print('PUT fallback response: $response');
        await _fetchSongs(currentSongs);
      } else {
        print('Song already in playlist or songId is null. (fallback)');
      }
    } catch (e) {
      print("Error in fallback PUT for adding song to playlist: $e");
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
        final data = _songs.first;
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
                'lib/assets/logo_white bg 1.png',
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
                              final data = _songs.first;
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
                                songId: _songs.first['_id'],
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
                                    final data = _songs.first;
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
                                      songId: _songs.first['_id'],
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
                                child: FutureBuilder<Map<String, dynamic>?>(
                                  future:
                                      FirebaseAuth.instance.currentUser != null
                                          ? _fetchUserById(FirebaseAuth
                                              .instance.currentUser!.uid)
                                          : null,
                                  builder: (context, snapshot) {
                                    String initial = 'A';
                                    if (snapshot.hasData &&
                                        snapshot.data != null) {
                                      final userData = snapshot.data!;
                                      final username =
                                          userData['username'] ?? '';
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
                              FutureBuilder<Map<String, dynamic>?>(
                                future: FirebaseAuth.instance.currentUser !=
                                        null
                                    ? _fetchUserById(
                                        FirebaseAuth.instance.currentUser!.uid)
                                    : null,
                                builder: (context, snapshot) {
                                  String username = 'User';
                                  if (snapshot.hasData &&
                                      snapshot.data != null) {
                                    final userData = snapshot.data!;
                                    username = userData['username'] ??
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
                            onTap: () {
                              // Display a song browser or search screen
                              _showSongBrowser(context);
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
                                  final data = _songs[index];
                                  final metadata =
                                      data['metadata'] as Map<String, dynamic>?;
                                  final songTitle =
                                      metadata?['name'] ?? 'Unknown Song';
                                  final username =
                                      data['username'] ?? 'Unknown Artist';
                                  final musicFileUrl =
                                      data['musicFileUrl'] ?? '';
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
                                        Provider.of<MusicPlayerProvider>(
                                                context,
                                                listen: false)
                                            .playSong(
                                          songTitle,
                                          username,
                                          imageUrl,
                                          musicFileUrl,
                                          songId: data['id'] ??
                                              data['_id']?.toString(),
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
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
  void _showSongBrowser(BuildContext context) async {
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    final allNfts = nftProvider.nfts;
    final playlistSongIds =
        (_playlistId != null) ? (widget.playlist?['songs'] ?? []) : [];
    final availableSongs = allNfts
        .where((nft) =>
            !playlistSongIds.contains(nft['id']) &&
            !playlistSongIds.contains(nft['_id']?.toString()))
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Color(0xFF251440),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Text('Add Songs to Playlist',
                    style: TextStyle(color: Colors.white, fontSize: 18)),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: availableSongs.length,
                  itemBuilder: (context, index) {
                    final nft = availableSongs[index];
                    final metadata = nft['metadata'] as Map<String, dynamic>?;
                    final songTitle = metadata?['name'] ?? 'Unknown Song';
                    final artist = nft['username'] ?? 'Unknown Artist';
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
                                width: 40,
                                height: 40,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                      width: 40,
                                      height: 40,
                                      color: Colors.white24);
                                },
                              )
                            : Container(
                                width: 40, height: 40, color: Colors.white24),
                      ),
                      title: Text(songTitle,
                          style: TextStyle(color: Colors.white)),
                      subtitle:
                          Text(artist, style: TextStyle(color: Colors.white70)),
                      trailing: IconButton(
                        icon: Icon(Icons.add, color: Colors.blue),
                        onPressed: () async {
                          await _addSongToPlaylist(nft);
                          Navigator.pop(context);
                        },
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

  // Helper to fetch a user by id
  Future<Map<String, dynamic>?> _fetchUserById(String userId) async {
    final cosmos = CosmosRestService();
    final doc = await cosmos.queryCosmos(
      url: '/users/$userId',
      method: 'GET',
    );
    return doc != null ? Map<String, dynamic>.from(doc) : null;
  }
}

class SongPlaybackPage extends StatelessWidget {
  final String songTitle;
  final String artistName;
  final String albumArtPath;
  const SongPlaybackPage(
      {Key? key,
      required this.songTitle,
      required this.artistName,
      required this.albumArtPath})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget albumArtWidget;
    if (albumArtPath.startsWith('http')) {
      albumArtWidget = Image.network(
        albumArtPath,
        width: 220,
        height: 220,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset('lib/assets/starboy.png',
              width: 220, height: 220, fit: BoxFit.cover);
        },
      );
    } else {
      albumArtWidget = Image.asset(
        albumArtPath,
        width: 220,
        height: 220,
        fit: BoxFit.cover,
      );
    }
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(Icons.keyboard_arrow_down,
                          color: Colors.white, size: 32),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      'Discover Weekly',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16),
                    ),
                    Icon(Icons.more_horiz, color: Colors.white, size: 28),
                  ],
                ),
              ),
              // Album Art
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: albumArtWidget,
                ),
              ),
              // Song name, artist, add_to_play icon
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {},
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              songTitle,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22),
                            ),
                            Text(
                              artistName,
                              style:
                                  TextStyle(color: Colors.white70, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Image.asset('lib/assets/add_to_play.png',
                        height: 28, width: 28),
                  ],
                ),
              ),
              // Progress bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
                child: Slider(
                  value: 0.3,
                  onChanged: (v) {},
                  activeColor: Colors.orange,
                  inactiveColor: Colors.white24,
                ),
              ),
              // Playback controls
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(Icons.shuffle, color: Colors.white),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: Icon(Icons.skip_previous,
                          color: Colors.white, size: 36),
                      onPressed: () {},
                    ),
                    GestureDetector(
                      onTap: () {},
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        padding: EdgeInsets.all(8),
                        child:
                            Icon(Icons.play_arrow, color: Colors.blue, size: 40),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.skip_next, color: Colors.white, size: 36),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: Icon(Icons.share, color: Colors.white),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
              // Speaker image in pink box below shuffle, left-aligned
              Padding(
                padding:
                    const EdgeInsets.only(left: 24.0, top: 8.0, bottom: 24.0),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Color(0xFFEC8136),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.all(8),
                      child: Image.asset('lib/assets/Speaker.png', height: 32),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
