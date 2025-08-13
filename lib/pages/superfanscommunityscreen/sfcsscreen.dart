import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'ask_me_anything_screen.dart';
import '../album.dart';
import 'community_chatroom.dart';
import 'collectibles_page.dart';
import 'collectible_payment_page.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math' as math;
import '../buy_superfan/superfandescription.dart';
import 'comment_cache_service.dart';
import 'community_chat_list_item.dart';
import '../report.dart';

class SfcsContent extends StatefulWidget {
  final String? artistId;
  final String? artistImage;
  final String? artistName;
  final bool superFanMode;
  const SfcsContent({
    Key? key,
    this.artistId,
    this.artistImage,
    this.artistName,
    this.superFanMode = false,
  }) : super(key: key);

  @override
  State<SfcsContent> createState() => _SfcsContentState();
}

class _SfcsContentState extends State<SfcsContent> {
  late CosmosRestService cosmosRestService;
  String artistName = '';
  String artistImage = '';
  int? _selectedPollIndex;
  List<Map<String, dynamic>> _pollSongs = [];
  bool _isLoadingPoll = true;
  Map<String, dynamic>? latestCollectible;
  Map<String, dynamic>? latestCollectibleDoc;
  final List<String> postImages = [
    'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4',
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb',
    'https://images.unsplash.com/photo-1465101046530-73398c7f28ca',
    'https://images.unsplash.com/photo-1470770841072-f978cf4d019e',
    'https://images.unsplash.com/photo-1465101178521-c1a9136a3b99',
    'https://images.unsplash.com/photo-1465101046530-73398c7f28ca',
    'https://images.unsplash.com/photo-1506744038136-46273834b3fb',
    'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4',
    'https://images.unsplash.com/photo-1470770841072-f978cf4d019e',
    'https://images.unsplash.com/photo-1465101178521-c1a9136a3b99',
  ];
  bool showAllPosts = false;

  @override
  void initState() {
    super.initState();
    cosmosRestService = CosmosRestService();
    fetchArtistName();
    fetchLatestCollectible();
    fetchLatestCollectibleDoc();
    fetchPollSongs();
  }

