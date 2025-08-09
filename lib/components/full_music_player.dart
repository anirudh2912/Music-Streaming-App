import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import 'package:websonix/services/like_song_service.dart';
import 'package:websonix/providers/liked_songs_provider.dart';
import '../providers/music_player_provider.dart';
import '../providers/artist_provider.dart';
import '../services/cosmos_rest_service.dart';
import 'package:websonix/pages/artist_details.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class FullMusicPlayer extends StatefulWidget {
  final String songName;
  final String artistName;
  final String imageUrl;
  final String lyrics;
  final String musicFileUrl;
  final AudioPlayer audioPlayer;
  final String? songId;
  final bool isExclusiveDropPreview;
  final VoidCallback? onBuyBundle;

  const FullMusicPlayer({
    super.key,
    required this.songName,
    required this.artistName,
    required this.imageUrl,
    required this.musicFileUrl,
    required this.audioPlayer,
    this.lyrics =
        "[00:06.32]Yeah Aah\n[00:09.98]Italy Di Made Fat Cigars\n[00:12.01]Pull Up Like A Sheikh\n[00:13.41]Chauffeured Cars Tailored Suits\n[00:15.56]Lakhan De Pair\n[00:17.34]I'm Motherfuc*Ing Millionaire\n[00:19.68]Foreign Di Beats Mote Dinars\n[00:21.98]I Got Dirty Money Super Powers\n[00:24.42]Munda Aa Rare Karda Ni Care\n[00:27.38]I'm Motherfuc*Ing Millionaire\n[00:29.68]Italy Di Made Fat Cigars\n[00:32.00]Pull Up Like A Sheikh\n[00:33.38]Chauffeured Cars Tailored Suits\n[00:35.84]Lakhan De Pair\n[00:37.54]I'm Motherfuc*Ing Millionaire\n[00:39.84]Munda Top Da Brand Agg Lagi Hui Stocks Nu\n[00:44.72]Redbull Naal Glasi Khamb Lage Mere Thoughts Nu\n[00:49.32]10 Saal Ho Gaye Aaj Vi\n[00:51.29]Ohna De Zehan Ch Mein Rent Free\n[00:54.50]Pole Dance Roz Main Karaunda\n[00:55.99]Billo Unglan Te Oss Nu\n[00:59.28]Oh Chaunde Reply Munda Dinda Naiyo Shit Koi\n[01:02.12]Mere Naal Mukable Ch Hunda Naiyo Fit Koi\n[01:04.44]Oh Ajj Vi Ne Labela De Rehnde Jutte Chattde\n[01:07.06]Tan Vi Mere Zikr Bina Na Geet Hit Koi\n[01:10.89]Fan Base Mera Jivein Cult Koi\n[01:13.05]Ghodiyan Banaunde Bole Gaalt Koi\n[01:15.73]Bina Gallon Nahiyon Og Og Hundi\n[01:18.32]Neetan Naal Geetan Da Result Ohi\n[01:21.02]Only Boss Move Oche Udaars\n[01:23.32]Apni Spaceship Trip To Mars\n[01:25.58]Banda Top Brand Mehange Ne Share\n[01:28.36]Flying Kisses On From Everywhere\n[01:31.08]Italy Di Made Fat Cigars\n[01:33.36]Pull Up Like A Sheikh\n[01:34.38]Chauffeured Cars Tailored Suits\n[01:37.18]Lakhan De Pair\n[01:38.70]I'm Motherfuc*Ing Millionaire\n[01:41.20]Foreign Di Beats Mote Dinars\n[01:43.36]I Got Dirty Money Super Powers\n[01:46.02]Munda Aa Rare Karda Ni Care\n[01:48.54]I'm Motherfuc*Ing Millionaire\n[01:52.01]Life Saadi Rich Rich Notaan De Racks Man\n[01:54.84]Oh Kehndi Money Evil Check Your Facts Man\n[01:57.02]O Marde Ne Rende Chaala Jede Networth Te\n[01:59.40]Ona Annualy Methon Leke Jaande Tax Man\n[02:02.13]Alpha Te Sigma Da Munda Bollo Mail Ni\n[02:04.69]On A New Level Ik Mint Di Vi Vehl Ni\n[02:06.98]Outta Nowhere Je Jeet Koi Sit Da\n[02:09.38]Me Badeya Di Hype Nu Ha Karda Derail Ni\n[02:12.14]Only Thick Chick On Radar\n[02:14.43]Fly Kara Private Socha Toh Paar\n[02:16.69]Kon Jane Where Kinne Affair\n[02:20.01]I'm Motherfuc*Ing Millionaire\n[02:22.21]Italy Di Made Fat Cigars\n[02:24.59]Pull Up Like A Sheikh\n[02:25.66]Chauffeured Cars Tailored Suits\n[02:28.52]Lakhan De Pair\n[02:29.76]I'm Motherfuc*Ing Millionaire\n[02:32.22]Foreign Di Beats Mote Dinars\n[02:34.78]I Got Dirty Money Super Powers\n[02:37.13]Munda Aa Rare Karda Ni Care\n[02:39.76]I'm Motherfuc*Ing Millionaire\n[02:42.29]Italy Di Made Fat Cigars\n[02:44.47]Pull Up Like A Sheikh\n[02:45.77]Chauffeured Cars Tailored Suits\n[02:48.51]Lakhan De Pair\n[02:49.91]I'm Motherfuc*Ing Millionaire\n[02:52.30]Foreign Di Beats Mote Dinars\n[02:54.56]I Got Dirty Money Super Powers\n[02:57.03]Munda Aa Rare Karda Ni Care\n[02:59.97]I'm Motherfuc*Ing Millionaire",
    required this.songId,
    this.isExclusiveDropPreview = false,
    this.onBuyBundle,
  });

  @override
  State<FullMusicPlayer> createState() => _FullMusicPlayerState();
}

