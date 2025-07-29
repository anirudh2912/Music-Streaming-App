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
import 'package:websonix/pages/exclusive_drops/unlock_exclusive_drops_screen.dart';
import 'package:websonix/services/user_purchases_service.dart';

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
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _checkSuperFanStatus();
  }

  Future<void> _checkSuperFanStatus() async {
    try {
      print('=== DEBUG: Starting _checkSuperFanStatus ===');
      final user = FirebaseAuth.instance.currentUser;
      print('DEBUG: Firebase Auth current user UID: ${user?.uid}');
      
      if (user != null) {
        setState(() {
          isLoading = true;
        });

        print('DEBUG: Checking superfan document with ID: ${user.uid}');
        
        // Add partition key header for the user's document
        final headers = <String, String>{
          'x-ms-documentdb-partitionkey': '["${user.uid}"]'
        };
        
        // Try to get the user's superfan document from the superfans collection
        final superfanDoc = await _cosmosService.findOne('superfans', user.uid, extraHeaders: headers);
        
        if (superfanDoc != null) {
          print('DEBUG: Superfan document found: ${superfanDoc.toString()}');
          
          // Check if this artist is in the user's superfan list
          final superfanArtists = List<String>.from(superfanDoc['artistIds'] ?? []);
          final artistId = widget.artistData['id'] ?? widget.artistData['username'] ?? '';
          
          print('DEBUG: Checking if artistId "$artistId" is in superfan artists: $superfanArtists');
          
          final isFan = superfanArtists.contains(artistId);
          print('DEBUG: isSuperFan status: $isFan');
          
          setState(() {
            isSuperFan = isFan;
            isLoading = false;
          });
        } else {
          print('DEBUG: No superfan document found for user: ${user.uid}');
          setState(() {
            isSuperFan = false;
            isLoading = false;
          });
        }
      } else {
        print('DEBUG: No authenticated user found');
        setState(() {
          isSuperFan = false;
          isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      print('ERROR in _checkSuperFanStatus: $e');
      print('Stack trace: $stackTrace');
      setState(() {
        isSuperFan = false;
        isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error checking superfan status: $e')),
        );
      }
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
      // Navigate to SuperFan description/purchase page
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
      // Refresh SuperFan status after returning from purchase flow
      _checkSuperFanStatus();
    }
  }

  void _playNewSong(String musicFileUrl) {
    _audioPlayer.setSourceUrl(musicFileUrl);
    _audioPlayer.resume();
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
                                // SuperFan button - only allow clicking if not loading
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: isLoading ? null : _handleSuperFanAction,
                                      child: _buildButton(),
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
                      if (selectedIndex == 0) ...[
                        ArtistBio(artistData: widget.artistData),
                        SizedBox(height: 20),
                        // Only Songs Section - show ALL songs
                        ArtistSongsSection(artistData: widget.artistData),
                      ],
                      if (selectedIndex == 1) ArtistCrowdfunding(),
                      if (selectedIndex == 2)
                        isLoading
                            ? Center(child: CircularProgressIndicator())
                            : Scaffold(
                                backgroundColor: Colors.white,
                                body: SfcsContent(
                                  artistId: widget.artistData['id'] ?? widget.artistData['username'],
                                  artistName: widget.artistData['name'] ?? widget.artistData['username'],
                                  artistImage: widget.artistData['image'] ?? widget.artistData['profileImage'] ?? '',
                                  superFanMode: isSuperFan,
                                ),
                                bottomNavigationBar: SfcsBottomNavBar(
                                  artistId: widget.artistData['id'] ?? widget.artistData['username'],
                                ),
                              ),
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

  Widget _buildButton() {
    Color backgroundColor;
    String buttonText;
    IconData? iconData;
    
    if (isLoading) {
      backgroundColor = Colors.grey;
      buttonText = "Loading...";
      iconData = null;
    } else if (isSuperFan) {
      backgroundColor = Color(0xFF443E4E);
      buttonText = "Superfan Community";
      iconData = Icons.favorite;
    } else {
      backgroundColor = Colors.transparent; // Will use gradient
      buttonText = "Become Superfan";
      iconData = Icons.favorite_border;
    }
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSuperFan ? 16 : 20, 
        vertical: isSuperFan ? 8 : 10
      ),
      decoration: BoxDecoration(
        color: (isLoading || isSuperFan) ? backgroundColor : null,
        gradient: (!isLoading && !isSuperFan)
            ? LinearGradient(
                colors: [Color(0xFF36215A), Color(0xFF7447C0)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              )
            : null,
        borderRadius: BorderRadius.circular(18),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading) ...[
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            SizedBox(width: 8),
          ] else if (iconData != null) ...[
            Icon(iconData, color: Colors.white, size: isSuperFan ? 16 : 18),
            SizedBox(width: 6),
          ],
          Text(
            buttonText,
            style: TextStyle(
              color: Colors.white,
              fontSize: isSuperFan ? 13 : 15,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// Artist Songs Section (Shows ALL songs - no limit)
class ArtistSongsSection extends StatefulWidget {
  final Map<String, dynamic> artistData;

  const ArtistSongsSection({required this.artistData});

  @override
  State<ArtistSongsSection> createState() => ArtistSongsSectionState();
}

class ArtistSongsSectionState extends State<ArtistSongsSection> {
  List<Map<String, dynamic>> _songs = [];
  bool _loading = true;
  bool _isSuperfan = false;
  int _exclusiveCoins = 0;
  bool _isLoadingCoins = true;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _fetchSongs();
    _checkSuperfanStatus();
    _loadUserCoins();
  }

  Future<void> _checkSuperfanStatus() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final users = await _cosmosService.find('users', {'uid': user.uid});
        final userDoc = users.isNotEmpty ? users.first : null;

        // Check if user is a superfan of this artist
        final superfans = (userDoc?['superfans'] as List<dynamic>? ?? []).cast<String>();
        final artistId = widget.artistData['id'] ?? widget.artistData['username'] ?? '';
        final artistName = widget.artistData['artistName'] ?? widget.artistData['stageName'] ?? widget.artistData['username'] ?? '';
        
        // Check if user is superfan of this artist (case-insensitive)
        final isSuperfan = superfans.any((superfanId) =>
            superfanId.toLowerCase() == artistId.toLowerCase() ||
            superfanId.toLowerCase() == artistName.toLowerCase() ||
            superfanId.toLowerCase() == widget.artistData['username']?.toString().toLowerCase());

        setState(() {
          _isSuperfan = isSuperfan;
        });
      }
    } catch (e) {
      print('Error checking superfan status: $e');
    }
  }

  Future<void> _loadUserCoins() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final users = await _cosmosService.find('users', {'uid': user.uid});
        final userDoc = users.isNotEmpty ? users.first : null;

        setState(() {
          _exclusiveCoins = userDoc?['exclusive_coins'] ?? 0;
          _isLoadingCoins = false;
        });
      }
    } catch (e) {
      print('Error loading user coins: $e');
      setState(() {
        _isLoadingCoins = false;
      });
    }
  }

  Future<void> _fetchSongs() async {
    setState(() {
      _loading = true;
    });

    try {
      final artistUsername = widget.artistData['username']?.toString().trim().toLowerCase() ?? '';
      print('DEBUG: [Songs] Searching for songs by username: "$artistUsername"');
      print('DEBUG: [Songs] Full artistData: ${widget.artistData}');

      if (artistUsername.isEmpty) {
        print('DEBUG: [Songs] No username found in artistData');
        setState(() {
          _songs = [];
          _loading = false;
        });
        return;
      }

      // First try to get songs from Songs container (same as exclusive drops)
      final songsDocs = await _cosmosService.find('Songs');
      print('DEBUG: [Songs] Total Songs found: ${songsDocs.length}');

      // Filter songs by this artist
      final songsFromSongsContainer = songsDocs.where((doc) {
        final docArtist = (doc['artist'] ?? '').toString().trim().toLowerCase();
        final docUploadedBy = (doc['uploadedBy'] ?? '').toString().trim().toLowerCase();
        final docUsername = (doc['username'] ?? '').toString().trim().toLowerCase();
        
        return docArtist == artistUsername || 
               docUploadedBy == artistUsername || 
               docUsername == artistUsername;
      }).toList();

      print('DEBUG: [Songs] Found ${songsFromSongsContainer.length} songs from Songs container');

      // Also get songs from NFTs container as fallback
      final nftDocs = await _cosmosService.find('nfts');
      print('DEBUG: [Songs] Total NFTs found: ${nftDocs.length}');

      final songsFromNftContainer = nftDocs.where((doc) {
        final docUsername = (doc['username'] ?? '').toString().trim().toLowerCase();
        final docArtist = (doc['artist'] ?? '').toString().trim().toLowerCase();
        final docPropsArtist = (doc['properties']?['artist'] ?? '').toString().trim().toLowerCase();
        
        return docUsername == artistUsername || 
               docArtist == artistUsername || 
               docPropsArtist == artistUsername;
      }).toList();

      print('DEBUG: [Songs] Found ${songsFromNftContainer.length} songs from NFTs container');

      // Combine and deduplicate songs
      final allSongs = <Map<String, dynamic>>[];
      
      // Add songs from Songs container
      for (final song in songsFromSongsContainer) {
        allSongs.add({
          'id': song['id'] ?? '',
          'title': song['title'] ?? 'Unknown Title',
          'artist': song['artist'] ?? song['uploadedBy'] ?? 'Unknown Artist',
          'coverImageUrl': song['coverImageUrl'] ?? '',
          'mp3Url': song['mp3Url'] ?? '',
          'source': 'Songs',
        });
      }

      // Add songs from NFTs container (avoid duplicates)
      for (final song in songsFromNftContainer) {
        final title = song['name'] ?? song['properties']?['name'] ?? 'Unknown Song';
        final artist = song['username'] ?? song['artist'] ?? 'Unknown Artist';
        
        // Check if this song is already in the list
        final isDuplicate = allSongs.any((existingSong) => 
            existingSong['title'] == title && existingSong['artist'] == artist);
        
        if (!isDuplicate) {
          final imageUrl = song['image'] ?? song['coverImage'] ?? song['properties']?['coverImage'] ?? '';
          final coverUrl = imageUrl.toString().startsWith('ipfs://')
              ? 'https://ipfs.io/ipfs/${imageUrl.toString().substring(7)}'
              : imageUrl;
          
          allSongs.add({
            'id': song['id'] ?? '',
            'title': title,
            'artist': artist,
            'coverImageUrl': coverUrl,
            'mp3Url': song['musicFileUrl'] ?? song['properties']?['Song_url'] ?? '',
            'source': 'NFTs',
          });
        }
      }

      setState(() {
        _songs = allSongs;
        _loading = false;
      });

      print('DEBUG: [Songs] ✅ Total combined ${_songs.length} songs for username "$artistUsername"');
      
      // Print details of all matched songs
      for (int i = 0; i < _songs.length; i++) {
        final song = _songs[i];
        print('DEBUG: [Songs] Song ${i + 1}: "${song['title']}" by "${song['artist']}" (${song['source']})');
      }

    } catch (e) {
      print('ERROR [Songs] fetching songs: $e');
      setState(() {
        _songs = [];
        _loading = false;
      });
    }
  }

  Future<void> _deductCoin() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("User not authenticated");
      }

      final users = await _cosmosService.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;
      int currentCoins = userDoc?['exclusive_coins'] ?? 0;

      if (currentCoins <= 0) {
        throw Exception("Insufficient coins");
      }

      await _cosmosService.updateOne(
          'users', user.uid, {'exclusive_coins': currentCoins - 1},
          extraHeaders: {'x-ms-documentdb-partitionkey': '["${user.uid}"]'});

      print("Coin deducted successfully");
      
      // Refresh coins display
      _loadUserCoins();
    } catch (e) {
      print("Error in _deductCoin: $e");
      throw e;
    }
  }

  void _showInsufficientCoinsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Insufficient Coins'),
          content: const Text('You do not have enough exclusive coins to listen to this song. Would you like to buy more?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Navigate to coin purchase screen
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UnlockExclusiveDropsScreen(),
                  ),
                );
              },
              child: const Text('Buy More Coins'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  void _showPurchaseConfirmation(String songTitle, String artistName, String imageUrl, String musicFileUrl, String songId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Purchase Song'),
          content: Text('Use 1 exclusive coin to listen to "$songTitle"?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _processSongPurchase(songTitle, artistName, imageUrl, musicFileUrl, songId);
              },
              child: const Text('Purchase'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _processSongPurchase(String songTitle, String artistName, String imageUrl, String musicFileUrl, String songId) async {
    BuildContext? dialogContext;

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        dialogContext = ctx;
        return const Center(child: CircularProgressIndicator());
      },
    );

    try {
      // Add delay to ensure dialog is shown
      await Future.delayed(const Duration(milliseconds: 100));

      // Deduct coin
      await _deductCoin();

      // Add purchase to User_Purchases container
      final userPurchasesService = UserPurchasesService();
      await userPurchasesService.addPurchase(
        songId: songId,
        songTitle: songTitle,
        artistName: artistName,
        coverImageUrl: imageUrl,
        musicFileUrl: musicFileUrl,
        cost: 1, // 1 exclusive coin
      );

      // Close loading indicator
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.of(dialogContext!).pop();
      }

      // Play the song
      if (context.mounted) {
        Provider.of<MusicPlayerProvider>(context, listen: false)
            .playSong(songTitle, artistName, imageUrl, musicFileUrl);
      }

    } catch (e) {
      print("Error during song purchase: $e");
      // Close loading indicator
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.of(dialogContext!).pop();
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleSongTap(Map<String, dynamic> song) {
    final title = song['title'] ?? 'Unknown Song';
    final artist = song['artist'] ?? 'Unknown Artist';
    final imageUrl = song['coverImageUrl'] ?? '';
    final musicFileUrl = song['mp3Url'] ?? '';
    final songId = song['id'] ?? '';

    if (musicFileUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No audio file available for this song'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_isSuperfan) {
      // Superfan can listen for free
      Provider.of<MusicPlayerProvider>(context, listen: false)
          .playSong(title, artist, imageUrl, musicFileUrl);
    } else {
      // Non-superfan needs to purchase
      if (_exclusiveCoins <= 0) {
        _showInsufficientCoinsDialog();
      } else {
        _showPurchaseConfirmation(title, artist, imageUrl, musicFileUrl, songId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_songs.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Songs',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'No songs found for this artist.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with superfan status and coins info
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Songs (${_songs.length})',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            if (!_isSuperfan) ...[
              Row(
                children: [
                  Icon(Icons.monetization_on, color: Color(0xFFEC8136), size: 16),
                  SizedBox(width: 4),
                  _isLoadingCoins
                      ? SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEC8136)),
                          ),
                        )
                      : Text(
                          '$_exclusiveCoins coins',
                          style: TextStyle(
                            color: Color(0xFFEC8136),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ],
              ),
            ] else ...[
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Color(0xFF20CF46).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Color(0xFF20CF46), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite, color: Color(0xFF20CF46), size: 12),
                    SizedBox(width: 4),
                    Text(
                      'Superfan',
                      style: TextStyle(
                        color: Color(0xFF20CF46),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: 10),
        
        // Songs list
        ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: _songs.length,
          itemBuilder: (context, index) {
            final song = _songs[index];
            final title = song['title'] ?? 'Unknown Song';
            final artist = song['artist'] ?? 'Unknown Artist';
            final imageUrl = song['coverImageUrl'] ?? '';

            return GestureDetector(
              onTap: () => _handleSongTap(song),
              child: Container(
                margin: EdgeInsets.only(bottom: 12),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xFF251440),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isSuperfan ? Color(0xFF20CF46).withOpacity(0.3) : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              height: 50,
                              width: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                height: 50,
                                width: 50,
                                color: Colors.grey[800],
                                child: Icon(Icons.music_note,
                                    color: Colors.white, size: 24),
                              ),
                            )
                          : Container(
                              height: 50,
                              width: 50,
                              color: Colors.grey[800],
                              child: Icon(Icons.music_note,
                                  color: Colors.white, size: 24),
                            ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 4),
                          Text(
                            artist,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Action button based on superfan status
                    if (_isSuperfan) ...[
                      Icon(
                        Icons.play_arrow,
                        color: Color(0xFF20CF46),
                        size: 24,
                      ),
                    ] else ...[
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0xFFEC8136),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.monetization_on, color: Colors.white, size: 12),
                            SizedBox(width: 4),
                            Text(
                              '1',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