  // Build a clustered collage of post photos (for the top section)
  Widget _buildPostsPhotosCluster(List<String> imageUrls) {
    if (imageUrls.isEmpty) return const SizedBox.shrink();
    final List<String> firstThree = imageUrls.take(3).toList();
    final List<String> mediaTypes = List.filled(imageUrls.length, 'image');

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ImageGridGalleryPage(
              mediaUrls: imageUrls,
              mediaTypes: mediaTypes,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        width: double.infinity,
        child: Center(
          child: SizedBox(
            width: 240,
            height: 160,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Left/back card
                if (firstThree.length >= 1)
                  Positioned(
                    left: 20,
                    top: 46,
                    child: Transform.rotate(
                      angle: -0.22,
                      child: Container(
                        width: 130,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(firstThree[0], fit: BoxFit.cover),
                      ),
                    ),
                  ),
                // Right/front card
                if (firstThree.length >= 2)
                  Positioned(
                    left: 100,
                    top: 8,
                    child: Transform.rotate(
                      angle: 0.18,
                      child: Container(
                        width: 132,
                        height: 100,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(firstThree[1], fit: BoxFit.cover),
                      ),
                    ),
                  ),
                // Middle highlight card
                if (firstThree.length >= 3)
                  Positioned(
                    left: 60,
                    top: 24,
                    child: Transform.rotate(
                      angle: -0.06,
                      child: Container(
                        width: 140,
                        height: 108,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(firstThree[2], fit: BoxFit.cover),
                      ),
                    ),
                  ),
                if (imageUrls.length > 3)
                  Positioned(
                    right: -6,
                    bottom: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '+${imageUrls.length - 3}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> fetchArtistName() async {
    bool hasName = widget.artistName != null && widget.artistName!.isNotEmpty;
    bool hasImage = widget.artistImage != null && widget.artistImage!.isNotEmpty;

    if (hasName && hasImage) {
      setState(() {
        artistName = widget.artistName!;
        artistImage = widget.artistImage!;
      });
      return;
    }

    String? artistId = widget.artistId;
    if (artistId == null) {
      final user = FirebaseAuth.instance.currentUser;
      artistId = user?.uid;
    }

    print('[SFCS] Fetching artist for id: ${artistId ?? 'null'}');

    if (artistId != null) {
      try {
        // Use findOne with proper partition key header
        final headers = {'x-ms-documentdb-partitionkey': '["$artistId"]'};
        final artistDoc = await cosmosRestService.findOne('artists', artistId, extraHeaders: headers);
        print('[SFCS] Fetched artist data: ${artistDoc?.toString() ?? 'null'}');

        setState(() {
          artistName = artistDoc?['stageName'] ??
              artistDoc?['artistName'] ??
              'Artist Name';
          artistImage = artistDoc?['profileImage'] ?? '';
        });
      } catch (e) {
        print('[SFCS] Error fetching artist: $e');
        setState(() {
          artistName = 'Artist Name';
          artistImage = '';
        });
      }
    } else {
      setState(() {
        artistName = 'Artist Name';
        artistImage = '';
      });
    }
  }

  Future<void> fetchLatestCollectible() async {
    if (widget.artistId == null) return;

    try {
      final result = await cosmosRestService.find('collectibles', {
        'artistId': widget.artistId
      });

      result.sort((a, b) {
        final aDropTime = _extractDateString(a['dropTime']);
        final bDropTime = _extractDateString(b['dropTime']);

        // Parse dates for proper comparison
        final aDate = DateTime.tryParse(aDropTime ?? '') ?? DateTime(1970);
        final bDate = DateTime.tryParse(bDropTime ?? '') ?? DateTime(1970);

        return bDate.compareTo(aDate); // Newest first
      });

      if (result.isNotEmpty) {
        setState(() {
          latestCollectible = result.first;
        });
      } else {
        print('[SFCS] No collectibles found for artist: ${widget.artistId}');
      }
    } catch (e) {
      print('[SFCS] Error fetching latest collectible: $e');
    }
  }

  Future<void> fetchLatestCollectibleDoc() async {
    try {
      final allCollectibles = await cosmosRestService.find('collectibles', {});

      if (allCollectibles.isNotEmpty) {
        allCollectibles.sort((a, b) {
          final aCreatedAt = _extractDateString(a['createdAt']);
          final bCreatedAt = _extractDateString(b['createdAt']);

          // Parse dates for proper comparison
          final aDate = DateTime.tryParse(aCreatedAt ?? '') ?? DateTime(1970);
          final bDate = DateTime.tryParse(bCreatedAt ?? '') ?? DateTime(1970);

          return bDate.compareTo(aDate); // Newest first
        });

        setState(() {
          latestCollectibleDoc = allCollectibles.first;
        });
      } else {
        print('[SFCS] No collectibles found');
        setState(() {
          latestCollectibleDoc = null;
        });
      }
    } catch (e) {
      print('[SFCS] Error fetching latest collectible doc: $e');
      setState(() {
        latestCollectibleDoc = null;
      });
    }
  }

  Future<void> fetchPollSongs() async {
    if (widget.artistId == null) return;

    try {
      print('[SFCS] Fetching poll songs for artist: ${widget.artistId}');
      
      // Get artist name for querying
      String? artistName = widget.artistName;
      if (artistName == null && widget.artistId != null) {
        try {
          final artists = await cosmosRestService.find('artists', {
            'id': widget.artistId,
          });
          if (artists.isNotEmpty) {
            final artistData = artists.first;
            artistName = _safeGetString(artistData['displayName']) ?? 
                        _safeGetString(artistData['artistName']) ?? 
                        _safeGetString(artistData['name']);
          }
        } catch (e) {
          print('[SFCS] Error fetching artist name: $e');
        }
      }

      // Fetch song stats for this artist from artistSongStats collection
      final songStats = await cosmosRestService.find('artistSongStats', {
        'username': artistName ?? widget.artistId,
      });

      print('[SFCS] Found ${songStats.length} song stats for poll');

      if (songStats.length >= 2) {
        // Take first 2 songs for the poll
        final pollSongs = songStats.take(2).toList();
        
        // Fetch votes for this artist (filter locally for our two songs)
        final songIds = pollSongs.map((song) => song['songId'] ?? song['id']).toList();
        final allVotesForArtist = await cosmosRestService.find('poll_votes', {
          'artistId': widget.artistId,
        });

        // Calculate vote counts for each song and add song details
        final songsWithVotes = pollSongs.map((song) {
          final songId = song['songId'] ?? song['id'];
          final songVotes = allVotesForArtist.where((vote) =>
            (vote['songId']?.toString() ?? '') == (songId?.toString() ?? '')
          ).length;
          return {
            'id': songId,
            'title': song['songName'] ?? 'Unknown Song',
            'artistId': widget.artistId,
            'votes': songVotes,
            'totalListeningTime': song['totalListeningTime'] ?? 0,
            'lastPlayed': song['lastPlayed'],
            'listeners': song['listeners'] ?? {},
          };
        }).toList();

        if (mounted) {
          setState(() {
            _pollSongs = songsWithVotes;
            _isLoadingPoll = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _pollSongs = [];
            _isLoadingPoll = false;
          });
        }
      }
    } catch (e) {
      print('[SFCS] Error fetching poll songs: $e');
      if (mounted) {
        setState(() {
          _pollSongs = [];
          _isLoadingPoll = false;
        });
      }
    }
  }

  Future<void> _submitPollVote(String? songId) async {
    if (songId == null) return;

    try {
      print('[SFCS] Submitting vote for song: $songId');
      
      // Get current user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('[SFCS] No user logged in for voting');
        return;
      }

      // Create vote record
      final voteData = {
        'id': '${user.uid}_${songId}_${DateTime.now().millisecondsSinceEpoch}',
        'userId': user.uid,
        'songId': songId?.toString(),
        'artistId': widget.artistId,
        'artistName': widget.artistName,
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Insert vote into database
      await cosmosRestService.insertOne('poll_votes', voteData);
      
      // Refresh poll data
      await fetchPollSongs();
      
      print('[SFCS] Vote submitted successfully');
    } catch (e) {
      print('[SFCS] Error submitting vote: $e');
    }
  }

// Helper method to extract date string from various formats
  String? _extractDateString(dynamic dateField) {
    if (dateField == null) return null;

    if (dateField is String) {
      return dateField;
    } else if (dateField is Map) {
      // Handle MongoDB date format: { "$date": "2023-01-01T00:00:00.000Z" }
      return dateField['\$date']?.toString() ??
          dateField['date']?.toString() ??
          dateField.toString();
    }

    return dateField.toString();
  }


// Add these helper methods to your _SfcsContentState class

// Helper method to safely extract string values
  String _safeGetString(dynamic value, {String defaultValue = ''}) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    if (value is Map) {
      return value.toString();
    }
    return value.toString();
  }

// Helper method to safely extract list values
  List<String> _safeGetStringList(dynamic value, {List<String> defaultValue = const []}) {
    if (value == null) return defaultValue;
    if (value is List) {
      return value.map((item) => _safeGetString(item)).toList();
    }
    if (value is String && value.isNotEmpty) {
      return [value];
    }
    return defaultValue;
  }

// Fix the _fetchPosts method
  Future<List<dynamic>> _fetchPosts() async {
    if (widget.artistId == null || !mounted) return [];

    try {
      print('[SFCS][DEBUG] Fetching posts for artistId: ${widget.artistId}');
      print('[SFCS][DEBUG] ArtistId type: ${widget.artistId.runtimeType}');

      // Get all posts
      final allPosts = await cosmosRestService.find('posts');
      print('[SFCS][DEBUG] Total posts in database: ${allPosts.length}');

      // Check if widget is still mounted before proceeding
      if (!mounted) return [];

      // Extract the target artist ID safely
      String? targetArtistId = _safeGetString(widget.artistId);

      print('[SFCS][DEBUG] Extracted targetArtistId: "$targetArtistId"');

      if (targetArtistId.isEmpty) {
        print('[SFCS][DEBUG] No valid artistId found');
        return [];
      }

      // Filter posts for the specific artist
      final filteredPosts = allPosts.where((post) {
        final postArtistId = _safeGetString(post['artistId']);
        return postArtistId == targetArtistId;
      }).toList();

      print('[SFCS][DEBUG] Found ${filteredPosts.length} posts for artist $targetArtistId');

      // Log each post's visibility for debugging
      for (int i = 0; i < filteredPosts.length; i++) {
        final post = filteredPosts[i];
        print('[SFCS][DEBUG] Post ${i + 1}: id=${post['id']}, visibility=${post['visibility']}, title=${post['title']}');
      }

      // Process each post to ensure proper data types
      final processedPosts = filteredPosts.map((post) {
        final processedPost = Map<String, dynamic>.from(post);

        // Ensure mediaUrls is a List<String>
        final rawMediaUrls = post['mediaUrls'];
        if (rawMediaUrls is List) {
          processedPost['mediaUrls'] = _safeGetStringList(rawMediaUrls);
        } else if (post['imageUrl'] != null) {
          processedPost['mediaUrls'] = [_safeGetString(post['imageUrl'])];
        } else {
          processedPost['mediaUrls'] = <String>[];
        }

        // Ensure mediaTypes is a List<String>
        final rawMediaTypes = post['mediaTypes'];
        if (rawMediaTypes is List) {
          processedPost['mediaTypes'] = _safeGetStringList(rawMediaTypes);
        } else if (post['mediaType'] != null) {
          processedPost['mediaTypes'] = [_safeGetString(post['mediaType'])];
        } else {
          processedPost['mediaTypes'] = <String>[];
        }

        // Ensure other string fields are properly typed
        processedPost['title'] = _safeGetString(post['title']);
        processedPost['description'] = _safeGetString(post['description']);
        processedPost['caption'] = _safeGetString(post['caption']);
        processedPost['artistName'] = _safeGetString(post['artistName'], defaultValue: 'Unknown Artist');
        processedPost['visibility'] = _safeGetString(post['visibility'], defaultValue: 'Everyone');

        return processedPost;
      }).toList();

      // Sort by createdAt in descending order (newest first)
      processedPosts.sort((a, b) {
        try {
          final aCreatedAt = a['createdAt'];
          final bCreatedAt = b['createdAt'];

          // Handle different createdAt formats
          DateTime aTime = DateTime(1970);
          DateTime bTime = DateTime(1970);

          // Parse a's createdAt
          if (aCreatedAt is Map) {
            if (aCreatedAt['_seconds'] != null) {
              // Firestore timestamp format
              aTime = DateTime.fromMillisecondsSinceEpoch(
                  (aCreatedAt['_seconds'] as int) * 1000 +
                      ((aCreatedAt['_nanoseconds'] as int?) ?? 0) ~/ 1000000
              );
            } else if (aCreatedAt['\$date'] != null) {
              // Cosmos DB date format: {"\$date": "ISO_DATE_STRING"}
              final dateStr = aCreatedAt['\$date'];
              if (dateStr is String) {
                aTime = DateTime.tryParse(dateStr) ?? DateTime(1970);
              }
            }
          } else if (aCreatedAt is String) {
            aTime = DateTime.tryParse(aCreatedAt) ?? DateTime(1970);
          }

          // Parse b's createdAt
          if (bCreatedAt is Map) {
            if (bCreatedAt['_seconds'] != null) {
              // Firestore timestamp format
              bTime = DateTime.fromMillisecondsSinceEpoch(
                  (bCreatedAt['_seconds'] as int) * 1000 +
                      ((bCreatedAt['_nanoseconds'] as int?) ?? 0) ~/ 1000000
              );
            } else if (bCreatedAt['\$date'] != null) {
              // Cosmos DB date format: {"\$date": "ISO_DATE_STRING"}
              final dateStr = bCreatedAt['\$date'];
              if (dateStr is String) {
                bTime = DateTime.tryParse(dateStr) ?? DateTime(1970);
              }
            }
          } else if (bCreatedAt is String) {
            bTime = DateTime.tryParse(bCreatedAt) ?? DateTime(1970);
          }

          return bTime.compareTo(aTime);
        } catch (e) {
          print('[SFCS][ERROR] Error sorting posts: $e');
          return 0;
        }
      });

      print('[SFCS][DEBUG] ✅ Returning ${processedPosts.length} sorted posts');
      return processedPosts;
    } catch (e, stackTrace) {
      print('[SFCS][ERROR] Error fetching posts: $e');
      print('[SFCS][ERROR] Stack trace: $stackTrace');
      return [];
    }
  }



  Future<List<dynamic>> _fetchPolls() async {
    final url =
        '${cosmosRestService.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/community_polls/docs';
    String query = 'SELECT * FROM c';
    if (widget.superFanMode) {
      query += ' WHERE c.visibility = "SuperFans only"';
    } else {
      query += ' WHERE c.visibility = "Everyone"';
    }
    final body = {'query': query, 'parameters': []};
    final result = await cosmosRestService.queryCosmos(
        url: url, method: 'POST', body: body);
    return result['Documents'] as List<dynamic>? ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: double.infinity), // Allow scrolling only when needed
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Community Chat Section
                    if (widget.artistId != null)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Community Chat',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.0,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            CommunityChatList(
                              artistId: widget.artistId!,
                              artistName: artistName,
                              artistImage: artistImage,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (widget.superFanMode)
                      Container(
                        width: double.infinity,
                        height: 160,
                        color: Colors.grey[300],
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(width: 24),
                            CircleAvatar(
                              radius: 36,
                              backgroundImage: artistImage.isNotEmpty
                                  ? NetworkImage(artistImage)
                                  : null,
                              backgroundColor: Colors.grey[500],
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    artistName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Member since Apr 2025 | Valid till Apr 2026',
                                    style: TextStyle(fontSize: 15, color: Colors.black87),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.grey[600],
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Joined',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16),
                              ),
                            ),
                            const SizedBox(width: 24),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),

                    Builder(
                      builder: (context) {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                            child: Text('Please log in to see posts.'),
                          );
                        }
                        return FutureBuilder<List<dynamic>>(
                          future: _fetchPosts(),
                          builder: (context, postSnapshot) {
                            if (postSnapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (postSnapshot.hasError) {
                              return Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text('Post query error: ${postSnapshot.error}'),
                              );
                            }
                            final posts = postSnapshot.data ?? [];
                            print('[SFCS][DEBUG] Total posts fetched: ${posts.length}');
                            print('[SFCS][DEBUG] SuperFan mode: ${widget.superFanMode}');

                            // Log each post's visibility before filtering
                            for (int i = 0; i < posts.length; i++) {
                              final post = posts[i];
                              print('[SFCS][DEBUG] Post $i: id=${post['id']}, visibility="${post['visibility']}", title="${post['title']}", artistId=${post['artistId']}');
                            }

                            final filteredPosts = posts.where((data) {
                              final visibility = _safeGetString(data['visibility']);
                              final postArtistId = _safeGetString(data['artistId']);

                              // Skip if post is not for the current artist
                              if (postArtistId != widget.artistId) {
                                return false;
                              }

                              // If visibility is not set, default to 'Everyone'
                              if (visibility.isEmpty) {
                                return true;
                              }

                              // Superfan can see all posts
                              if (widget.superFanMode) {
                                return true;
                              }

                              // Non-superfan can only see 'Everyone' posts
                              return visibility == 'Everyone';
                            }).toList();

                            print('[SFCS][DEBUG] Filtered posts count: ${filteredPosts.length}');

                            // Log each filtered post
                            for (int i = 0; i < filteredPosts.length; i++) {
                              final post = filteredPosts[i];
                              print('[SFCS][DEBUG] Filtered Post $i: id=${post['id']}, visibility="${post['visibility']}", title="${post['title']}"');
                            }

                            if (filteredPosts.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                                child: Text('No posts available.'),
                              );
                            }
                            // Build top clustered collage of all post images (like Figma)
                            final allImages = <String>[];
                            final allTypes = <String>[];
                            for (final p in filteredPosts) {
                              final urls = (p['mediaUrls'] as List?)?.cast() ?? const [];
                              final types = (p['mediaTypes'] as List?)?.cast() ??
                                  List.filled(urls.length, 'image');
                              for (int i = 0; i < urls.length; i++) {
                                if (urls[i] != null && urls[i].toString().isNotEmpty) {
                                  allImages.add(urls[i].toString());
                                  allTypes.add(i < types.length ? types[i].toString() : 'image');
                                }
                              }
                            }

                            // Only show text posts below; photos/videos go into the collage above
                            final displayPosts = filteredPosts.where((p) {
                              final title = (p['title'] ?? '').toString().trim();
                              final desc = (p['description'] ?? '').toString().trim();
                              final caption = (p['caption'] ?? '').toString().trim();
                              return title.isNotEmpty || desc.isNotEmpty || caption.isNotEmpty;
                            }).toList();

                            return Column(
                              children: [
                                if (allImages.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  _buildPostsPhotosCluster(allImages),
                                  const SizedBox(height: 8),
                                ],
                                ...displayPosts.map((data) {
                                  final postData = Map<String, dynamic>.from(data);
                                  postData['artistId'] = widget.artistId;
                                  postData['superFanMode'] = widget.superFanMode;

                                  final rawMediaUrls = postData['mediaUrls'];
                                  if (rawMediaUrls is! List || rawMediaUrls.isEmpty) {
                                    if (postData['imageUrl'] != null &&
                                        (postData['imageUrl'] as String).isNotEmpty) {
                                      postData['mediaUrls'] = [postData['imageUrl']];
                                    } else {
                                      postData['mediaUrls'] = <String>[];
                                    }
                                  }

                                  final rawMediaTypes = postData['mediaTypes'];
                                  if (rawMediaTypes is! List || rawMediaTypes.isEmpty) {
                                    if (postData['mediaType'] != null &&
                                        (postData['mediaType'] as String).isNotEmpty) {
                                      postData['mediaTypes'] = [postData['mediaType']];
                                    } else {
                                      postData['mediaTypes'] = <String>[];
                                    }
                                  }

                                  return _PostCard(
                                    postData: postData,
                                    superFanMode: widget.superFanMode,
                                    suppressMedia: true, // don't repeat media; added to collage
                                  );
                                }).toList(),
                              ],
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (widget.superFanMode)
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => MusicPlayerScreen(
                                title: 'Curated Playlist',
                                artist: artistName,
                                coverUrl: '',
                                musicFileUrl: '',
                                artistId: widget.artistId,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.playlist_play,
                                    color: Colors.black, size: 32),
                              ),
                              const SizedBox(width: 16),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Curated Playlist',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Colors.black)),
                                    Text('12 tracks',
                                        style: TextStyle(
                                            color: Colors.grey, fontSize: 14)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.play_arrow,
                                  color: Colors.black, size: 32),
                            ],
                          ),
                        ),
                      ),
                    if (widget.superFanMode) const SizedBox(height: 16),
                    // New Drop Section
                    if (widget.superFanMode && latestCollectible != null)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            // Speech bubble icon
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.lightBlue[300],
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Icons.chat_bubble_outline,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Text content
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'New Drop',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const Text(
                                    'Limited Edition',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Claim Now button
                            GestureDetector(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => CollectiblePaymentPage(
                                      imageUrl: latestCollectible!['mediaUrl'] ?? '',
                                      title: latestCollectible!['name'] ?? 'Limited Edition',
                                      artistName: artistName,
                                      itemPrice: (latestCollectible!['price'] ?? 0).toDouble(),
                                      tax: ((latestCollectible!['price'] ?? 0) * 0.1).toDouble(),
                                      shipping: 12.6,
                                      total: ((latestCollectible!['price'] ?? 0) * 1.1 + 12.6).toDouble(),
                                      id: latestCollectible!['id'],
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.pink,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Claim Now',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Dynamic Poll Section
                    if (widget.superFanMode)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Which song you love the most?',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_isLoadingPoll)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_pollSongs.length >= 2)
                              ..._pollSongs.asMap().entries.map((entry) {
                                final index = entry.key;
                                final song = entry.value;
                                final songName = _safeGetString(song['title']) ?? 'Unknown Song';
                                final votes = (song['votes'] ?? 0) as int;
                                final totalVotes = _pollSongs.fold<int>(0, (sum, s) => sum + ((s['votes'] ?? 0) as int));
                                final percentage = totalVotes > 0 ? votes / totalVotes : 0.0;
                                final listeningTime = (song['totalListeningTime'] ?? 0) as int;
                                
                                return _PollOption(
                                  selected: _selectedPollIndex == index,
                                  label: songName,
                                  percent: percentage,
                                  color: index == 0 ? const Color(0xFFB5EAD7) : const Color(0xFFFFDAC1),
                                  onTap: () async {
                                    // Optimistic UI: update local vote counts immediately
                                    setState(() {
                                      _selectedPollIndex = index;
                                      final updated = _pollSongs.map((s) => Map<String, dynamic>.from(s)).toList();
                                      final int currentIndexVotes = (updated[index]['votes'] ?? 0) as int;
                                      updated[index]['votes'] = currentIndexVotes + 1;
                                      _pollSongs = updated;
                                    });
                                    
                                    // Persist vote and then refresh counts from backend
                                    await _submitPollVote(song['id']);
                                    await fetchPollSongs();
                                  },
                                );
                              }).toList()
                            else
                              const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text(
                                  'No songs available for poll',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                    fontStyle: FontStyle.italic,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        ),
                      ),
                                         const SizedBox(height: 100),
                   ],
                 ),
               ),
             ),
           ),

           // Fixed bottom: Interactive Options Section
          if (widget.superFanMode)
            SafeArea(
              top: false,
              child: Container(
                color: Colors.black,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    // Live Option
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => AskMeAnythingScreen(
                                artistId: widget.artistId!,
                                showBottomNav: false,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.pink[100],
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.pink,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Live',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Chatroom Option
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => CommunityChatRoom(
                                artistId: widget.artistId!,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.blue[100],
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: const Icon(
                                  Icons.chat_bubble_outline,
                                  color: Colors.blue,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Chatroom',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Collectibles Option
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => CollectiblesPage(
                                artistId: widget.artistId!,
                                showBottomNav: false,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.orange[100],
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: const Icon(
                                  Icons.card_giftcard_outlined,
                                  color: Colors.orange,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Collectibles',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PollOption extends StatelessWidget {
  final bool selected;
  final String label;
  final double percent;
  final Color color;
  final VoidCallback? onTap;
  const _PollOption({
    required this.selected,
    required this.label,
    required this.percent,
    this.color = const Color(0xFF00B8D9),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        height: 28,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Stack(
          children: [
            FractionallySizedBox(
              widthFactor: percent,
              child: Container(
                decoration: BoxDecoration(
                  color: color.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              height: 28,
              child: Row(
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: selected,
                    onChanged: (_) => onTap?.call(),
                    activeColor: Colors.black,
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                          fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${(percent * 100).round()}%',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: color,
                        fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CosmosPollCard extends StatefulWidget {
  final Map<String, dynamic> pollData;
  final String userId;
  final bool isSuperfan;
  final CosmosRestService cosmosRestService;

  const _CosmosPollCard({
    Key? key,
    required this.pollData,
    required this.userId,
    required this.isSuperfan,
    required this.cosmosRestService,
  }) : super(key: key);

  @override
  State<_CosmosPollCard> createState() => _CosmosPollCardState();
}

class _CosmosPollCardState extends State<_CosmosPollCard>
    with SingleTickerProviderStateMixin {
  int? _selectedOption;
  bool _isSubmitting = false;
  late List options;
  late List votes;
  late List pastelColors;
  late DateTime deadline;
  late bool pollEnded;
  late bool hasVoted;
  late int? userVoteIndex;

  @override
  void initState() {
    super.initState();
    pastelColors = [
      Color(0xFFB5EAD7),
      Color(0xFFFFDAC1),
      Color(0xFFFFB7B2),
      Color(0xFFB5D6EA),
      Color(0xFFFFE1E1),
      Color(0xFFF7D6E0),
      Color(0xFFF9F7CF),
    ];
    _initPollData();
  }

  void _initPollData() {
    final poll = widget.pollData;
    final rawOptions = poll['options'];
    options = rawOptions is List
        ? rawOptions
        : (rawOptions is Map ? rawOptions.values.toList() : []);
    final rawVotes = poll['votes'];
    votes = rawVotes is List
        ? rawVotes
        : (rawVotes is Map
        ? rawVotes.values.toList()
        : List.filled(options.length, 0));
    if (votes.length < options.length) {
      votes = List.from(votes)
        ..addAll(List.filled(options.length - votes.length, 0));
    } else if (votes.length > options.length) {
      votes = votes.sublist(0, options.length);
    }
    deadline = DateTime.parse(poll['deadline']);
    pollEnded = DateTime.now().isAfter(deadline);
    Map? userVotes = poll['userVotes'] as Map?;
    userVoteIndex = userVotes != null && userVotes.containsKey(widget.userId)
        ? userVotes[widget.userId] as int?
        : null;
    hasVoted = userVoteIndex != null;
    _selectedOption = hasVoted ? userVoteIndex : null;
  }

  Future<void> _submitVote(int optionIndex) async {
    setState(() {
      _isSubmitting = true;
      _selectedOption = optionIndex;
    });
    Map<String, dynamic> poll = Map.from(widget.pollData);
    Map<String, dynamic> userVotes = Map.from(poll['userVotes'] ?? {});
    List<dynamic> newVotes =
    List.from(poll['votes'] ?? List.filled(options.length, 0));
    if (userVotes.containsKey(widget.userId)) {
      int prev = userVotes[widget.userId];
      if (prev >= 0 && prev < newVotes.length)
        newVotes[prev] = (newVotes[prev] as int) - 1;
    }
    userVotes[widget.userId] = optionIndex;
    newVotes[optionIndex] = (newVotes[optionIndex] as int) + 1;
    await widget.cosmosRestService.updateOne('community_polls', poll['id'], {
      r'$set': {'votes': newVotes, 'userVotes': userVotes}
    });
    setState(() {
      votes = newVotes;
      hasVoted = true;
      _isSubmitting = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Your vote has been recorded!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.pollData;
    final rawOptions = poll['options'];
    options = rawOptions is List
        ? rawOptions
        : (rawOptions is Map ? rawOptions.values.toList() : []);
    final rawVotes = poll['votes'];
    votes = rawVotes is List
        ? rawVotes
        : (rawVotes is Map
        ? rawVotes.values.toList()
        : List.filled(options.length, 0));
    if (votes.length < options.length) {
      votes = List.from(votes)
        ..addAll(List.filled(options.length - votes.length, 0));
    } else if (votes.length > options.length) {
      votes = votes.sublist(0, options.length);
    }
    deadline = DateTime.parse(poll['deadline']);
    pollEnded = DateTime.now().isAfter(deadline);
    Map? userVotes = poll['userVotes'] as Map?;
    userVoteIndex = userVotes != null && userVotes.containsKey(widget.userId)
        ? userVotes[widget.userId] as int?
        : null;
    hasVoted = userVoteIndex != null;
    int totalVotes = votes.fold(0, (a, b) => a + (b as int));
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              poll['question'] ?? '',
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black),
            ),
            const SizedBox(height: 8),
            ...List.generate(options.length, (i) {
              final percent =
              totalVotes > 0 ? (votes[i] as int) / totalVotes : 0.0;
              final isSelected = _selectedOption == i;
              final color = pastelColors[i % pastelColors.length];
              return _PollOption(
                selected: isSelected,
                label: options[i].toString(),
                percent: percent,
                color: color,
                onTap: (!pollEnded &&
                    !_isSubmitting &&
                    (!hasVoted || (hasVoted && !pollEnded)))
                    ? () => _submitVote(i)
                    : null,
              );
            }),
            const SizedBox(height: 6),
            if (!pollEnded)
              Text(
                'Deadline: ${DateFormat('MMM d, yyyy h:mm a').format(deadline)}',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            if (pollEnded)
              Text(
                'Poll ended. Final results shown.',
                style: const TextStyle(fontSize: 11, color: Colors.pink),
              ),
          ],
        ),
      ),
    );
  }
}

class _PostCard extends StatefulWidget {
  final Map<String, dynamic> postData;
  final bool superFanMode;
  final bool suppressMedia;

  const _PostCard({
    Key? key,
    required this.postData,
    this.superFanMode = false,
    this.suppressMedia = false,
  }) : super(key: key);

  @override
  _PostCardState createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _showVideo = false;
  bool _isVideoExpanded = false;
  double? _videoNaturalHeight;
  bool _showEmojiPicker = false;
  OverlayEntry? _emojiOverlay;
  Map<String, dynamic> reactions = {};
  String? userReaction;
  bool _showComments = false;
  bool _isEmojiPickerOpen = false;
  String? _replyToCommentId;
  String? _replyToCommentUsername;
  String? _editingCommentId;
  String _editingCommentText = '';
  late CosmosRestService cosmosRestService;
  final List<String> emojiSet = [
    '❤️', '🔥', '😍', '👏', '🎉', '😮', '😂', '👍'
  ];

  // Helper method to safely extract string values
  String _safeGetString(dynamic value, {String defaultValue = ''}) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    if (value is Map) {
      return value.toString();
    }
    return value.toString();
  }

  // Helper method to safely extract list of strings
  List<String> _safeGetStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((e) => _safeGetString(e)).whereType<String>().toList();
    }
    if (value is String) {
      return [value].whereType<String>().toList();
    }
    return [];
  }

  // Helper method to calculate video height
  double _getVideoHeight() {
    if (!_isVideoExpanded) {
      return 400.0; // Default collapsed height
    }
    if (_videoNaturalHeight != null) {
      return _videoNaturalHeight!;
    }
    if (_videoController != null && _isVideoInitialized) {
      final screenWidth = MediaQuery.of(context).size.width - 24; // Account for padding
      final aspectRatio = _videoController!.value.aspectRatio;
      _videoNaturalHeight = screenWidth / aspectRatio;
      return _videoNaturalHeight!;
    }
    return 400.0; // Fallback
  }

  // Helper method to toggle video expansion
  void _toggleVideoExpansion() {
    setState(() {
      _isVideoExpanded = !_isVideoExpanded;
    });
  }

  @override
  void initState() {
    super.initState();
    cosmosRestService = CosmosRestService();
    _fetchReactions();
    _fetchComments();

    // Initialize video controller immediately for video posts
    if (widget.postData['mediaUrls'] != null &&
        widget.postData['mediaUrls'].isNotEmpty &&
        widget.postData['mediaTypes'] != null &&
        widget.postData['mediaTypes'].isNotEmpty &&
        widget.postData['mediaTypes'][0] == 'video') {
      _videoController = VideoPlayerController.network(widget.postData['mediaUrls'][0]);
      _videoController!.initialize().then((_) {
        if (mounted) {
          setState(() {
            _isVideoInitialized = true;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _removeEmojiOverlay();
    super.dispose();
  }

  Future<void> _fetchReactions() async {
    if (widget.postData['id'] == null || !mounted) return;

    try {
      final postDoc = await cosmosRestService.findOne('posts', widget.postData['id']!);

      if (!mounted) return;

      if (postDoc != null && postDoc['reactions'] != null) {
        setState(() {
          reactions = Map<String, dynamic>.from(postDoc['reactions']);
        });
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user != null && reactions.containsKey(user.uid)) {
        if (!mounted) return;
        setState(() {
          userReaction = reactions[user.uid];
        });
      } else {
        if (!mounted) return;
        setState(() {
          userReaction = null;
        });
      }
    } catch (e) {
      print('[PostCard] Error fetching reactions: $e');
    }
  }

  Future<void> _setReaction(String? emoji) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || widget.postData['id'] == null) return;

    final postDoc = await cosmosRestService.findOne('posts', widget.postData['id']!);
    if (postDoc == null) return;

    Map<String, dynamic> newReactions = Map<String, dynamic>.from(postDoc['reactions'] ?? {});

    if (emoji == null) {
      newReactions.remove(user.uid);
    } else {
      newReactions[user.uid] = emoji;
    }

    await cosmosRestService.updateOne('posts', widget.postData['id']!, {
      r'$set': {'reactions': newReactions}
    });

    setState(() {
      reactions = newReactions;
      userReaction = emoji;
    });
  }

  void _showEmojiPickerPopup(BuildContext context, RenderBox postBox) {
    _removeEmojiOverlay();
    final Offset postPosition = postBox.localToGlobal(Offset.zero);
    final Size postSize = postBox.size;

    setState(() {
      _isEmojiPickerOpen = true;
    });

    _emojiOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeEmojiOverlay,
              child: Container(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: postPosition.dx + 20,
            top: postPosition.dy + postSize.height - 80,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: emojiSet.map((emoji) {
                    return GestureDetector(
                      onTap: () {
                        _setReaction(emoji == userReaction ? null : emoji);
                        _removeEmojiOverlay();
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: emoji == userReaction
                              ? Colors.yellow[200]
                              : Colors.transparent,
                        ),
                        child: Text(emoji, style: TextStyle(fontSize: 20)),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context)?.insert(_emojiOverlay!);
  }

  void _removeEmojiOverlay() {
    _emojiOverlay?.remove();
    _emojiOverlay = null;
    setState(() {
      _isEmojiPickerOpen = false;
    });
  }

  Map<String, int> _reactionCounts() {
    Map<String, int> counts = {for (var emoji in emojiSet) emoji: 0};
    reactions.forEach((_, emoji) {
      if (emojiSet.contains(emoji)) {
        counts[emoji] = (counts[emoji] ?? 0) + 1;
      }
    });
    return counts;
  }

  Widget _buildImageCollage(List<String> imageUrls, List<String> mediaTypes) {
    if (imageUrls.isEmpty || mediaTypes.isEmpty) return const SizedBox.shrink();

    // Create a clustered layout similar to Figma design
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ImageGridGalleryPage(
              mediaUrls: imageUrls,
              mediaTypes: mediaTypes,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: SizedBox(
          width: 220,
          height: 160,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (imageUrls.length >= 1)
                Positioned(
                  left: 10,
                  top: 50,
                  child: Transform.rotate(
                    angle: -0.22,
                    child: Container(
                      width: 120,
                      height: 88,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.35),
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.network(imageUrls[0], fit: BoxFit.cover),
                    ),
                  ),
                ),
              if (imageUrls.length >= 2)
                Positioned(
                  left: 92,
                  top: 10,
                  child: Transform.rotate(
                    angle: 0.18,
                    child: Container(
                      width: 122,
                      height: 92,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.35),
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.network(imageUrls[1], fit: BoxFit.cover),
                    ),
                  ),
                ),
              if (imageUrls.length >= 3)
                Positioned(
                  left: 54,
                  top: 28,
                  child: Transform.rotate(
                    angle: -0.06,
                    child: Container(
                      width: 128,
                      height: 96,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.35),
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.network(imageUrls[2], fit: BoxFit.cover),
                    ),
                  ),
                ),
              if (imageUrls.length > 3)
                Positioned(
                  right: -6,
                  bottom: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '+${imageUrls.length - 3}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _fetchComments() async {
    try {
      final postId = widget.postData['id'];
      if (postId == null) return [];

      print('[COMMENTS][DEBUG] Fetching comments for post: $postId');

      // Get the post containing all comments
      final post = await cosmosRestService.findOne('posts', postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$postId"]'
      });

      if (post == null) {
        print('[COMMENTS][DEBUG] Post not found: $postId');
        return [];
      }

      // Extract comments from the post's nested comments object
      final commentsMap = Map<String, dynamic>.from(post['comments'] ?? {});
      print('[COMMENTS][DEBUG] Found ${commentsMap.length} total comments in post');

      // Convert the comments map to a list and filter out replies (parentId != null)
      final topLevelComments = <Map<String, dynamic>>[];

      commentsMap.forEach((commentId, commentData) {
        final comment = Map<String, dynamic>.from(commentData);

        // Only include top-level comments (replies are handled by _RepliesList)
        if (comment['parentId'] == null) {
          topLevelComments.add(comment);
        }
      });

      // Sort by timestamp (newest first for main comments)
      topLevelComments.sort((a, b) {
        final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime(1970);
        return bTime.compareTo(aTime); // Newest first
      });

      print('[COMMENTS][DEBUG] Extracted ${topLevelComments.length} top-level comments');
      return topLevelComments;

    } catch (e) {
      print('[COMMENTS][ERROR] Error fetching comments: $e');
      return [];
    }
  }

  List<Map<String, dynamic>> _extractCommentsFromMap(Map<String, dynamic> commentsMap) {
    final comments = <Map<String, dynamic>>[];

    // Convert the comments map to a list and filter out replies (parentId != null)
    commentsMap.forEach((commentId, commentData) {
      final comment = Map<String, dynamic>.from(commentData);

      // Only include top-level comments (replies are handled by _RepliesList)
      if (comment['parentId'] == null) {
        comments.add(comment);
      }
    });

    // Sort by timestamp (newest first for main comments)
    comments.sort((a, b) {
      final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime(1970);
      final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime(1970);
      return bTime.compareTo(aTime);
    });

    print('[COMMENTS][DEBUG] Extracted ${comments.length} top-level comments');
    return comments;
  }

  Future<void> _deleteComment(String postId, String commentId) async {
    try {
      print('[COMMENT][DEBUG] Deleting comment: $commentId from post: $postId');

      final post = await cosmosRestService.findOne('posts', postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$postId"]'
      });

      if (post == null) {
        throw Exception('Post not found: $postId');
      }

      final currentComments = Map<String, dynamic>.from(post['comments'] ?? {});
      print('[COMMENT][DEBUG] Current comments before delete: ${currentComments.keys.toList()}');

      // Find the comment to delete by checking both key and internal ID
      String? keyToDelete;
      currentComments.forEach((key, commentData) {
        final comment = Map<String, dynamic>.from(commentData);
        // Check if either the key matches OR the internal ID matches
        if (key == commentId || comment['id'] == commentId) {
          keyToDelete = key;
          print('[COMMENT][DEBUG] Found comment to delete with key: $key');
        }
      });

      if (keyToDelete == null) {
        print('[COMMENT][ERROR] Comment not found: $commentId');
        throw Exception('Comment not found: $commentId');
      }

      // Remove the comment using the correct key
      final removedComment = currentComments.remove(keyToDelete);
      print('[COMMENT][DEBUG] Removed comment: $removedComment');

      // Also remove any replies to this comment (check both key and internal ID)
      final commentsToRemove = <String>[];
      currentComments.forEach((key, commentData) {
        final comment = Map<String, dynamic>.from(commentData);
        // Check if parentId matches either the key or the internal ID
        if (comment['parentId'] == commentId || comment['parentId'] == keyToDelete) {
          commentsToRemove.add(key);
          print('[COMMENT][DEBUG] Found reply to remove: $key');
        }
      });

      // Remove the replies
      for (final key in commentsToRemove) {
        currentComments.remove(key);
        print('[COMMENT][DEBUG] Removed reply: $key');
      }

      // Update comment count
      final commentCount = currentComments.length;
      print('[COMMENT][DEBUG] New comment count: $commentCount');

      await cosmosRestService.updateOne('posts', postId, {
        'comments': currentComments,
        'commentCount': commentCount,
        'lastCommentAt': currentComments.isNotEmpty
            ? DateTime.now().toUtc().toIso8601String()
            : null,
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$postId"]'
      });

      // Update cache
      await CommentCacheService.cachePostComments(postId, currentComments);

      print('[COMMENT][DEBUG] ✅ Comment deleted successfully');
      print('[COMMENT][DEBUG] Remaining comments: ${currentComments.keys.toList()}');

      // Refresh the UI
      if (mounted) {
        setState(() {});
      }

    } catch (e, stackTrace) {
      print('[COMMENT][ERROR] Error deleting comment: $e');
      print('[COMMENT][ERROR] Stack trace: $stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting comment. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }





  @override
  Widget build(BuildContext context) {
    if (widget.postData.isEmpty) {
      return const SizedBox.shrink();
    }

    // Extract post data from widget.postData with type safety
    final postId = _safeGetString(widget.postData['id']);
    final title = _safeGetString(widget.postData['title']);
    final description = _safeGetString(widget.postData['description']);
    final caption = _safeGetString(widget.postData['caption']);
    final artistName = _safeGetString(widget.postData['artistName'], defaultValue: 'Artist');
    final createdAt = widget.postData['createdAt'] is String
        ? DateTime.tryParse(widget.postData['createdAt'])
        : widget.postData['createdAt'] is Map
        ? DateTime.tryParse(widget.postData['createdAt']['date'] ?? '')
        : null;

    // Safely extract mediaUrls and mediaTypes with proper type checking
    List<String> mediaUrls = [];
    List<String> mediaTypes = [];

    try {
      // Handle mediaUrls
      final rawMediaUrls = widget.postData['mediaUrls'];
      if (rawMediaUrls is List) {
        mediaUrls = rawMediaUrls.where((url) => url != null && url.toString().isNotEmpty)
            .map((url) => url.toString())
            .toList();
      } else if (rawMediaUrls is String && rawMediaUrls.isNotEmpty) {
        mediaUrls = [rawMediaUrls];
      }

      // Fallback to imageUrl if no mediaUrls found
      if (mediaUrls.isEmpty && widget.postData['imageUrl'] != null) {
        final imageUrl = widget.postData['imageUrl']?.toString() ?? '';
        if (imageUrl.isNotEmpty) {
          mediaUrls = [imageUrl];
        }
      }

      // Handle mediaTypes
      final rawMediaTypes = widget.postData['mediaTypes'];
      if (rawMediaTypes is List) {
        mediaTypes = rawMediaTypes.where((type) => type != null && type.toString().isNotEmpty)
            .map((type) => type.toString())
            .toList();
      } else if (rawMediaTypes is String && rawMediaTypes.isNotEmpty) {
        mediaTypes = [rawMediaTypes];
      } else if (widget.postData['mediaType'] != null) {
        final mediaType = _safeGetString(widget.postData['mediaType']);
        if (mediaType.isNotEmpty) {
          mediaTypes = [mediaType];
        }
      }

      // Ensure mediaUrls and mediaTypes have the same length
      if (mediaUrls.isNotEmpty && mediaTypes.isEmpty) {
        // Default to 'image' type if no types specified
        mediaTypes = List.filled(mediaUrls.length, 'image');
      } else if (mediaTypes.isNotEmpty && mediaUrls.isEmpty) {
        // If we have types but no URLs, clear types too
        mediaTypes = [];
      } else if (mediaUrls.length != mediaTypes.length) {
        // If counts don't match, take the minimum of both
        final minLength = math.min(mediaUrls.length, mediaTypes.length);
        mediaUrls = mediaUrls.sublist(0, minLength);
        mediaTypes = mediaTypes.sublist(0, minLength);
      }
    } catch (e) {
      print('[PostCard] Error processing media data: $e');
      // Ensure we have valid lists even if there was an error
      mediaUrls = mediaUrls.whereType<String>().toList();
      mediaTypes = mediaTypes.whereType<String>().toList();

      // If we have URLs but no types, default to image
      if (mediaUrls.isNotEmpty && mediaTypes.isEmpty) {
        mediaTypes = List.filled(mediaUrls.length, 'image');
      }
    }

    // Collect only image URLs for collage usage (before optional suppression)
    final List<String> collageImageUrls = <String>[];
    for (int i = 0; i < mediaUrls.length; i++) {
      final String url = mediaUrls[i];
      if (url.isEmpty) continue;
      final String type = (i < mediaTypes.length ? mediaTypes[i] : 'image').toString().toLowerCase();
      // Treat anything that is not an explicit video as image for collage
      if (!type.contains('video')) {
        collageImageUrls.add(url);
      }
    }

    // If we are suppressing media (because images go to the top collage),
    // clear media so only text + reactions/comments render here.
    if (widget.suppressMedia) {
      mediaUrls = [];
      mediaTypes = [];
    }

    final reactionCounts = _reactionCounts();
    final hasReactions = reactionCounts.values.any((count) => count > 0);
    final isSuperfanOnly = widget.superFanMode;

    // Handle multiple media case (skip when suppressMedia=true)
    if (!widget.suppressMedia && mediaUrls.length > 1) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSuperfanOnly ? Color(0xFF6C6A6A) : Color(0xFF251440),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title.isNotEmpty)
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.white,
                        height: 1.3)),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(description,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.white,
                      height: 1.4,
                      letterSpacing: 0.2,
                    )),
              ],
              if (caption.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(caption,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.white,
                      height: 1.4,
                      letterSpacing: 0.2,
                    )),
              ],
              // When suppressing raw media, still show a collage of this post's photos
              if (widget.suppressMedia && collageImageUrls.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildImageCollage(
                  collageImageUrls,
                  List<String>.filled(collageImageUrls.length, 'image'),
                ),
              ],
              if (!widget.suppressMedia) ...[
                const SizedBox(height: 12),
                _buildImageCollage(mediaUrls, mediaTypes),
              ],
              if (hasReactions || true) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () {
                        final RenderBox postBox =
                        context.findRenderObject() as RenderBox;
                        _showEmojiPickerPopup(context, postBox);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          userReaction != null
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color:
                          userReaction != null ? Colors.pink : Colors.white70,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        children: reactionCounts.entries
                            .where((e) => e.value > 0)
                            .map((entry) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(entry.key,
                                  style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 2),
                              Text('${entry.value}',
                                  style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ))
                            .toList(),
                      ),
                    ),
                    // Show comments button for everyone regardless of post visibility
                    if (true)
                      IconButton(
                        icon: Icon(Icons.mode_comment_outlined,
                            color: Colors.white70),
                        tooltip: 'Comments',
                        onPressed: () {
                          setState(() {
                            _showComments = !_showComments;
                          });
                        },
                      ),
                  ],
                ),
              ],
              // Show comments section for everyone regardless of post visibility
              if (_showComments)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF3A235A),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text('Comments',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              SizedBox(width: 8),
                            ],
                          ),
                          TextButton(
                            onPressed: () {},
                            child: Text('See all',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FutureBuilder<List<dynamic>>(
                        future: _fetchComments(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Center(child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError) {
                            return Text('Error: ${snapshot.error}',
                                style: TextStyle(color: Colors.white));
                          }
                          final comments = snapshot.data ?? [];
                          if (comments.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12.0),
                              child: Text(
                                  'No comments yet. Be the first to comment!',
                                  style: TextStyle(color: Colors.white70)),
                            );
                          }
                          return Column(
                            children: comments.map((data) {
                              final commentId = data['id'];
                              final user = FirebaseAuth.instance.currentUser;
                              final isOwn =
                                  user != null && data['userId'] == user.uid;
                              final likes =
                              List<String>.from(data['likes'] ?? []);
                              final isLiked =
                                  user != null && likes.contains(user.uid);
                              return Padding(
                                padding:
                                const EdgeInsets.symmetric(vertical: 6.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundImage: data['userImage'] !=
                                              null &&
                                              data['userImage'] != ''
                                              ? NetworkImage(data['userImage'])
                                              : null,
                                          backgroundColor: Colors.white24,
                                          child: data['userImage'] == null ||
                                              data['userImage'] == ''
                                              ? Icon(Icons.person,
                                              color: Colors.white)
                                              : null,
                                        ),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Row(
                                                      children: [
                                                        Text(data['username'] ?? 'User',
                                                            style: TextStyle(
                                                                color: Colors.white,
                                                                fontWeight:
                                                                FontWeight.bold,
                                                                fontSize: 14)),
                                                        SizedBox(width: 8),
                                                        Text(
                                                            _formatCommentTime(
                                                                data['timestamp']),
                                                            style: TextStyle(
                                                                color: Colors.white54,
                                                                fontSize: 11)),
                                                      ],
                                                    ),
                                                  ),
                                                  // Likes moved to the right end of username line
                                                  Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      IconButton(
                                                        icon: Icon(
                                                            isLiked
                                                                ? Icons.favorite
                                                                : Icons
                                                                .favorite_border,
                                                            color: isLiked
                                                                ? Colors.pink
                                                                : Colors.white54,
                                                            size: 18),
                                                        onPressed: user == null
                                                            ? null
                                                            : () async {
                                                          if (isLiked) {
                                                            await cosmosRestService
                                                                .updateOne(
                                                                'comments',
                                                                commentId,
                                                                {
                                                                  r'$pull':
                                                                  {
                                                                    'likes':
                                                                    user.uid
                                                                  }
                                                                });
                                                          } else {
                                                            await cosmosRestService
                                                                .updateOne(
                                                                'comments',
                                                                commentId,
                                                                {
                                                                  r'$push':
                                                                  {
                                                                    'likes':
                                                                    user.uid
                                                                  }
                                                                });
                                                          }
                                                          setState(
                                                                  () {}); // Refresh UI
                                                        },
                                                        tooltip: isLiked
                                                            ? 'Unlike'
                                                            : 'Like',
                                                        constraints:
                                                        BoxConstraints(),
                                                        padding: EdgeInsets.zero,
                                                      ),
                                                      Text('${likes.length}',
                                                          style: TextStyle(
                                                              color:
                                                              Colors.white70,
                                                              fontSize: 13)),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                              Text(data['text'] ?? '',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 14)),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 4,
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                children: [
                                                  TextButton(
                                                    onPressed: user == null
                                                        ? null
                                                        : () {
                                                      setState(() {
                                                        _replyToCommentId =
                                                            commentId;
                                                        _replyToCommentUsername =
                                                            data['username'] ??
                                                                'User';
                                                      });
                                                    },
                                                    child: Text('Reply',
                                                        style: TextStyle(
                                                            color: Colors.white70,
                                                            fontSize: 13)),
                                                  ),
                                                  if (isOwn) ...[
                                                    IconButton(
                                                      icon: Icon(Icons.edit,
                                                          color: Colors.white54,
                                                          size: 18),
                                                      onPressed: () {
                                                        setState(() {
                                                          _editingCommentId =
                                                              commentId;
                                                          _editingCommentText =
                                                              data['text'] ?? '';
                                                        });
                                                      },
                                                      tooltip: 'Edit',
                                                    ),
                                                    IconButton(
                                                      icon: Icon(Icons.delete, color: Colors.red[300], size: 18),
                                                      onPressed: () async {
                                                        // Show confirmation dialog
                                                        final shouldDelete = await showDialog<bool>(
                                                          context: context,
                                                          builder: (context) => AlertDialog(
                                                            title: Text('Delete Comment'),
                                                            content: Text('Are you sure you want to delete this comment?'),
                                                            actions: [
                                                              TextButton(
                                                                onPressed: () => Navigator.pop(context, false),
                                                                child: Text('Cancel'),
                                                              ),
                                                              TextButton(
                                                                onPressed: () => Navigator.pop(context, true),
                                                                child: Text('Delete', style: TextStyle(color: Colors.red)),
                                                              ),
                                                            ],
                                                          ),
                                                        );

                                                        if (shouldDelete == true) {
                                                          await _deleteComment(postId, commentId);
                                                          setState(() {}); // Refresh UI
                                                        }
                                                      },
                                                      tooltip: 'Delete',
                                                    ),
                                                    PopupMenuButton<String>(
                                                      icon: Icon(Icons.more_vert, color: Colors.white54, size: 18),
                                                      onSelected: (value) async {
                                                        if (value == 'report') {
                                                          // Show report bottom sheet
                                                          showReportBottomSheet(
                                                            context,
                                                            commentId: commentId,
                                                            postId: widget.postData['id'],
                                                            reportedUserId: data['userId'],
                                                            reportedContent: data['text'],
                                                          );
                                                        }
                                                      },
                                                      itemBuilder: (context) => [
                                                        PopupMenuItem<String>(
                                                          value: 'report',
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.flag, color: Colors.orange[300], size: 16),
                                                              SizedBox(width: 8),
                                                              Text('Report', style: TextStyle(color: Colors.orange[300])),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              _RepliesList(
                                                postId: widget.postData['id']!,
                                                parentCommentId: commentId,
                                                cosmosRestService:
                                                cosmosRestService,
                                                onReply: (replyId, username) {
                                                  setState(() {
                                                    _replyToCommentId = replyId;
                                                    _replyToCommentUsername =
                                                        username;
                                                  });
                                                },
                                                onEdit: (replyId, text) {
                                                  setState(() {
                                                    _editingCommentId = replyId;
                                                    _editingCommentText = text;
                                                  });
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      _CommentInput(
                        postId: widget.postData['id']!,
                        replyToCommentId: _replyToCommentId,
                        replyToCommentUsername: _replyToCommentUsername,
                        editingCommentId: _editingCommentId,
                        editingCommentText: _editingCommentText,
                        cosmosRestService: cosmosRestService,
                        onCancelEdit: () {
                          setState(() {
                            _editingCommentId = null;
                            _editingCommentText = '';
                            _replyToCommentId = null;
                            _replyToCommentUsername = null;
                          });
                        },
                        onSend: () {
                          setState(() {
                            _replyToCommentId = null;
                            _replyToCommentUsername = null;
                            _editingCommentId = null;
                            _editingCommentText = '';
                          });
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

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSuperfanOnly ? Color(0xFF6C6A6A) : Color(0xFF251440),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title.isNotEmpty)
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.white,
                      height: 1.3)),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(description,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.white,
                    height: 1.4,
                    letterSpacing: 0.2,
                  )),
            ],
            if (caption.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(caption,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.white,
                    height: 1.4,
                    letterSpacing: 0.2,
                  )),
            ],
            if (!widget.suppressMedia && mediaUrls.length == 1 && mediaTypes.length == 1) ...[
              const SizedBox(height: 12),
              if (mediaUrls[0].isEmpty || mediaUrls[0] == 'https://')
                Container(
                  width: double.infinity,
                  height: 300,
                  color: Colors.red[100],
                  child: const Center(
                    child: Text('No media found',
                        style: TextStyle(color: Colors.red, fontSize: 16)),
                  ),
                )
              else if (mediaTypes[0] == 'image')
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    mediaUrls[0],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: 400,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: double.infinity,
                        height: 400,
                        color: Colors.red[100],
                        child: const Center(
                          child: Text('Failed to load image',
                              style: TextStyle(color: Colors.red, fontSize: 16)),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        width: double.infinity,
                        height: 400,
                        color: Colors.grey[200],
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                )
              else if (mediaTypes[0] == 'video')
                  Column(
                    children: [
                      GestureDetector(
                        onTap: () async {
                          if (!_isVideoInitialized) return;

                          setState(() {
                            _showVideo = !_showVideo;
                            if (_showVideo) {
                              _videoController!.play();
                            } else {
                              _videoController!.pause();
                            }
                          });
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              AnimatedContainer(
                                duration: Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                                width: double.infinity,
                                height: _getVideoHeight(),
                                color: Colors.black12,
                                child: _showVideo && _isVideoInitialized && _videoController != null
                                    ? _isVideoExpanded
                                    ? VideoPlayer(_videoController!)
                                    : AspectRatio(
                                  aspectRatio: _videoController!.value.aspectRatio,
                                  child: VideoPlayer(_videoController!),
                                )
                                    : _isVideoInitialized && _videoController != null
                                    ? AspectRatio(
                                  aspectRatio: _videoController!.value.aspectRatio,
                                  child: VideoPlayer(_videoController!),
                                )
                                    : Container(
                                  width: double.infinity,
                                  height: _getVideoHeight(),
                                  color: Colors.black26,
                                  child: Center(
                                    child: CircularProgressIndicator(color: Colors.white),
                                  ),
                                ),
                              ),
                              if (!_showVideo || !_isVideoInitialized)
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.play_circle_fill,
                                    color: Colors.white,
                                    size: 64,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      // Expand/Collapse button
                      if (_isVideoInitialized)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: _toggleVideoExpansion,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    _isVideoExpanded
                                        ? Icons.keyboard_arrow_up
                                        : Icons.keyboard_arrow_down,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  )
                else
                  Container(
                    width: double.infinity,
                    height: 300,
                    color: Colors.red[100],
                    child: Center(
                      child: Text('Unsupported media type',
                          style: TextStyle(color: Colors.red, fontSize: 16)),
                    ),
                  ),
            ],
            if (hasReactions || true) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      final RenderBox postBox =
                      context.findRenderObject() as RenderBox;
                      _showEmojiPickerPopup(context, postBox);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        userReaction != null
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color:
                        userReaction != null ? Colors.pink : Colors.white70,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      children: reactionCounts.entries
                          .where((e) => e.value > 0)
                          .map((entry) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(entry.key,
                                style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 2),
                            Text('${entry.value}',
                                style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ))
                          .toList(),
                    ),
                  ),
                  // Show comments button for everyone regardless of post visibility
                  if (true)
                    IconButton(
                      icon: Icon(Icons.mode_comment_outlined,
                          color: Colors.white70),
                      tooltip: 'Comments',
                      onPressed: () {
                        setState(() {
                          _showComments = !_showComments;
                        });
                      },
                    ),
                ],
              ),
            ],
            // Show comments section for everyone regardless of post visibility
            if (_showComments)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Color(0xFF3A235A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text('Comments',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                            SizedBox(width: 8),
                          ],
                        ),
                        TextButton(
                          onPressed: () {},
                          child: Text('See all',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<List<dynamic>>(
                      future: _fetchComments(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return Text('Error: ${snapshot.error}',
                              style: TextStyle(color: Colors.white));
                        }
                        final comments = snapshot.data ?? [];
                        if (comments.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Text(
                                'No comments yet. Be the first to comment!',
                                style: TextStyle(color: Colors.white70)),
                          );
                        }
                        return Column(
                          children: comments.map((data) {
                            final commentId = data['id'];
                            final user = FirebaseAuth.instance.currentUser;
                            final isOwn =
                                user != null && data['userId'] == user.uid;
                            final likes =
                            List<String>.from(data['likes'] ?? []);
                            final isLiked =
                                user != null && likes.contains(user.uid);
                            return Padding(
                              padding:
                              const EdgeInsets.symmetric(vertical: 6.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundImage: data['userImage'] !=
                                            null &&
                                            data['userImage'] != ''
                                            ? NetworkImage(data['userImage'])
                                            : null,
                                        backgroundColor: Colors.white24,
                                        child: data['userImage'] == null ||
                                            data['userImage'] == ''
                                            ? Icon(Icons.person,
                                            color: Colors.white)
                                            : null,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    children: [
                                                      Text(data['username'] ?? 'User',
                                                          style: TextStyle(
                                                              color: Colors.white,
                                                              fontWeight:
                                                              FontWeight.bold,
                                                              fontSize: 14)),
                                                      SizedBox(width: 8),
                                                      Text(
                                                          _formatCommentTime(
                                                              data['timestamp']),
                                                          style: TextStyle(
                                                              color: Colors.white54,
                                                              fontSize: 11)),
                                                    ],
                                                  ),
                                                ),
                                                // Likes moved to the right end of username line
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    IconButton(
                                                      icon: Icon(
                                                          isLiked
                                                              ? Icons.favorite
                                                              : Icons
                                                              .favorite_border,
                                                          color: isLiked
                                                              ? Colors.pink
                                                              : Colors.white54,
                                                          size: 18),
                                                      onPressed: user == null
                                                          ? null
                                                          : () async {
                                                        if (isLiked) {
                                                          await cosmosRestService
                                                              .updateOne(
                                                              'comments',
                                                              commentId,
                                                              {
                                                                r'$pull':
                                                                {
                                                                  'likes':
                                                                  user.uid
                                                                }
                                                              });
                                                        } else {
                                                          await cosmosRestService
                                                              .updateOne(
                                                              'comments',
                                                              commentId,
                                                              {
                                                                r'$push':
                                                                {
                                                                  'likes':
                                                                  user.uid
                                                                }
                                                              });
                                                        }
                                                        setState(
                                                                () {}); // Refresh UI
                                                      },
                                                      tooltip: isLiked
                                                          ? 'Unlike'
                                                          : 'Like',
                                                      constraints:
                                                      BoxConstraints(),
                                                      padding: EdgeInsets.zero,
                                                    ),
                                                    Text('${likes.length}',
                                                        style: TextStyle(
                                                            color:
                                                            Colors.white70,
                                                            fontSize: 13)),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            Text(data['text'] ?? '',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14)),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                TextButton(
                                                  onPressed: user == null
                                                      ? null
                                                      : () {
                                                    setState(() {
                                                      _replyToCommentId =
                                                          commentId;
                                                      _replyToCommentUsername =
                                                          data['username'] ??
                                                              'User';
                                                    });
                                                  },
                                                  child: Text('Reply',
                                                      style: TextStyle(
                                                          color: Colors.white70,
                                                          fontSize: 13)),
                                                ),
                                                if (isOwn) ...[
                                                  IconButton(
                                                    icon: Icon(Icons.edit,
                                                        color: Colors.white54,
                                                        size: 18),
                                                    onPressed: () {
                                                      setState(() {
                                                        _editingCommentId =
                                                            commentId;
                                                        _editingCommentText =
                                                            data['text'] ?? '';
                                                      });
                                                    },
                                                    tooltip: 'Edit',
                                                  ),
                                                  IconButton(
                                                    icon: Icon(Icons.delete, color: Colors.red[300], size: 18),
                                                    onPressed: () async {
                                                      // Show confirmation dialog
                                                      final shouldDelete = await showDialog<bool>(
                                                        context: context,
                                                        builder: (context) => AlertDialog(
                                                          title: Text('Delete Comment'),
                                                          content: Text('Are you sure you want to delete this comment?'),
                                                          actions: [
                                                            TextButton(
                                                              onPressed: () => Navigator.pop(context, false),
                                                              child: Text('Cancel'),
                                                            ),
                                                            TextButton(
                                                              onPressed: () => Navigator.pop(context, true),
                                                              child: Text('Delete', style: TextStyle(color: Colors.red)),
                                                            ),
                                                          ],
                                                        ),
                                                      );

                                                      if (shouldDelete == true) {
                                                        await _deleteComment(postId, commentId);
                                                        setState(() {}); // Refresh UI
                                                      }
                                                    },
                                                    tooltip: 'Delete',
                                                  ),
                                                  PopupMenuButton<String>(
                                                    icon: Icon(Icons.more_vert, color: Colors.white54, size: 18),
                                                    onSelected: (value) async {
                                                      if (value == 'report') {
                                                        // Show report bottom sheet
                                                        showReportBottomSheet(
                                                          context,
                                                          commentId: commentId,
                                                          postId: widget.postData['id'],
                                                          reportedUserId: data['userId'],
                                                          reportedContent: data['text'],
                                                        );
                                                      }
                                                    },
                                                    itemBuilder: (context) => [
                                                      PopupMenuItem<String>(
                                                        value: 'report',
                                                        child: Row(
                                                          children: [
                                                            Icon(Icons.flag, color: Colors.orange[300], size: 16),
                                                            SizedBox(width: 8),
                                                            Text('Report', style: TextStyle(color: Colors.orange[300])),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ],
                                            ),
                                            _RepliesList(
                                              postId: widget.postData['id']!,
                                              parentCommentId: commentId,
                                              cosmosRestService:
                                              cosmosRestService,
                                              onReply: (replyId, username) {
                                                setState(() {
                                                  _replyToCommentId = replyId;
                                                  _replyToCommentUsername =
                                                      username;
                                                });
                                              },
                                              onEdit: (replyId, text) {
                                                setState(() {
                                                  _editingCommentId = replyId;
                                                  _editingCommentText = text;
                                                });
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _CommentInput(
                      postId: widget.postData['id']!,
                      replyToCommentId: _replyToCommentId,
                      replyToCommentUsername: _replyToCommentUsername,
                      editingCommentId: _editingCommentId,
                      editingCommentText: _editingCommentText,
                      cosmosRestService: cosmosRestService,
                      onCancelEdit: () {
                        setState(() {
                          _editingCommentId = null;
                          _editingCommentText = '';
                          _replyToCommentId = null;
                          _replyToCommentUsername = null;
                        });
                      },
                      onSend: () {
                        setState(() {
                          _replyToCommentId = null;
                          _replyToCommentUsername = null;
                          _editingCommentId = null;
                          _editingCommentText = '';
                        });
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

  String _formatCommentTime(String? timestamp) {
    if (timestamp == null) return '';
    final dt = DateTime.parse(timestamp);
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}

class _CommentInput extends StatefulWidget {
  final String postId;
  final String? replyToCommentId;
  final String? replyToCommentUsername;
  final String? editingCommentId;
  final String editingCommentText;
  final VoidCallback? onCancelEdit;
  final VoidCallback? onSend;
  final CosmosRestService cosmosRestService;

  const _CommentInput({
    required this.postId,
    this.replyToCommentId,
    this.replyToCommentUsername,
    this.editingCommentId,
    this.editingCommentText = '',
    this.onCancelEdit,
    this.onSend,
    required this.cosmosRestService,
  });

  @override
  State<_CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends State<_CommentInput> {
  final TextEditingController _controller = TextEditingController();
  bool _isSending = false;
  final Uuid _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    if (widget.editingCommentId != null) {
      _controller.text = widget.editingCommentText;
    }
  }

  @override
  void didUpdateWidget(covariant _CommentInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.editingCommentId != oldWidget.editingCommentId) {
      _controller.text = widget.editingCommentText;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    if (_controller.text.trim().isEmpty) return;
    setState(() {
      _isSending = true;
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isSending = false;
      });
      return;
    }

    try {
      // Get user data from superfans collection or fallback to users collection
      Map<String, dynamic>? userData;
      String username = 'User';
      String userImage = '';

      try {
        final headers = <String, String>{
          'x-ms-documentdb-partitionkey': '["${user.uid}"]'
        };
        userData = await widget.cosmosRestService.findOne('superfans', user.uid, extraHeaders: headers);

        if (userData != null) {
          username = userData['userName'] ?? userData['name'] ?? user.displayName ?? 'User';
          userImage = userData['userImage'] ?? userData['artistImage'] ?? '';
        }
      } catch (e) {
        print('[COMMENT][DEBUG] No superfan document found, trying users collection: $e');

        try {
          final users = await widget.cosmosRestService.find('users', {'uid': user.uid});
          userData = users.isNotEmpty ? users.first : null;

          if (userData != null) {
            username = userData['name'] ?? userData['username'] ?? user.displayName ?? 'User';
            userImage = userData['profileImage'] ?? '';
          }
        } catch (e2) {
          print('[COMMENT][DEBUG] No user document found, using Firebase Auth data: $e2');
          username = user.displayName ?? user.email?.split('@').first ?? 'User';
        }
      }

      // Create comment data
      final commentId = _uuid.v4();
      final now = DateTime.now().toUtc().toIso8601String();

      final commentData = {
        'id': commentId,
        'userId': user.uid,
        'username': username,
        'userImage': userImage,
        'text': _controller.text.trim(),
        'timestamp': now,
        'likes': <String>[], // Empty array for likes
        'parentId': widget.replyToCommentId, // For nested replies
        'edited': false,
      };

      if (widget.editingCommentId != null) {
        // Update existing comment in post
        await _updateCommentInPost(widget.editingCommentId!, commentData);
        if (widget.onCancelEdit != null) widget.onCancelEdit!();
      } else {
        // Add new comment to post
        await _addCommentToPost(widget.postId, commentId, commentData);
        if (widget.onSend != null) widget.onSend!();
      }

      _controller.clear();

      // Show success feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.editingCommentId != null ? 'Comment updated!' : 'Comment posted!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

    } catch (e) {
      print('[COMMENT][ERROR] Error sending comment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error ${widget.editingCommentId != null ? 'updating' : 'posting'} comment. Please try again.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  Future<void> _addCommentToPost(String postId, String commentId, Map<String, dynamic> commentData) async {
    try {
      // First add to local cache for immediate UI update
      await CommentCacheService.addCommentToCache(postId, commentId, commentData);

      print('[COMMENT][DEBUG] Adding comment to post: $postId');

      // Then save to server
      final post = await widget.cosmosRestService.findOne('posts', postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$postId"]'
      });

      if (post == null) {
        throw Exception('Post not found: $postId');
      }

      final currentComments = Map<String, dynamic>.from(post['comments'] ?? {});

      // IMPORTANT: Use the same ID for both key and internal ID
      commentData['id'] = commentId; // Ensure internal ID matches the key
      currentComments[commentId] = commentData; // Use commentId as key

      print('[COMMENT][DEBUG] Adding comment with ID: $commentId');

      await widget.cosmosRestService.updateOne('posts', postId, {
        'comments': currentComments,
        'commentCount': currentComments.length,
        'lastCommentAt': DateTime.now().toUtc().toIso8601String(),
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$postId"]'
      });

      // Update cache with server response
      await CommentCacheService.cachePostComments(postId, currentComments);

      print('[COMMENT][DEBUG] ✅ Comment added successfully');
    } catch (e) {
      // Remove from cache if server update failed
      await CommentCacheService.removeCommentFromCache(postId, commentId);
      print('[COMMENT][ERROR] Error adding comment to post: $e');
      throw e;
    }
  }



  Future<void> _updateCommentInPost(String commentId, Map<String, dynamic> commentData) async {
    try {
      print('[COMMENT][DEBUG] Updating comment in post: ${widget.postId}');

      // Get the post that contains this comment
      final post = await widget.cosmosRestService.findOne('posts', widget.postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.postId}"]'
      });

      if (post == null) {
        throw Exception('Post not found: ${widget.postId}');
      }

      // Update the specific comment in the comments object
      final currentComments = Map<String, dynamic>.from(post['comments'] ?? {});

      if (currentComments.containsKey(commentId)) {
        // Update existing comment but preserve the original timestamp
        final existingComment = Map<String, dynamic>.from(currentComments[commentId]);

        // Preserve original data but update text and edit status
        commentData['timestamp'] = existingComment['timestamp']; // Keep original timestamp
        commentData['likes'] = existingComment['likes'] ?? <String>[]; // Preserve likes
        commentData['edited'] = true; // Mark as edited
        commentData['lastModified'] = DateTime.now().toUtc().toIso8601String();

        currentComments[commentId] = commentData;

        // Update the post
        await widget.cosmosRestService.updateOne('posts', widget.postId, {
          'comments': currentComments,
          'lastCommentAt': DateTime.now().toUtc().toIso8601String(),
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${widget.postId}"]'
        });

        print('[COMMENT][DEBUG] ✅ Comment updated successfully');
      } else {
        throw Exception('Comment not found: $commentId');
      }
    } catch (e) {
      print('[COMMENT][ERROR] Error updating comment in post: $e');
      throw e;
    }
  }

// Add this method to handle comment likes
  Future<void> _toggleCommentLike(String commentId, String userId, bool isLiked) async {
    try {
      final postId = widget.postId;
      if (postId == null) return;

      final post = await  widget.cosmosRestService.findOne('posts', postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$postId"]'
      });

      if (post == null) return;

      final currentComments = Map<String, dynamic>.from(post['comments'] ?? {});

      if (currentComments.containsKey(commentId)) {
        final comment = Map<String, dynamic>.from(currentComments[commentId]);
        final likes = List<String>.from(comment['likes'] ?? []);

        if (isLiked) {
          likes.remove(userId); // Unlike
        } else {
          likes.add(userId); // Like
        }

        comment['likes'] = likes;
        currentComments[commentId] = comment;

        await widget.cosmosRestService.updateOne('posts', postId, {
          'comments': currentComments,
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$postId"]'
        });

        // Update cache
        await CommentCacheService.cachePostComments(postId, currentComments);
      }
    } catch (e) {
      print('[COMMENTS][ERROR] Error toggling comment like: $e');
    }
  }



  @override
  Widget build(BuildContext context) {
    // Add debugging
    final canSend = !_isSending && _controller.text.trim().isNotEmpty;
    print('[COMMENT][DEBUG] Can send: $canSend, isSending: $_isSending, text length: ${_controller.text.trim().length}');

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Color(0xFF1A0F2E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          // Reply/Edit indicator
          if (widget.replyToCommentId != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Replying to ${widget.replyToCommentUsername ?? 'comment'}',
                style: TextStyle(color: Colors.blue, fontSize: 11),
              ),
            ),
          if (widget.editingCommentId != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Editing comment',
                style: TextStyle(color: Colors.amber, fontSize: 11),
              ),
            ),
          if (widget.replyToCommentId != null || widget.editingCommentId != null)
            SizedBox(width: 8),

          // Text field with listener
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: (text) {
                setState(() {}); // Rebuild to update send button state
              },
              decoration: InputDecoration(
                hintText: widget.editingCommentId != null
                    ? 'Edit your comment...'
                    : widget.replyToCommentId != null
                    ? 'Write a reply...'
                    : 'Add a comment...',
                hintStyle: TextStyle(color: Colors.white54, fontSize: 14),
                filled: true,
                fillColor: Color(0xFF251440),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              style: TextStyle(color: Colors.white, fontSize: 14),
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
          ),

          SizedBox(width: 8),

          // Send button with better logic
          Container(
            width: 36,
            height: 36,
            child: _isSending
                ? CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.purple),
            )
                : IconButton(
              icon: Icon(
                widget.editingCommentId != null ? Icons.check : Icons.send,
                color: canSend ? Colors.purple : Colors.white54,
                size: 20,
              ),
              onPressed: canSend ? () {
                print('[COMMENT][DEBUG] Send button pressed');
                _sendComment();
              } : null,
              splashRadius: 18,
            ),
          ),

          // Cancel button for edit/reply
          if ((widget.replyToCommentId != null || widget.editingCommentId != null) &&
              widget.onCancelEdit != null)
            Container(
              width: 36,
              height: 36,
              child: IconButton(
                icon: Icon(Icons.close, color: Colors.white54, size: 18),
                onPressed: widget.onCancelEdit,
                splashRadius: 18,
              ),
            ),
        ],
      ),
    );
  }

}

class _RepliesList extends StatefulWidget {
  final String postId;
  final String parentCommentId;
  final void Function(String replyId, String username) onReply;
  final void Function(String replyId, String text) onEdit;
  final CosmosRestService cosmosRestService;

  const _RepliesList({
    required this.postId,
    required this.parentCommentId,
    required this.onReply,
    required this.onEdit,
    required this.cosmosRestService,
  });

  @override
  _RepliesListState createState() => _RepliesListState();
}

class _RepliesListState extends State<_RepliesList> {
  Future<List<Map<String, dynamic>>> _fetchReplies() async {
    try {
      // Get the post containing all comments
      final post = await widget.cosmosRestService.findOne('posts', widget.postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.postId}"]'
      });

      if (post == null) return [];

      // Extract comments from the post
      final allComments = Map<String, dynamic>.from(post['comments'] ?? {});

      // Filter replies for this parent comment
      final replies = <Map<String, dynamic>>[];

      allComments.forEach((commentId, commentData) {
        final comment = Map<String, dynamic>.from(commentData);
        if (comment['parentId'] == widget.parentCommentId) {
          replies.add(comment);
        }
      });

      // Sort by timestamp (oldest first for replies)
      replies.sort((a, b) {
        final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime(1970);
        return aTime.compareTo(bTime);
      });

      return replies;
    } catch (e) {
      print('[REPLIES][ERROR] Error fetching replies: $e');
      return [];
    }
  }

  Future<void> _toggleReplyLike(String replyId, String userId, bool isLiked) async {
    try {
      final post = await widget.cosmosRestService.findOne('posts', widget.postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.postId}"]'
      });

      if (post == null) return;

      final currentComments = Map<String, dynamic>.from(post['comments'] ?? {});

      if (currentComments.containsKey(replyId)) {
        final reply = Map<String, dynamic>.from(currentComments[replyId]);
        final likes = List<String>.from(reply['likes'] ?? []);

        if (isLiked) {
          likes.remove(userId); // Unlike
        } else {
          likes.add(userId); // Like
        }

        reply['likes'] = likes;
        currentComments[replyId] = reply;

        await widget.cosmosRestService.updateOne('posts', widget.postId, {
          'comments': currentComments,
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${widget.postId}"]'
        });

        // Update cache
        await CommentCacheService.cachePostComments(widget.postId, currentComments);

        setState(() {}); // Refresh UI
      }
    } catch (e) {
      print('[REPLIES][ERROR] Error toggling reply like: $e');
    }
  }

  Future<void> _deleteReply(String replyId) async {
    try {
      final post = await widget.cosmosRestService.findOne('posts', widget.postId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.postId}"]'
      });

      if (post == null) return;

      final currentComments = Map<String, dynamic>.from(post['comments'] ?? {});

      // Remove the reply
      currentComments.remove(replyId);

      // Update comment count
      final commentCount = currentComments.length;

      await widget.cosmosRestService.updateOne('posts', widget.postId, {
        'comments': currentComments,
        'commentCount': commentCount,
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.postId}"]'
      });

      // Update cache
      await CommentCacheService.cachePostComments(widget.postId, currentComments);

      setState(() {}); // Refresh UI
    } catch (e) {
      print('[REPLIES][ERROR] Error deleting reply: $e');
    }
  }

  String _formatCommentTime(String? timestamp) {
    if (timestamp == null) return '';
    try {
      final dt = DateTime.parse(timestamp);
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1) return 'now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${dt.month}/${dt.day}/${dt.year}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchReplies(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: const EdgeInsets.only(left: 32.0, top: 4),
            child: SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        final replies = snapshot.data ?? [];
        if (replies.isEmpty) return SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(left: 32.0, top: 4),
          child: Column(
            children: replies.map((reply) {
              final replyId = reply['id'];
              final user = FirebaseAuth.instance.currentUser;
              final isOwn = user != null && reply['userId'] == user.uid;
              final likes = List<String>.from(reply['likes'] ?? []);
              final isLiked = user != null && likes.contains(user.uid);

              return Container(
                margin: EdgeInsets.only(bottom: 8),
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Color(0xFF1A0F2E),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundImage: reply['userImage'] != null &&
                              reply['userImage'].toString().isNotEmpty
                              ? NetworkImage(reply['userImage'])
                              : null,
                          backgroundColor: Colors.white24,
                          child: reply['userImage'] == null ||
                              reply['userImage'].toString().isEmpty
                              ? Icon(Icons.person, color: Colors.white, size: 14)
                              : null,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    reply['username'] ?? 'User',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    _formatCommentTime(reply['timestamp']),
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10,
                                    ),
                                  ),
                                  if (reply['edited'] == true) ...[
                                    SizedBox(width: 4),
                                    Text(
                                      '(edited)',
                                      style: TextStyle(
                                        color: Colors.white38,
                                        fontSize: 9,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              SizedBox(height: 2),
                              Text(
                                reply['text'] ?? '',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  // Like button
                                  InkWell(
                                    onTap: user == null ? null : () {
                                      _toggleReplyLike(replyId, user.uid, isLiked);
                                    },
                                    child: Container(
                                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: Icon(
                                              isLiked ? Icons.favorite : Icons.favorite_border,
                                              color: isLiked ? Colors.pink : Colors.white54,
                                              size: 18,
                                            ),
                                            onPressed: user == null ? null : () async {
                                              await _toggleReplyLike(replyId, user.uid, isLiked);
                                              setState(() {}); // Refresh UI
                                            },
                                            tooltip: isLiked ? 'Unlike' : 'Like',
                                            constraints: BoxConstraints(),
                                            padding: EdgeInsets.zero,
                                          ),
                                          if (likes.length > 0) ...[
                                            SizedBox(width: 2),
                                            Text(
                                              '${likes.length}',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Reply button
                                  InkWell(
                                    onTap: user == null ? null : () {
                                      widget.onReply(replyId, reply['username'] ?? 'User');
                                    },
                                    child: Container(
                                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      child: Text(
                                        'Reply',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Edit/Delete for own comments
                                  if (isOwn) ...[
                                    InkWell(
                                      onTap: () {
                                        widget.onEdit(replyId, reply['text'] ?? '');
                                      },
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        child: Text(
                                          'Edit',
                                          style: TextStyle(
                                            color: Colors.white54,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () async {
                                        final shouldDelete = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: Text('Delete Reply'),
                                            content: Text('Are you sure you want to delete this reply?'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, false),
                                                child: Text('Cancel'),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, true),
                                                child: Text('Delete', style: TextStyle(color: Colors.red)),
                                              ),
                                            ],
                                          ),
                                        );

                                        if (shouldDelete == true) {
                                          await _deleteReply(replyId);
                                        }
                                      },
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        child: Text(
                                          'Delete',
                                          style: TextStyle(
                                            color: Colors.red[300],
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}













class SfcsScreen extends StatefulWidget {
  final String? artistId;
  final String? artistImage;
  final String? artistName;
  final int initialTabIndex;

  const SfcsScreen({
    Key? key,
    this.artistId,
    this.artistImage,
    this.artistName,
    this.initialTabIndex = 0, // Default to first tab
  }) : super(key: key);

  @override
  _SfcsScreenState createState() => _SfcsScreenState();
}

class _SfcsScreenState extends State<SfcsScreen> {
  bool _isLoading = true;
  bool _isSuperfan = false;
  final CosmosRestService _cosmosRestService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _checkSuperfanStatus();
  }

  Future<void> _checkSuperfanStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || widget.artistId == null || widget.artistId!.isEmpty) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      print('[SFCS][DEBUG] Checking superfan status for user: ${user.uid}, artist: ${widget.artistId}');

      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["${user.uid}"]'
      };

      final superfanDoc = await _cosmosRestService.findOne('superfans', user.uid, extraHeaders: headers);

      if (superfanDoc == null ||
          superfanDoc.containsKey('code') ||
          superfanDoc.containsKey('message')) {
        print('[SFCS] Superfan document not found for user: ${user.uid}');
        _navigateToSuperfanDescription();
        return;
      }

      final superfanArtists = List<String>.from(superfanDoc['artistIds'] ?? []);
      final isSuperfan = superfanArtists.contains(widget.artistId);

      print('''[SFCS] Superfan check - 
            User: ${user.uid}, 
            Artist: ${widget.artistId}, 
            Is Superfan: $isSuperfan,
            Superfan artists: $superfanArtists''');

      if (!mounted) return;

      setState(() {
        _isSuperfan = isSuperfan;
        _isLoading = false;
      });

      if (!isSuperfan) {
        _navigateToSuperfanDescription();
      }
    } catch (e, stackTrace) {
      print('[SFCS] Error checking superfan status: $e');
      print('[SFCS] Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        // Still navigate to description on error to avoid blocking user
        _navigateToSuperfanDescription();
      }
    }
  }

  void _navigateToSuperfanDescription() {
    if (widget.artistId == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => SuperfandescriptionPage(
            artistId: widget.artistId!,
            artistName: widget.artistName ?? 'Artist',
            image: widget.artistImage ?? '',
            artistData: {},
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isSuperfan) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    print('[SFCS] User is a superfan, showing SfcsContent with top Community option');
    return WillPopScope(
      onWillPop: () async {
        // Prevent going back to a previous instance of this screen
        Navigator.of(context).popUntil((route) => route.isFirst);
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(widget.artistName ?? 'Artist'),
          backgroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
        ),
        body: Column(
          children: [
            // Main content area
            Expanded(
              child: PageView(
                controller: PageController(initialPage: widget.initialTabIndex),
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  AskMeAnythingScreen(artistId: widget.artistId!, showBottomNav: false),
                  CommunityChatRoom(artistId: widget.artistId!),
                  CollectiblesPage(artistId: widget.artistId!, showBottomNav: false),
                ],
              ),
            ),

            // Bottom navigation bar
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey[300]!)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: BottomNavigationBar(
                currentIndex: widget.initialTabIndex,
                onTap: (index) {
                  // Handle navigation
                },
                backgroundColor: Colors.white,
                selectedItemColor: Colors.pink,
                unselectedItemColor: Colors.black54,
                showUnselectedLabels: true,
                type: BottomNavigationBarType.fixed,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.live_tv),
                    label: 'Live',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.chat_bubble_outline),
                    label: 'Chatroom',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.collections_outlined),
                    label: 'Collectibles',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class GalleryPage extends StatelessWidget {
  final List<String> mediaUrls;
  final List<String> mediaTypes;
  final int initialIndex;
  const GalleryPage(
      {Key? key,
        required this.mediaUrls,
        required this.mediaTypes,
        this.initialIndex = 0})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    PageController controller = PageController(initialPage: initialIndex);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: PageView.builder(
        controller: controller,
        itemCount: mediaUrls.length,
        itemBuilder: (context, index) {
          final url = mediaUrls[index];
          final type = mediaTypes[index];
          if (type == 'image') {
            return Center(
              child: InteractiveViewer(
                child: Image.network(url, fit: BoxFit.contain),
              ),
            );
          } else if (type == 'video') {
            return Center(
              child: _GalleryVideoPlayer(url: url),
            );
          } else {
            return Center(
                child: Text('Unsupported media',
                    style: TextStyle(color: Colors.white)));
          }
        },
      ),
    );
  }
}

class _GalleryVideoPlayer extends StatefulWidget {
  final String url;
  const _GalleryVideoPlayer({Key? key, required this.url}) : super(key: key);

  @override
  State<_GalleryVideoPlayer> createState() => _GalleryVideoPlayerState();
}

class _GalleryVideoPlayerState extends State<_GalleryVideoPlayer> {
  late VideoPlayerController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.network(widget.url)
      ..initialize().then((_) {
        setState(() {
          _initialized = true;
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _initialized
        ? AspectRatio(
      aspectRatio: _controller.value.aspectRatio,
      child: Stack(
        alignment: Alignment.center,
        children: [
          VideoPlayer(_controller),
          if (!_controller.value.isPlaying)
            IconButton(
              icon: Icon(Icons.play_circle_fill,
                  color: Colors.white, size: 64),
              onPressed: () => setState(() => _controller.play()),
            ),
          if (_controller.value.isPlaying)
            GestureDetector(
              onTap: () => setState(() => _controller.pause()),
              child: Container(color: Colors.transparent),
            ),
        ],
      ),
    )
        : Center(child: CircularProgressIndicator());
  }
}

class MusicPlayerScreen extends StatefulWidget {
  final String title;
  final String artist;
  final String coverUrl;
  final String musicFileUrl;
  final String? artistId;

  const MusicPlayerScreen({
    Key? key,
    required this.title,
    required this.artist,
    required this.coverUrl,
    required this.musicFileUrl,
    this.artistId,
  }) : super(key: key);

  @override
  State<MusicPlayerScreen> createState() => _MusicPlayerScreenState();
}

class _MusicPlayerScreenState extends State<MusicPlayerScreen> {
  final CosmosRestService _cosmosService = CosmosRestService();
  List<Map<String, dynamic>> _songs = [];
  bool _isLoading = true;
  String? _currentPlayingSongId;
  bool _isPlaying = false;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _fetchArtistSongs();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _fetchArtistSongs() async {
    try {
      setState(() => _isLoading = true);

      // Fetch all songs from nfts collection
      final allSongs = await _cosmosService.find('nfts');

      print('[CURATED_PLAYLIST] Total songs fetched: ${allSongs.length}');

      // Debug: Print first few songs to see the structure
      for (int i = 0; i < allSongs.length && i < 5; i++) {
        final song = allSongs[i];
        print('[DEBUG] Song $i: name="${song['name']}", artist="${song['artist']}", username="${song['username']}"');
      }

      // Filter songs by artist using the 'artist' field from the database
      final artistSongs = allSongs.where((song) {
        final songArtist = song['artist'] ?? '';
        final songName = song['name'] ?? '';

        // Use the artist name for matching (not artistId)
        final targetArtist = widget.artist;

        print('[CURATED_PLAYLIST] Comparing song artist: "$songArtist" with target: "$targetArtist"');
        print('[CURATED_PLAYLIST] Song name: "$songName"');

        // Match by exact artist name or partial match
        final isMatch = songArtist.toLowerCase() == targetArtist.toLowerCase() ||
            songArtist.toLowerCase().contains(targetArtist.toLowerCase()) ||
            targetArtist.toLowerCase().contains(songArtist.toLowerCase());

        print('[CURATED_PLAYLIST] Match result: $isMatch');

        return isMatch;
      }).toList();

      setState(() {
        _songs = artistSongs;
        _isLoading = false;
      });

      print('[CURATED_PLAYLIST] Found ${_songs.length} songs for artist: ${widget.artist}');

      // Log the found songs for debugging
      for (int i = 0; i < _songs.length; i++) {
        final song = _songs[i];
        print('[CURATED_PLAYLIST] Song ${i + 1}: "${song['name']}" by "${song['artist']}"');
      }
    } catch (e) {
      print('[CURATED_PLAYLIST] Error fetching songs: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _playSong(Map<String, dynamic> song) async {
    try {
      final musicFileUrl = song['musicFileUrl'];
      if (musicFileUrl == null || musicFileUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No audio file available for this song')),
        );
        return;
      }

      setState(() {
        _currentPlayingSongId = song['id'];
        _isPlaying = true;
      });

      await _audioPlayer.setSourceUrl(musicFileUrl);
      await _audioPlayer.resume();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Now playing: ${song['name'] ?? 'Unknown Song'}')),
      );
    } catch (e) {
      print('[CURATED_PLAYLIST] Error playing song: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error playing song')),
      );
    }
  }

  Future<void> _pauseSong() async {
    try {
      await _audioPlayer.pause();
      setState(() {
        _isPlaying = false;
      });
    } catch (e) {
      print('[CURATED_PLAYLIST] Error pausing song: $e');
    }
  }

  String _getImageUrl(Map<String, dynamic> song) {
    String imageUrl = song['image'] ?? song['imageUrl'] ?? '';
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }
    return imageUrl;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E102A),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          // Debug button to show all songs
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Debug Info'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Artist ID: ${widget.artistId ?? 'null'}'),
                      Text('Artist Name: ${widget.artist}'),
                      Text('Total Songs Found: ${_songs.length}'),
                      const SizedBox(height: 10),
                      if (_songs.isNotEmpty) ...[
                        const Text('Found Songs:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        ...(_songs.take(5).map((song) => Text(
                          '• ${song['name']} by ${song['artist']}',
                          style: const TextStyle(fontSize: 12),
                        ))),
                        if (_songs.length > 5)
                          Text('... and ${_songs.length - 5} more'),
                      ],
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        // Show all songs in database
                        try {
                          final allSongs = await _cosmosService.find('nfts');
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('All Songs in Database'),
                              content: SizedBox(
                                width: double.maxFinite,
                                height: 400,
                                child: ListView.builder(
                                  itemCount: allSongs.length,
                                  itemBuilder: (context, index) {
                                    final song = allSongs[index];
                                    return ListTile(
                                      title: Text(song['name'] ?? 'Unknown'),
                                      subtitle: Text('Artist: ${song['artist'] ?? 'Unknown'}'),
                                      trailing: Text('ID: ${song['id'] ?? 'Unknown'}'),
                                    );
                                  },
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Close'),
                                ),
                              ],
                            ),
                          );
                        } catch (e) {
                          print('[DEBUG] Error fetching all songs: $e');
                        }
                      },
                      child: const Text('Show All Songs'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(color: Colors.white),
      )
          : _songs.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_note, size: 100, color: Colors.grey),
            const SizedBox(height: 20),
            Text(
              'No songs found for ${widget.artist}',
              style: const TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _songs.length,
        itemBuilder: (context, index) {
          final song = _songs[index];
          final isCurrentlyPlaying = _currentPlayingSongId == song['id'];
          final imageUrl = _getImageUrl(song);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                  imageUrl,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 56,
                      height: 56,
                      color: Colors.grey[600],
                      child: const Icon(
                        Icons.music_note,
                        color: Colors.white,
                      ),
                    );
                  },
                )
                    : Container(
                  width: 56,
                  height: 56,
                  color: Colors.grey[600],
                  child: const Icon(
                    Icons.music_note,
                    color: Colors.white,
                  ),
                ),
              ),
              title: Text(
                song['name'] ?? 'Unknown Song',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song['artist'] ?? 'Unknown Artist',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  if (song['genre'] != null && song['genre'].toString().isNotEmpty)
                    Text(
                      song['genre'].toString(),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                ],
              ),
              trailing: IconButton(
                icon: Icon(
                  isCurrentlyPlaying && _isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  color: Colors.pink,
                  size: 32,
                ),
                onPressed: () {
                  if (isCurrentlyPlaying && _isPlaying) {
                    _pauseSong();
                  } else {
                    _playSong(song);
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class ImageGridGalleryPage extends StatelessWidget {
  final List<String> mediaUrls;
  final List<String> mediaTypes;
  const ImageGridGalleryPage(
      {Key? key, required this.mediaUrls, required this.mediaTypes})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: mediaUrls.length,
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => GalleryPage(
                    mediaUrls: mediaUrls,
                    mediaTypes: mediaTypes,
                    initialIndex: index,
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                mediaUrls[index],
                fit: BoxFit.cover,
              ),
            ),
          );
        },
      ),
    );
  }
}