class _FullMusicPlayerState extends State<FullMusicPlayer>
    with SingleTickerProviderStateMixin {
  bool isLiked = false;
  bool isShuffleEnabled = false;
  bool isRepeatEnabled = false;
  bool isLyricsExpanded = false;
  bool _isLikeLoading = false; 
  late AnimationController _appearanceController;
  final LikeSongService _likeSongService = LikeSongService();

  @override
  void initState() {
    super.initState();
    _appearanceController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();

    _checkIfSongIsLiked();
  }

  @override
  void dispose() {
    _appearanceController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }

  void _toggleLyricsExpanded() {
    setState(() {
      isLyricsExpanded = !isLyricsExpanded;
    });
  }

  Future<void> _checkIfSongIsLiked() async {
    if (widget.songId == null) return;

    try {
      final liked = await _likeSongService.isSongLiked(widget.songId!);
      if (mounted) {
        setState(() {
          isLiked = liked;
        });
      }
    } catch (e) {
      print('Error checking if song is liked: $e');
    }
  }

  Future<void> _toggleLike() async {
    if (widget.songId == null) {
      print('Cannot like/unlike: Song ID is null');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Cannot like this song - missing song ID')),
      );
      return;
    }

    if (_isLikeLoading) return;

    setState(() {
      _isLikeLoading = true;
    });

    try {
      final newLikeStatus = await _likeSongService.toggleLike(widget.songId!);
      if (mounted) {
        setState(() {
          isLiked = newLikeStatus;
          _isLikeLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newLikeStatus
                ? 'Added to your liked songs'
                : 'Removed from your liked songs'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error toggling like: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Failed to ${isLiked ? 'unlike' : 'like'} the song. Please try again.')),
        );
        setState(() {
          _isLikeLoading = false;
        });
      }
    }
  }

  Widget _buildLyricsWidget() {
    // Apply formatting to the full lyrics
    final formattedLyrics = _formatLyrics(widget.lyrics);

    if (isLyricsExpanded) {
      // Full screen lyrics view
      return Positioned.fill(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF5E35B1),
                Color(0xFF3A1E78),
                Colors.black,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Header with title and close button
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'LYRICS',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.5,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: Colors.white),
                        onPressed: _toggleLyricsExpanded,
                      ),
                    ],
                  ),
                ),

                // Song info
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.network(
                          widget.imageUrl,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.songName,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              widget.artistName,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(color: Colors.white24, height: 32),

                // Scrollable lyrics - now with properly formatted lyrics
                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Text(
                      formattedLyrics,
                      style: TextStyle(
                        fontSize: 18,
                        height: 1.8,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                // Credits
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Credits',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white70,
                        ),
                      ),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Songwriter: ${widget.artistName}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Producer: Various Artists',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {},
                            child: Text(
                              'See More',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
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
          ),
        ),
      );
    } else {
      // Collapsed lyrics preview with expand button - also with properly formatted lyrics
      return Container(
        margin: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                  left: 16, right: 16, top: 16, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'LYRICS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                      letterSpacing: 1.0,
                    ),
                  ),
                  InkWell(
                    onTap: _toggleLyricsExpanded,
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Text(
                        'EXPAND',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.greenAccent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                // Display just the first few lines of lyrics (now formatted)
                _getPreviewLyrics(),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Colors.white,
                ),
                maxLines: 4,
                overflow: TextOverflow.fade,
              ),
            ),
            SizedBox(height: 16),
          ],
        ),
      );
    }
  }

  String _getPreviewLyrics() {
    // Get first few lines of lyrics for preview, with formatting
    final formattedLyrics = _formatLyrics(widget.lyrics);
    final lines = formattedLyrics.split('\n');

    // Filter out empty lines and take the first 4 non-empty lines
    final nonEmptyLines =
        lines.where((line) => line.trim().isNotEmpty).take(4).toList();
    return nonEmptyLines.join('\n');
  }

