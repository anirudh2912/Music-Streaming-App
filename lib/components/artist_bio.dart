import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../pages/album.dart';
import '../providers/music_player_provider.dart';
import '../pages/artist_details.dart';
import '../components/music_player_bar.dart';
import '../services/cosmos_rest_service.dart';
import '../pages/exclusive_drops/unlock_exclusive_drops_screen.dart';
import '../services/user_purchases_service.dart';

class ArtistBio extends StatefulWidget {
  final Map<String, dynamic> artistData;

  const ArtistBio({
    Key? key,
    required this.artistData,
  }) : super(key: key);

  @override
  State<ArtistBio> createState() => _ArtistBioState();
}

class _ArtistBioState extends State<ArtistBio> {
  bool isExpanded = false;
  final int maxLength = 60;
  late Future<List<Map<String, dynamic>>> _songsFuture;

  // Add this line - declare the CosmosRestService instance
  final CosmosRestService _cosmosService = CosmosRestService();

  // For See more/less logic
  bool _showAllPlaylists = false;
  static const int _rowItemCount = 6;

  @override
  void initState() {
    super.initState();
    _songsFuture = _fetchSongsByUsername(widget.artistData['username']);
  }

  Future<List<Map<String, dynamic>>> _fetchSongsByUsername(String username) async {
    try {
      print('[SONGS][DEBUG] Fetching songs for username: $username');

      // Use proper Cosmos DB find method with username filter
      final allNfts = await _cosmosService.find('nfts');

      // Filter songs by username or artist
      final userSongs = allNfts.where((nft) {
        final nftUsername = nft['username']?.toString().toLowerCase() ?? '';
        final nftArtist = nft['artist']?.toString().toLowerCase() ?? '';
        final nftCreator = nft['creator']?.toString().toLowerCase() ?? '';
        final targetUsername = username.toLowerCase();

        // Check direct matches
        final directMatch = nftUsername == targetUsername ||
            nftArtist == targetUsername ||
            nftCreator == targetUsername;

        // Check if the username is part of a comma-separated list of artists
        final artistsInNft = nftArtist.split(',').map((a) => a.trim().toLowerCase()).toList();
        final isInArtistList = artistsInNft.any((artist) => artist == targetUsername);

        return directMatch || isInArtistList;
      }).toList();

      print('[SONGS][DEBUG] Found ${userSongs.length} songs for user $username');

      return userSongs;
    } catch (e) {
      print('[SONGS][ERROR] Error fetching songs: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Fetching the bio from artistData
    String bioText = widget.artistData['bio'] ?? 'No bio available';
    String displayBio = isExpanded
        ? bioText
        : (bioText.length > maxLength
        ? "${bioText.substring(0, maxLength)}..."
        : bioText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bio text with padding
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.white, fontSize: 16),
              children: [
                TextSpan(text: displayBio),
                WidgetSpan(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        isExpanded = !isExpanded;
                      });
                    },
                    child: Text(
                      isExpanded ? " Read less" : " Read more..",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Top Playlists Section Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              const Text(
                'Top Playlists',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () =>
                    setState(() => _showAllPlaylists = !_showAllPlaylists),
                child: Text(
                  _showAllPlaylists ? 'See less' : 'See more',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Display top playlists
        _TopPlaylistsSection(
          artistName: widget.artistData['stageName'] ?? widget.artistData['username'] ?? 'Unknown Artist',
          artistUsername: widget.artistData['username'] ?? '',
          showAll: _showAllPlaylists,
          onToggle: () =>
              setState(() => _showAllPlaylists = !_showAllPlaylists),
        ),
        const SizedBox(height: 20),

        // Exclusive Drops Section
        ArtistExclusiveDropsSection(artistData: widget.artistData),

        const SizedBox(height: 20),

        // Fetch and display songs uploaded by the artist
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Songs',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Text(
                'View all',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white,
                  decorationThickness: 0.5,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _songsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error fetching songs: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              final songs = snapshot.data ?? [];

              if (songs.isEmpty) {
                return const Center(
                  child: Text(
                    'No songs found for this artist',
                    style: TextStyle(color: Colors.white70),
                  ),
                );
              }

              return ListView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: songs.length,
                itemBuilder: (context, index) {
                  final songData = songs[index];
                  final metadata = songData['metadata'] as Map<String, dynamic>? ?? {};

                  String imageUrl = metadata['image'] ?? songData['coverImage'] ?? songData['image'] ?? '';
                  if (imageUrl.startsWith('ipfs://')) {
                    imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                  }

                  final songName = metadata['name'] ?? songData['name'] ?? 'Unknown Song';
                  final artistName = widget.artistData['stageName'] ?? widget.artistData['username'] ?? 'Unknown Artist';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: GestureDetector(
                      onTap: () {
                        final songId = songData['id'] ?? songData['nftId'] ?? songData['musicFileUrl'] ?? 'unknown_id';
                        context.read<MusicPlayerProvider>().playSong(
                          songName,
                          artistName,
                          imageUrl,
                          songData['musicFileUrl'] ?? '',
                          songId: songId,
                        );
                      },
                      child: Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF36215A), Color(0xFF7447C0)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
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
                                    color: Colors.grey,
                                    child: const Icon(Icons.music_note, color: Colors.white),
                                  );
                                },
                              )
                                  : Container(
                                width: 50,
                                height: 50,
                                color: Colors.grey,
                                child: const Icon(Icons.music_note, color: Colors.white),
                              ),
                            ),
                            title: Text(
                              songName,
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              artistName,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: Text(
                              metadata['duration'] != null
                                  ? _formatDuration(metadata['duration'])
                                  : "4:00",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
} // Add this closing brace for _ArtistBioState class

// Helper to format duration in seconds to mm:ss
String _formatDuration(dynamic duration) {
  if (duration == null) return '';
  int seconds;
  if (duration is int) {
    seconds = duration;
  } else if (duration is String) {
    seconds = int.tryParse(duration) ?? 0;
  } else {
    return '';
  }
  final minutes = seconds ~/ 60;
  final secs = seconds % 60;
  return '${minutes.toString().padLeft(1, '0')}:${secs.toString().padLeft(2, '0')}';
}

// Top Playlists Section with See more/less and two rows
class _TopPlaylistsSection extends StatefulWidget {
  final String artistName;
  final String artistUsername;
  final bool showAll;
  final VoidCallback onToggle;

  const _TopPlaylistsSection({
    required this.artistName,
    required this.artistUsername,
    required this.showAll,
    required this.onToggle,
  });

  @override
  State<_TopPlaylistsSection> createState() => _TopPlaylistsSectionState();
}

class _TopPlaylistsSectionState extends State<_TopPlaylistsSection> {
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

    try {
      print('[PLAYLISTS][DEBUG] Fetching songs for artist: ${widget.artistName}, username: ${widget.artistUsername}');

      // Use proper Cosmos DB find method
      final allNfts = await _cosmosService.find('nfts');

      // Filter songs by artist name or username
      final artistNameLower = widget.artistName.trim().toLowerCase();
      final artistUsernameLower = widget.artistUsername.trim().toLowerCase();

      _songs = allNfts.where((nft) {
        // Check multiple possible fields for artist name matching
        final artistRoot = (nft['artist'] ?? '').toString().trim().toLowerCase();
        final artistProp = (nft['properties']?['artist'] ?? '').toString().trim().toLowerCase();
        final artistPropName = (nft['properties']?['artist_name'] ?? '').toString().trim().toLowerCase();
        final username = (nft['username'] ?? '').toString().trim().toLowerCase();
        final creator = (nft['creator'] ?? '').toString().trim().toLowerCase();
        final metadataArtist = (nft['metadata']?['artist'] ?? '').toString().trim().toLowerCase();

        // Check if any of the artist fields match the artist name or username
        return artistRoot == artistNameLower ||
            artistProp == artistNameLower ||
            artistPropName == artistNameLower ||
            username == artistUsernameLower ||
            creator == artistUsernameLower ||
            metadataArtist == artistNameLower ||
            artistRoot == artistUsernameLower ||
            username == artistNameLower;
      }).toList();

      // Sort by creation date (newest first)
      _songs.sort((a, b) {
        final aTime = DateTime.tryParse(a['createdAt'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['createdAt'] ?? '') ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      print('[PLAYLISTS][DEBUG] Found ${_songs.length} songs for artist');
    } catch (e) {
      print('[PLAYLISTS][ERROR] Error fetching songs: $e');
      _songs = [];
    }

    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_songs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
        child: Text(
            'No songs found for this artist.',
            style: TextStyle(color: Colors.white70)
        ),
      );
    }

    final rowCount = widget.showAll ? ((_songs.length + 5) ~/ 6) : 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(rowCount, (rowIdx) {
          final start = rowIdx * 6;
          final end = (start + 6).clamp(0, _songs.length);
          final rowSongs = _songs.sublist(start, end);

          return Padding(
            padding: EdgeInsets.only(bottom: rowIdx < rowCount - 1 ? 10 : 0),
            child: SizedBox(
              height: 150,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: rowSongs.length,
                itemBuilder: (context, index) {
                  final song = rowSongs[index];
                  final metadata = song['metadata'] as Map<String, dynamic>? ?? {};

                  final title = metadata['name'] ?? song['name'] ?? song['properties']?['name'] ?? 'Unknown Song';
                  final artist = song['artist'] ?? song['username'] ?? metadata['artist'] ?? widget.artistName;

                  String imageUrl = metadata['image'] ?? song['coverImage'] ?? song['image'] ?? song['properties']?['coverImage'] ?? '';
                  if (imageUrl.startsWith('ipfs://')) {
                    imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                  }

                  final musicUrl = song['musicFileUrl'] ?? song['properties']?['Song_url'] ?? '';

                  return GestureDetector(
                    onTap: () =>
                        Provider.of<MusicPlayerProvider>(context, listen: false)
                            .playSong(
                          title,
                          artist,
                          imageUrl,
                          musicUrl,
                        ),
                    child: Container(
                      width: 120,
                      margin: const EdgeInsets.only(right: 14),
                      decoration: BoxDecoration(
                        color: Color(0xFF251440),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: imageUrl.isNotEmpty
                                ? Image.network(
                              imageUrl,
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
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              title,
                              style: const TextStyle(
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
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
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
          );
        }),
      ),
    );
  }
}

// Artist Exclusive Drops Section (Shows ALL exclusive drops - no limit)
class ArtistExclusiveDropsSection extends StatefulWidget {
  final Map<String, dynamic> artistData;

  const ArtistExclusiveDropsSection({required this.artistData});

  @override
  State<ArtistExclusiveDropsSection> createState() => ArtistExclusiveDropsSectionState();
}

class ArtistExclusiveDropsSectionState extends State<ArtistExclusiveDropsSection> {
  List<Map<String, dynamic>> _exclusiveDrops = [];
  bool _loading = true;
  bool _isSuperfan = false;
  int _exclusiveCoins = 0;
  bool _isLoadingCoins = true;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _fetchExclusiveDrops();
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

  Future<void> _fetchExclusiveDrops() async {
    setState(() {
      _loading = true;
    });

    try {
      final artistUsername = widget.artistData['username']?.toString().trim().toLowerCase() ?? '';
      print('DEBUG: [ExclusiveDrops] Searching for exclusive drops by username: "$artistUsername"');
      print('DEBUG: [ExclusiveDrops] Full artistData: ${widget.artistData}');

      if (artistUsername.isEmpty) {
        print('DEBUG: [ExclusiveDrops] No username found in artistData');
        setState(() {
          _exclusiveDrops = [];
          _loading = false;
        });
        return;
      }

      List<Map<String, dynamic>> allExclusiveDrops = [];
      Set<String> seenIds = {}; // To track duplicates
      String source = '';

      // Fetch from Songs container
      try {
        print('DEBUG: [ExclusiveDrops] Fetching from Songs container...');
        final songsDocs = await _cosmosService.find('Songs');
        print('DEBUG: [ExclusiveDrops] Total Songs found: ${songsDocs.length}');

        // Filter songs by this artist
        final songsDrops = songsDocs.where((doc) {
          final docArtist = (doc['artist'] ?? '').toString().trim().toLowerCase();
          final docUploadedBy = (doc['uploadedBy'] ?? '').toString().trim().toLowerCase();
          final docUsername = (doc['username'] ?? '').toString().trim().toLowerCase();

          return docArtist == artistUsername ||
              docUploadedBy == artistUsername ||
              docUsername == artistUsername;
        }).toList();

        print('DEBUG: [ExclusiveDrops] Found ${songsDrops.length} drops from Songs container');

        // Add songs drops to the list
        for (final drop in songsDrops) {
          final dropId = drop['id']?.toString() ?? '';
          if (!seenIds.contains(dropId)) {
            seenIds.add(dropId);
            allExclusiveDrops.add({
              'id': dropId,
              'title': drop['title'] ?? 'Unknown Title',
              'artist': drop['artist'] ?? drop['uploadedBy'] ?? 'Unknown Artist',
              'coverImageUrl': drop['coverImageUrl'] ?? '',
              'mp3Url': drop['mp3Url'] ?? '',
              'source': 'Songs',
              'isExclusive': true,
            });
          }
        }
      } catch (songsError) {
        print('DEBUG: [ExclusiveDrops] Error fetching from Songs container: $songsError');
      }

      // Fetch from Exclusive Drops container
      try {
        print('DEBUG: [ExclusiveDrops] Fetching from Exclusive Drops container...');
        final exclusiveDropsDocs = await _cosmosService.find('Exclusive Drops');
        print('DEBUG: [ExclusiveDrops] Total Exclusive Drops found: ${exclusiveDropsDocs.length}');

        // Filter exclusive drops by this artist
        final exclusiveDrops = exclusiveDropsDocs.where((doc) {
          final docArtist = (doc['artist'] ?? '').toString().trim().toLowerCase();
          final docUploadedBy = (doc['uploadedBy'] ?? '').toString().trim().toLowerCase();
          final docUsername = (doc['username'] ?? '').toString().trim().toLowerCase();
          final docCreator = (doc['creator'] ?? '').toString().trim().toLowerCase();

          return docArtist == artistUsername ||
              docUploadedBy == artistUsername ||
              docUsername == artistUsername ||
              docCreator == artistUsername;
        }).toList();

        print('DEBUG: [ExclusiveDrops] Found ${exclusiveDrops.length} drops from Exclusive Drops container');

        // Add exclusive drops to the list (avoiding duplicates)
        for (final drop in exclusiveDrops) {
          final dropId = drop['id']?.toString() ?? '';
          if (!seenIds.contains(dropId)) {
            seenIds.add(dropId);
            allExclusiveDrops.add({
              'id': dropId,
              'title': drop['title'] ?? drop['name'] ?? 'Unknown Title',
              'artist': drop['artist'] ?? drop['uploadedBy'] ?? drop['creator'] ?? 'Unknown Artist',
              'coverImageUrl': drop['coverImageUrl'] ?? drop['image'] ?? '',
              'mp3Url': drop['mp3Url'] ?? drop['musicFileUrl'] ?? '',
              'source': 'Exclusive Drops',
              'isExclusive': true,
            });
          }
        }
      } catch (exclusiveDropsError) {
        print('DEBUG: [ExclusiveDrops] Error fetching from Exclusive Drops container: $exclusiveDropsError');
      }

      // If still no drops found, try NFTs container as final fallback
      if (allExclusiveDrops.isEmpty) {
        try {
          print('DEBUG: [ExclusiveDrops] No drops found in Exclusive Drops container, trying NFTs container as fallback...');
          final nftsDocs = await _cosmosService.find('nfts');
          print('DEBUG: [ExclusiveDrops] Total NFTs found: ${nftsDocs.length}');

          // Filter NFTs by this artist (only superfan exclusive ones)
          final exclusiveDrops = nftsDocs.where((doc) {
            final docArtist = (doc['artist'] ?? '').toString().trim().toLowerCase();
            final docUsername = (doc['username'] ?? '').toString().trim().toLowerCase();
            final isSuperfanExclusive = doc['superfanExclusive'] == true;

            return (docArtist == artistUsername || docUsername == artistUsername) && isSuperfanExclusive;
          }).toList();

          print('DEBUG: [ExclusiveDrops] Found ${exclusiveDrops.length} exclusive drops from NFTs container');

          if (exclusiveDrops.isNotEmpty) {
            // Transform exclusive drops to the required format
            allExclusiveDrops = exclusiveDrops.map((drop) => {
              'id': drop['id'] ?? '',
              'title': drop['name'] ?? 'Unknown Title',
              'artist': drop['artist'] ?? 'Unknown Artist',
              'coverImageUrl': drop['image'] ?? '',
              'mp3Url': drop['musicFileUrl'] ?? '',
              'source': 'NFTs',
              'isExclusive': true,
            }).toList();
            source = 'NFTs';
          }
        } catch (nftsError) {
          print('DEBUG: [ExclusiveDrops] Error fetching from NFTs container: $nftsError');
        }
      }

      setState(() {
        _exclusiveDrops = allExclusiveDrops;
        _loading = false;
      });

      print('DEBUG: [ExclusiveDrops] ✅ Total ${_exclusiveDrops.length} unique exclusive drops for username "$artistUsername"');

      // Print details of all matched exclusive drops
      for (int i = 0; i < _exclusiveDrops.length; i++) {
        final drop = _exclusiveDrops[i];
        print('DEBUG: [ExclusiveDrops] Drop ${i + 1}: "${drop['title']}" by "${drop['artist']}" from ${drop['source']}');
      }

    } catch (e) {
      print('ERROR [ExclusiveDrops] fetching exclusive drops: $e');
      setState(() {
        _exclusiveDrops = [];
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
          content: const Text('You do not have enough exclusive coins to access this exclusive drop. Would you like to buy more?'),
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

  void _showPurchaseConfirmation(String dropTitle, String artistName, String imageUrl, String musicFileUrl, String dropId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Purchase Exclusive Drop'),
          content: Text('Use 1 exclusive coin to access "$dropTitle"?'),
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
                _processExclusiveDropPurchase(dropTitle, artistName, imageUrl, musicFileUrl, dropId);
              },
              child: const Text('Purchase'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _processExclusiveDropPurchase(String dropTitle, String artistName, String imageUrl, String musicFileUrl, String dropId) async {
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
        songId: dropId,
        songTitle: dropTitle,
        artistName: artistName,
        coverImageUrl: imageUrl,
        musicFileUrl: musicFileUrl,
        cost: 1, // 1 exclusive coin
      );

      // Close loading indicator
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.of(dialogContext!).pop();
      }

      // Play the exclusive drop
      if (context.mounted) {
        Provider.of<MusicPlayerProvider>(context, listen: false)
            .playSong(dropTitle, artistName, imageUrl, musicFileUrl);
      }

    } catch (e) {
      print("Error during exclusive drop purchase: $e");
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

  void _handleExclusiveDropTap(Map<String, dynamic> drop) {
    final title = drop['title'] ?? 'Unknown Drop';
    final artist = drop['artist'] ?? 'Unknown Artist';
    final imageUrl = drop['coverImageUrl'] ?? '';
    final musicFileUrl = drop['mp3Url'] ?? '';
    final dropId = drop['id'] ?? '';

    if (musicFileUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No audio file available for this exclusive drop'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_isSuperfan) {
      // Superfan can access for free
      Provider.of<MusicPlayerProvider>(context, listen: false)
          .playSong(title, artist, imageUrl, musicFileUrl);
    } else {
      // Non-superfan needs to purchase
      if (_exclusiveCoins <= 0) {
        _showInsufficientCoinsDialog();
      } else {
        _showPurchaseConfirmation(title, artist, imageUrl, musicFileUrl, dropId);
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

    if (_exclusiveDrops.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with "New" badge
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.yellow[700],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'New',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Exclusive Drops',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'No exclusive drops found for this artist.',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with "New" badge, superfan status and coins info
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.yellow[700],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'New',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Exclusive Drops (${_exclusiveDrops.length})',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              const Spacer(),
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
        ),
        SizedBox(height: 10),

        // Exclusive drops list - horizontal scrollable
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16),
            itemCount: _exclusiveDrops.length,
            itemBuilder: (context, index) {
              final drop = _exclusiveDrops[index];
              final title = drop['title'] ?? 'Unknown Drop';
              final artist = drop['artist'] ?? 'Unknown Artist';
              final imageUrl = drop['coverImageUrl'] ?? '';

              return GestureDetector(
                onTap: () => _handleExclusiveDropTap(drop),
                child: Container(
                  width: 120,
                  height: 150,
                  margin: EdgeInsets.only(right: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isSuperfan ? Color(0xFF20CF46).withOpacity(0.3) : Colors.transparent,
                      width: 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Cover image
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: imageUrl.isNotEmpty
                            ? Image.network(
                          imageUrl,
                          width: 120,
                          height: 150,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 120,
                                height: 150,
                                color: Colors.grey[800],
                                child: Icon(Icons.music_note,
                                    color: Colors.white, size: 24),
                              ),
                        )
                            : Container(
                          width: 120,
                          height: 150,
                          color: Colors.grey[800],
                          child: Icon(Icons.music_note,
                              color: Colors.white, size: 24),
                        ),
                      ),
                      // Gradient overlay for text readability
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(14),
                              bottomRight: Radius.circular(14),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.7),
                              ],
                            ),
                          ),
                          padding: EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2),
                              Text(
                                artist,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Action indicator
                      if (_isSuperfan) ...[
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Color(0xFF20CF46),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.play_arrow,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ] else ...[
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Color(0xFFEC8136),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.monetization_on, color: Colors.white, size: 10),
                                SizedBox(width: 2),
                                Text(
                                  '1',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
