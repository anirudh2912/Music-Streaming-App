import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:uuid/uuid.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/playlist_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BlendPlaylistScreen extends StatelessWidget {
  final String user1;
  final String user2;
  final List<String> commonArtists;
  final String? requesterUserId;
  final String? acceptorUserId;
  final double? matchScore;
  final bool isLinkBasedBlend;

  const BlendPlaylistScreen({
    super.key,
    required this.user1,
    required this.user2,
    required this.commonArtists,
    this.requesterUserId,
    this.acceptorUserId,
    this.matchScore,
    this.isLinkBasedBlend = false,
  });

  Future<List<Map<String, dynamic>>> _getSongsForCommonArtists() async {
    print('[BLEND_PLAYLIST][DEBUG] 🔍 Fetching songs for common artists: $commonArtists');
    
    final cosmos = CosmosRestService();
    
    try {
      final allNfts = await cosmos.find('nfts');
      print('[BLEND_PLAYLIST][DEBUG] 📊 Total NFTs found: ${allNfts.length}');
      
      final results = <Map<String, dynamic>>[];
      
      // Create a case-insensitive set of common artists for better matching
      final commonArtistsLower = commonArtists.map((artist) => artist.toLowerCase().trim()).toSet();
      print('[BLEND_PLAYLIST][DEBUG] 🎵 Common artists (normalized): $commonArtistsLower');
      
      for (final nft in allNfts) {
        final artistField = nft['artist'] ?? '';
        
        if (artistField.isNotEmpty) {
          // Split by comma and normalize artist names
          final allArtists = artistField.split(',')
              .map((a) => a.trim().toLowerCase())
              .toSet();
          
          // Check if any common artist matches
          final hasMatch = commonArtistsLower.any((commonArtist) => 
              allArtists.contains(commonArtist));
          
          if (hasMatch) {
            results.add(nft);
            print('[BLEND_PLAYLIST][DEBUG] ✅ Found matching song: ${nft['name']} by ${nft['artist']}');
          }
        }
      }
      
      print('[BLEND_PLAYLIST][DEBUG] 📊 Total matching songs found: ${results.length}');
      
      // Sort results by name for better presentation
      results.sort((a, b) => (a['name'] ?? '').compareTo(b['name'] ?? ''));
      
      return results;
    } catch (e) {
      print('[BLEND_PLAYLIST][ERROR] ❌ Error fetching songs: $e');
      return [];
    }
  }

  // For proximity-based blends (both users in app)
  Future<void> _saveBlendPlaylistLocally(BuildContext context, List<Map<String, dynamic>> songs) async {
    try {
      print('[BLEND_PLAYLIST][DEBUG] 💾 Saving blend playlist locally (proximity-based)...');
      
      final playlistProvider = Provider.of<PlaylistProvider>(context, listen: false);
      final currentUser = FirebaseAuth.instance.currentUser;
      
      if (currentUser == null) {
        print('[BLEND_PLAYLIST][ERROR] ❌ No current user found');
        return;
      }

      // Extract song IDs from the songs
      final songIds = songs.map((song) => song['id']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
      print('[BLEND_PLAYLIST][DEBUG] 🎵 Song IDs to save: $songIds');
      
      final playlistName = "$user1 + $user2 Blend";
      final timestamp = DateTime.now().toIso8601String();
      final currentUserEmail = currentUser.email ?? '';
      
      // Create the playlist data for the current user
      final playlistId = Uuid().v4();
      final playlistData = {
        'id': playlistId,
        'name': playlistName,
        'createdBy': currentUserEmail,
        'createdAt': timestamp,
        'songs': songIds,
        'lastUpdated': timestamp,
        'blendInfo': {
          'isBlend': true,
          'otherUser': _getOtherUserName(currentUserEmail),
          'otherUserId': _getOtherUserId(currentUserEmail),
          'matchScore': matchScore ?? 0.0,
          'commonArtists': commonArtists,
          'blendType': 'proximity_based',
        },
        '_pendingSync': true,
      };

      print('[BLEND_PLAYLIST][DEBUG] 💾 Adding playlist locally: $playlistData');
      
      // Add to local playlist provider
      playlistProvider.addPlaylistLocally(playlistData);
      
      print('[BLEND_PLAYLIST][DEBUG] ✅ Playlist added to local state successfully');
      
      // Save to database in the background without blocking UI
      _saveToDbInBackground(playlistData);
      
    } catch (e) {
      print('[BLEND_PLAYLIST][ERROR] ❌ Error saving playlist locally: $e');
    }
  }

  // For link-based blends (link sender likely offline)
  Future<void> _saveBlendPlaylistForLinkBlend(BuildContext context, List<Map<String, dynamic>> songs) async {
    try {
      print('[BLEND_PLAYLIST][DEBUG] 💾 Saving blend playlist for link-based blend...');
      
      final playlistProvider = Provider.of<PlaylistProvider>(context, listen: false);
      final currentUser = FirebaseAuth.instance.currentUser;
      
      if (currentUser == null) {
        print('[BLEND_PLAYLIST][ERROR] ❌ No current user found');
        return;
      }

      final songIds = songs.map((song) => song['id']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
      final playlistName = "$user1 + $user2 Blend";
      final timestamp = DateTime.now().toIso8601String();
      final currentUserEmail = currentUser.email ?? '';
      
      // 1. SAVE LOCALLY for current user (person who joined via link)
      final playlistId = Uuid().v4();
      final playlistData = {
        'id': playlistId,
        'name': playlistName,
        'createdBy': currentUserEmail,
        'createdAt': timestamp,
        'songs': songIds,
        'lastUpdated': timestamp,
        'blendInfo': {
          'isBlend': true,
          'otherUser': _getOtherUserName(currentUserEmail),
          'otherUserId': _getOtherUserId(currentUserEmail),
          'matchScore': matchScore ?? 0.0,
          'commonArtists': commonArtists,
          'blendType': 'link_joiner',
        },
      };
      
      // Add to local state for immediate access
      playlistProvider.addPlaylistLocally(playlistData);
      print('[BLEND_PLAYLIST][DEBUG] ✅ Saved locally for link joiner');
      
      // 2. SAVE TO DATABASE for BOTH users
      await _saveToDatabaseForBothUsers(songIds, playlistName, timestamp);
      print('[BLEND_PLAYLIST][DEBUG] ✅ Saved to DB for both users');
      
    } catch (e) {
      print('[BLEND_PLAYLIST][ERROR] ❌ Error saving link-based blend: $e');
    }
  }

  // Save to database for both users (used in link-based blends)
  Future<void> _saveToDatabaseForBothUsers(List<String> songIds, String playlistName, String timestamp) async {
    if (requesterUserId == null || acceptorUserId == null) {
      print('[BLEND_PLAYLIST][DEBUG] ⚠️ Cannot save for both users - missing user IDs');
      return;
    }

    try {
      final cosmos = CosmosRestService();
      
      // Get user emails for both users
      final requesterUser = await cosmos.find('users', {'id': requesterUserId});
      final acceptorUser = await cosmos.find('users', {'id': acceptorUserId});
      
      final requesterEmail = requesterUser.isNotEmpty ? 
          (requesterUser.first['email'] ?? '') : '';
      final acceptorEmail = acceptorUser.isNotEmpty ? 
          (acceptorUser.first['email'] ?? '') : '';
      
      print('[BLEND_PLAYLIST][DEBUG] 👤 Requester Email: $requesterEmail');
      print('[BLEND_PLAYLIST][DEBUG] 👤 Acceptor Email: $acceptorEmail');
      
      // Save for REQUESTER (link sender) - DATABASE ONLY
      if (requesterEmail.isNotEmpty) {
        final requesterPlaylistId = Uuid().v4();
        final requesterPlaylistData = {
          'id': requesterPlaylistId,
          'name': playlistName,
          'createdBy': requesterEmail,
          'createdAt': timestamp,
          'songs': songIds,
          'lastUpdated': timestamp,
          'blendInfo': {
            'isBlend': true,
            'otherUser': user2, // The person who joined via link
            'otherUserId': acceptorUserId,
            'matchScore': matchScore ?? 0.0,
            'commonArtists': commonArtists,
            'blendType': 'link_sender',
          }
        };

        await cosmos.insertOne('playlists', requesterPlaylistData, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$requesterPlaylistId"]'
        });
        
        print('[BLEND_PLAYLIST][DEBUG] ✅ Saved to DB for link sender: $requesterEmail');
      }
      
      // Save for ACCEPTOR (link joiner) - DATABASE ONLY
      if (acceptorEmail.isNotEmpty) {
        final acceptorPlaylistId = Uuid().v4();
        final acceptorPlaylistData = {
          'id': acceptorPlaylistId,
          'name': playlistName,
          'createdBy': acceptorEmail,
          'createdAt': timestamp,
          'songs': songIds,
          'lastUpdated': timestamp,
          'blendInfo': {
            'isBlend': true,
            'otherUser': user1, // The person who sent the link
            'otherUserId': requesterUserId,
            'matchScore': matchScore ?? 0.0,
            'commonArtists': commonArtists,
            'blendType': 'link_joiner',
          }
        };

        await cosmos.insertOne('playlists', acceptorPlaylistData, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$acceptorPlaylistId"]'
        });
        
        print('[BLEND_PLAYLIST][DEBUG] ✅ Saved to DB for link joiner: $acceptorEmail');
      }
      
    } catch (e) {
      print('[BLEND_PLAYLIST][ERROR] ❌ Error saving to database for both users: $e');
    }
  }

  // Helper methods
  String _getOtherUserName(String currentUserEmail) {
    // Determine which user is the "other" user based on current user
    // This is a simplified approach - you might need more sophisticated logic
    return currentUserEmail.contains(user1.toLowerCase()) ? user2 : user1;
  }

  String _getOtherUserId(String currentUserEmail) {
    // Determine which user ID is the "other" user based on current user
    // This is a simplified approach - you might need more sophisticated logic
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser?.uid == requesterUserId) {
      return acceptorUserId ?? '';
    } else {
      return requesterUserId ?? '';
    }
  }

  // Background save to database (non-blocking)
  void _saveToDbInBackground(Map<String, dynamic> playlistData) {
    Future.microtask(() async {
      try {
        final cosmos = CosmosRestService();
        final headers = <String, String>{
          'x-ms-documentdb-partitionkey': '["${playlistData['id']}"]'
        };
        
        // Remove the pending sync flag before saving to DB
        final dbData = Map<String, dynamic>.from(playlistData);
        dbData.remove('_pendingSync');
        
        await cosmos.insertOne('playlists', dbData, extraHeaders: headers);
        print('[BLEND_PLAYLIST][DEBUG] ✅ Playlist saved to database in background');
      } catch (e) {
        print('[BLEND_PLAYLIST][ERROR] ❌ Error saving to database in background: $e');
      }
    });
  }

  String _getBlendDescription() {
    if (matchScore != null) {
      if (matchScore! > 85) {
        return "An amazing musical connection with ${matchScore!.toStringAsFixed(0)}% compatibility!";
      } else if (matchScore! >= 70) {
        return "A great musical blend with ${matchScore!.toStringAsFixed(0)}% shared taste!";
      } else if (matchScore! >= 45) {
        return "An interesting musical mix with ${matchScore!.toStringAsFixed(0)}% common ground!";
      } else {
        return "A diverse musical journey with ${matchScore!.toStringAsFixed(0)}% overlap!";
      }
    }
    return "Your personalized blend based on shared musical tastes!";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 24, 8, 45),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 255, 255, 0),
        elevation: 0,
        toolbarHeight: 56,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          if (matchScore != null)
            Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "${matchScore!.toStringAsFixed(0)}% Match",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          // Debug indicator to show blend type
          Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isLinkBasedBlend ? Colors.blue.withOpacity(0.7) : Colors.orange.withOpacity(0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isLinkBasedBlend ? "Link" : "Nearby",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _getSongsForCommonArtists(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  SizedBox(height: 16),
                  Text(
                    "Curating your blend playlist...",
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: Colors.white, size: 48),
                  SizedBox(height: 16),
                  Text(
                    "Error loading playlist",
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final playlist = snapshot.data ?? [];
          
          // Save the playlist when songs are loaded
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (playlist.isNotEmpty) {
              if (isLinkBasedBlend) {
                // Link-based: Save locally for current user + DB for both
                _saveBlendPlaylistForLinkBlend(context, playlist);
                print('[BLEND_PLAYLIST][DEBUG] 📱 Link-based blend detected');
              } else {
                // Proximity-based: Save locally + background DB save
                _saveBlendPlaylistLocally(context, playlist);
                print('[BLEND_PLAYLIST][DEBUG] 📍 Proximity-based blend detected');
              }
            }
          });
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header section
              Container(
                width: MediaQuery.of(context).size.width,
                height: 120,
                decoration: const BoxDecoration(
                  color: Color.fromARGB(255, 255, 255, 0),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.center,
                  children: [
                    Container(color: const Color.fromARGB(255, 255, 255, 0)),
                    Image.asset(
                      "lib/assets/blend_image.jpg",
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      top: 10,
                      child: Center(
                        child: Text(
                          "$user1 + $user2",
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Blend description
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Your Blend Music For $user1 + $user2",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (playlist.isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, color: Colors.green, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  isLinkBasedBlend ? "Saved for Both" : "Added to Playlists",
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      _getBlendDescription(),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    if (commonArtists.isNotEmpty) ...[
                      SizedBox(height: 8),
                      Text(
                        "Based on shared artists: ${commonArtists.take(3).join(', ')}${commonArtists.length > 3 ? ' and ${commonArtists.length - 3} more' : ''}",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                    // Debug info
                    SizedBox(height: 8),
                    Text(
                      "Blend Type: ${isLinkBasedBlend ? 'Link-based' : 'Proximity-based'}",
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white38,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Playlist section
              Expanded(
                child: playlist.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.music_note, color: Colors.white54, size: 64),
                            SizedBox(height: 16),
                            Text(
                              "No Songs Found",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              "Try exploring more artists to build your blend!",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              "${playlist.length} songs in your blend",
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          SizedBox(height: 8),
                          Expanded(
                            child: ListView.builder(
                              itemCount: playlist.length,
                              itemExtent: 70,
                              itemBuilder: (context, index) {
                                final song = playlist[index];
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: ListTile(
                                    leading: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(6),
                                        image: song['image'] != null && song['image'].isNotEmpty
                                            ? DecorationImage(
                                                image: NetworkImage(song['image']),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                        color: song['image'] == null || song['image'].isEmpty
                                            ? Colors.grey[800]
                                            : null,
                                      ),
                                      child: song['image'] == null || song['image'].isEmpty
                                          ? Icon(Icons.music_note, color: Colors.white54)
                                          : null,
                                    ),
                                    title: Text(
                                      song['name'] ?? 'Unknown',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      song['artist'] ?? "Unknown Artist",
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.play_arrow, color: Colors.white),
                                      onPressed: () {
                                        print('[BLEND_PLAYLIST][DEBUG] 🎵 Playing song: ${song['name']} by ${song['artist']}');
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Playing: ${song['name']}'),
                                            duration: Duration(seconds: 2),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