// Add this method to your _FullMusicPlayerState class

  String _formatLyrics(String lyrics) {
    // First, remove all timestamp patterns like [00:06.32]
    String formattedLyrics =
        lyrics.replaceAll(RegExp(r'\[\d{2}:\d{2}\.\d{2}\]'), '');

    // Replace literal "\n" strings with actual newline characters
    formattedLyrics = formattedLyrics.replaceAll('\\n', '\n');

    return formattedLyrics;
  }

    // Fetch songs by artist from Cosmos DB
  Future<List<Map<String, dynamic>>> _fetchSongsByArtist(String artistName) async {
    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection = dotenv.env['COSMOSDB_NFT_COLLECTION'] ?? 'nfts';
      final url = 'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
      
      // Get only the main artist (first artist in the list)
      final mainArtistName = widget.artistName.split(',').first.trim();
      print('🔍 Searching for songs by main artist: $mainArtistName');
      
      // First, get songs where the main artist is the primary artist
      final primaryArtistBody = {
        "query": "SELECT * FROM c WHERE c.username = @artistName",
        "parameters": [
          {"name": "@artistName", "value": mainArtistName}
        ]
      };
      
      final primaryResult = await cosmos.queryCosmos(url: url, method: 'POST', body: primaryArtistBody);
      final primaryDocs = (primaryResult['Documents'] ?? primaryResult['documents'] ?? []) as List;
      
      print('📊 Found ${primaryDocs.length} songs where $mainArtistName is primary artist');
      
      // Second, get songs where the main artist appears as a featured artist
      final featuredArtistBody = {
        "query": "SELECT * FROM c WHERE CONTAINS(c.username, @artistName)",
        "parameters": [
          {"name": "@artistName", "value": mainArtistName}
        ]
      };
      
      final featuredResult = await cosmos.queryCosmos(url: url, method: 'POST', body: featuredArtistBody);
      final featuredDocs = (featuredResult['Documents'] ?? featuredResult['documents'] ?? []) as List;
      
      print('📊 Found ${featuredDocs.length} songs where $mainArtistName appears as featured artist');
      
      // Combine both results
      final allDocs = [...primaryDocs, ...featuredDocs];
      
      List<Map<String, dynamic>> songs = [];
      
      // Convert docs to our format
      for (var doc in allDocs) {
        final data = doc;
        final metadata = data['metadata'] as Map<String, dynamic>;
        final songName = metadata['name'] ?? '';
        final songId = data['id'] ?? data['_id']?.toString() ?? '';
        final songArtistName = data['username'] ?? '';
        
        print('🎵 Found song: $songName by $songArtistName (ID: $songId)');
        
        // Exclude the current song
        if (songName == widget.songName && songId == widget.songId) {
          print('❌ Excluding current song: $songName');
          continue;
        }
        
        // Only include songs where the main artist actually appears (to avoid false positives from CONTAINS)
        if (!songArtistName.contains(mainArtistName)) {
          print('❌ Excluding song where $mainArtistName is not in artist list: $songName');
          continue;
        }
        
        String imageUrl = metadata['image'] ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }
        
        songs.add({
          'songName': metadata['name'] ?? 'Unknown',
          'username': data['username'] ?? 'Unknown Artist',
          'imageUrl': imageUrl,
          'musicFileUrl': data['musicFileUrl'] ?? '',
          'lyrics': metadata['lyrics'] ?? 'No lyrics available',
          'id': data['id'] ?? data['_id']?.toString() ?? '',
        });
      }
      
      // Remove duplicates based on song ID
      final uniqueSongs = <String, Map<String, dynamic>>{};
      for (var song in songs) {
        uniqueSongs[song['id']] = song;
      }
      
      final finalSongs = uniqueSongs.values.toList();
      print('🎯 Final unique songs count: ${finalSongs.length}');
      return finalSongs;
    } catch (e) {
      print('Error fetching songs by artist: $e');
      return [];
    }
  }

  // Play a specific song
  void _playSong(Map<String, dynamic> song) {
    final musicPlayerProvider = context.read<MusicPlayerProvider>();
    
    // Update the music player with the selected song
    musicPlayerProvider.currentSongName = song['songName'];
    musicPlayerProvider.currentUsername = song['username'];
    musicPlayerProvider.currentImageUrl = song['imageUrl'];
    musicPlayerProvider.currentMusicFileUrl = song['musicFileUrl'];
    musicPlayerProvider.lyrics = song['lyrics'];
    
    // Play the song using the music player provider's method
    musicPlayerProvider.audioPlayer.setUrl(song['musicFileUrl']);
    musicPlayerProvider.audioPlayer.play();
    
    // Close the full music player
    Navigator.of(context).pop();
  }

  // Build song card widget
  Widget _buildSongCard(Map<String, dynamic> song) {
    return GestureDetector(
      onTap: () => _playSong(song),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              song['imageUrl'] ?? '',
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 100,
                  width: double.infinity,
                  color: Colors.grey[800],
                  child: const Icon(
                    Icons.music_note,
                    size: 40,
                    color: Colors.white,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            song['songName'] ?? 'Unknown Song',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: isLyricsExpanded
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.keyboard_arrow_down, size: 32),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Column(
                children: [
                  Text(
                    'NOW PLAYING',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () {
                    // Show options menu
                  },
                ),
              ],
            ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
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
            if (!isLyricsExpanded)
              SafeArea(
                child: FadeTransition(
                  opacity: _appearanceController,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.1),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: _appearanceController,
                      curve: Curves.easeOutCubic,
                    )),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const SizedBox(height: 40),

                                  // Album Art with Shadow
                                  Hero(
                                    tag: widget.imageUrl,
                                    child: Container(
                                      width: MediaQuery.of(context).size.width *
                                          0.8,
                                      height:
                                          MediaQuery.of(context).size.width *
                                              0.8,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                Colors.black.withOpacity(0.3),
                                            spreadRadius: 0,
                                            blurRadius: 20,
                                            offset: Offset(0, 15),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          widget.imageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.grey.shade800,
                                              child: const Icon(
                                                  Icons.music_note,
                                                  size: 80,
                                                  color: Colors.white),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 40),

                                  // Song and Artist info with Like button
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              widget.songName,
                                              style: const TextStyle(
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              widget.artistName,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                color: Colors.white70,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: _isLikeLoading
                                            ? SizedBox(
                                                width: 24,
                                                height: 24,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(Colors.white),
                                                ),
                                              )
                                            : Consumer<LikedSongsProvider>(
                                                builder: (context,
                                                    likedSongsProvider, _) {
                                                  final bool currentlyLiked =
                                                      widget.songId != null &&
                                                          likedSongsProvider
                                                              .isSongLiked(
                                                                  widget.songId!);
                                                  return Icon(
                                                    currentlyLiked
                                                        ? Icons.favorite
                                                        : Icons.favorite_border,
                                                    color: currentlyLiked
                                                        ? Colors.red
                                                        : Colors.white,
                                                    size: 28,
                                                  );
                                                },
                                              ),
                                        onPressed: _isLikeLoading
                                            ? null
                                            : _toggleLike,
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 24),

                                  // Progress bar
                                  Consumer<MusicPlayerProvider>(
                                    builder: (context, provider, _) {
                                      return Column(
                                        children: [
                                          SliderTheme(
                                            data: SliderThemeData(
                                              trackHeight: 4,
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                      enabledThumbRadius: 6),
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                      overlayRadius: 10),
                                              activeTrackColor: Colors.white,
                                              inactiveTrackColor:
                                                  Colors.white.withOpacity(0.3),
                                              thumbColor: Colors.white,
                                              overlayColor:
                                                  Colors.white.withOpacity(0.2),
                                            ),
                                            child: Slider(
                                              min: 0,
                                              max: provider.duration
                                                          .inMilliseconds >
                                                      0
                                                  ? provider
                                                      .duration.inMilliseconds
                                                      .toDouble()
                                                  : 1,
                                              value: provider
                                                  .position.inMilliseconds
                                                  .clamp(
                                                      0,
                                                      provider.duration
                                                          .inMilliseconds)
                                                  .toDouble(),
                                              onChanged: (value) {
                                                provider.seekTo(Duration(
                                                    milliseconds:
                                                        value.toInt()));
                                              },
                                            ),
                                          ),

                                          // Time indicators
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8.0),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  _formatDuration(
                                                      provider.position),
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                Text(
                                                  _formatDuration(
                                                      provider.duration),
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),

                                  const SizedBox(height: 16),

                                  // Playback controls
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          Icons.shuffle,
                                          color: isShuffleEnabled
                                              ? Colors.greenAccent
                                              : Colors.white,
                                          size: 24,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            isShuffleEnabled =
                                                !isShuffleEnabled;
                                          });
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.skip_previous,
                                          color: Colors.white,
                                          size: 36,
                                        ),
                                        onPressed: () {
                                          // Handle previous
                                        },
                                      ),
                                      StreamBuilder<PlayerState>(
                                        stream: widget
                                            .audioPlayer.playerStateStream,
                                        builder: (context, snapshot) {
                                          final playerState = snapshot.data;
                                          final playing =
                                              playerState?.playing ?? false;

                                          return Container(
                                            width: 72,
                                            height: 72,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                            ),
                                            child: IconButton(
                                              icon: Icon(
                                                playing
                                                    ? Icons.pause
                                                    : Icons.play_arrow,
                                                color: const Color(0xFF5E35B1),
                                                size: 40,
                                              ),
                                              onPressed: () {
                                                if (playing) {
                                                  context
                                                      .read<
                                                          MusicPlayerProvider>()
                                                      .pauseSong();
                                                } else {
                                                  context
                                                      .read<
                                                          MusicPlayerProvider>()
                                                      .resumeSong();
                                                }
                                              },
                                            ),
                                          );
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.skip_next,
                                          color: Colors.white,
                                          size: 36,
                                        ),
                                        onPressed: () {
                                          // Handle next
                                        },
                                      ),
  IconButton(
    icon: Icon(
      isRepeatEnabled ? Icons.repeat_one : Icons.repeat,
      color: isRepeatEnabled ? Colors.greenAccent : Colors.white,
      size: 24,
    ),
    onPressed: () {
      setState(() {
        isRepeatEnabled = !isRepeatEnabled;
        widget.audioPlayer.setLoopMode(isRepeatEnabled ? LoopMode.one : LoopMode.off);
      });
    },
  ),
                                    ],
                                  ),

                                  // Buy Bundle To Stream button for exclusive drop previews
                                  if (widget.onBuyBundle != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          onPressed: widget.onBuyBundle,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFEC8136),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 16),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            elevation: 4,
                                          ),
                                          child: const Text(
                                            'Buy Bundle To Stream',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                  // Lyrics preview container
                                  _buildLyricsWidget(),
                                  Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Credits Section
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text(
                                              'Credits',
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: () {},
                                              child: Text(
                                                'Show all',
                                                style: TextStyle(
                                                  color: Colors.purple[300],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),

                                        // Artists Credits - Dynamic based on actual song artists
                                        _buildDynamicArtistCredits(context, widget.artistName),

                                        const SizedBox(height: 30),

                                        // About the Artist Section
                                        const Text(
                                          'About the Artist',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 16),

                                        // Artist Profile Card
                                        Container(
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: Colors.black26,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                                                                              // Artist Image
                                               ClipRRect(
                                                 borderRadius:
                                                     const BorderRadius.only(
                                                   topLeft: Radius.circular(8),
                                                   topRight: Radius.circular(8),
                                                 ),
                                                 child: Consumer<ArtistProvider>(
                                                   builder: (context, artistProvider, _) {
                                                                                                           // Get the main artist name (first artist if multiple)
                                                      final mainArtistName = widget.artistName.split(',').first.trim();
                                                     
                                                     // Find the artist data
                                                     final artistData = artistProvider.getArtistByUsername(mainArtistName);
                                                     final profilePicture = artistData?['profilePicture'] ?? '';
                                                     
                                                     if (profilePicture.isNotEmpty) {
                                                                                                               return Image.network(
                                                          profilePicture,
                                                          height: 280,
                                                          width: double.infinity,
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (context, error, stackTrace) {
                                                            return Container(
                                                              height: 280,
                                                              width: double.infinity,
                                                              color: Colors.grey[800],
                                                              child: const Icon(
                                                                Icons.person,
                                                                size: 120,
                                                                color: Colors.white,
                                                              ),
                                                            );
                                                          },
                                                        );
                                                      } else {
                                                        return Container(
                                                          height: 220,
                                                          width: double.infinity,
                                                          color: Colors.grey[800],
                                                          child: const Icon(
                                                            Icons.person,
                                                            size: 100,
                                                            color: Colors.white,
                                                          ),
                                                        );
                                                     }
                                                   },
                                                 ),
                                               ),
                                                                                              Padding(
                                                 padding:
                                                     const EdgeInsets.all(12),
                                                 child: Column(
                                                   crossAxisAlignment:
                                                       CrossAxisAlignment.start,
                                                   children: [
                                                                                                           Text(
                                                        widget.artistName.split(',').first.trim(),
                                                       style: const TextStyle(
                                                         fontSize: 16,
                                                         fontWeight:
                                                             FontWeight
                                                                 .bold,
                                                       ),
                                                     ),
                                                   ],
                                                 ),
                                               ),
                                            ],
                                          ),
                                        ),

                                        const SizedBox(height: 30),

                                                                                 // Explore Section
                                         Text(
                                           'Explore ${widget.artistName.split(',').first.trim()}',
                                           style: const TextStyle(
                                             fontSize: 18,
                                             fontWeight: FontWeight.bold,
                                           ),
                                         ),
                                        const SizedBox(height: 16),

                                                                                  // Dynamic Songs Grid
                                                                                   FutureBuilder<List<Map<String, dynamic>>>(
                                            future: _fetchSongsByArtist(widget.artistName),
                                           builder: (context, snapshot) {
                                            if (snapshot.connectionState == ConnectionState.waiting) {
                                              return const Center(
                                                child: CircularProgressIndicator(
                                                  color: Colors.white,
                                                ),
                                              );
                                            }
                                            
                                            if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                                              return const Center(
                                                child: Text(
                                                  'No songs found for this artist',
                                                  style: TextStyle(
                                                    color: Colors.grey,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              );
                                            }
                                            
                                            final songs = snapshot.data!;
                                            
                                                                                          return SizedBox(
                                              height: 140,
                                              child: ListView.builder(
                                               scrollDirection: Axis.horizontal,
                                               itemCount: songs.length,
                                               itemBuilder: (context, index) {
                                                 final song = songs[index];
                                                 return Container(
                                                   width: 120,
                                                   margin: EdgeInsets.only(
                                                     right: index < songs.length - 1 ? 12 : 0,
                                                   ),
                                                   child: _buildSongCard(song),
                                                 );
                                               },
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
                          ),
                        ),
                        // Device selection at the bottom with padding
                        Padding(
                          padding:
                              const EdgeInsets.only(bottom: 24.0, top: 16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.devices,
                                  color: Colors.white70, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                "Playback Device",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Full screen lyrics overlay when expanded
            if (isLyricsExpanded) _buildLyricsWidget(),
          ],
        ),
      ),
    );
  }
}

Widget _buildDynamicArtistCredits(BuildContext context, String artistName) {
  // Split artist names by comma and trim whitespace
  List<String> artistNames = artistName.split(',').map((name) => name.trim()).toList();
  
  // Remove empty strings
  artistNames = artistNames.where((name) => name.isNotEmpty).toList();
  
  // If no artists, show a default message
  if (artistNames.isEmpty) {
    return const Text(
      'No artist information available',
      style: TextStyle(
        color: Colors.grey,
        fontSize: 14,
      ),
    );
  }
  
  // Build credits for each artist
  List<Widget> creditWidgets = [];
  
  for (int i = 0; i < artistNames.length; i++) {
    String role = i == 0 ? 'Main Artist' : 'Featured Artist';
    
    creditWidgets.add(_buildArtistCredit(context, artistNames[i], role));
    
    // Add spacing between credits (except after the last one)
    if (i < artistNames.length - 1) {
      creditWidgets.add(const SizedBox(height: 12));
    }
  }
  
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: creditWidgets,
  );
}

Widget _buildArtistCredit(BuildContext context, String name, String role) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        flex: 3, // Give text column more space
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis, // Add ellipsis for text overflow
            ),
            const SizedBox(height: 4),
            Text(
              role,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      const SizedBox(width: 8), // Add space between text and button
      ElevatedButton(
        onPressed: () async {
          // Fetch artist data before navigating
          try {
            final artistProvider = Provider.of<ArtistProvider>(context, listen: false);
            final artistData = artistProvider.getArtistByUsername(name);
            
            String artistImage = '';
            Map<String, dynamic> fullArtistData = {
              'username': name,
              'stageName': name,
              'id': name,
            };
            
            if (artistData != null) {
              artistImage = artistData['profilePicture'] ?? artistData['image'] ?? '';
              fullArtistData.addAll(artistData);
            }
            
                         Navigator.of(context).push(
               MaterialPageRoute(
                 builder: (context) => ArtistDetails(
                   artistName: name,
                   artistImage: artistImage,
                   artistData: fullArtistData,
                 ),
               ),
             );
          } catch (e) {
            print('Error fetching artist data: $e');
                         // Fallback to basic navigation if data fetch fails
             Navigator.of(context).push(
               MaterialPageRoute(
                 builder: (context) => ArtistDetails(
                   artistName: name,
                   artistImage: '',
                   artistData: {
                     'username': name,
                     'stageName': name,
                     'id': name,
                   },
                 ),
               ),
             );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          side: const BorderSide(color: Colors.purple),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 0), // Control button size
          minimumSize: const Size(80, 36), // Set minimum button size
        ),
        child: const Text('Follow'),
      ),
    ],
  );
}

  
