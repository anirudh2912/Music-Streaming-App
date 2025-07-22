import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class RecentHistoryPage extends StatefulWidget {
  const RecentHistoryPage({super.key});

  @override
  State<RecentHistoryPage> createState() => _RecentHistoryPageState();
}

class _RecentHistoryPageState extends State<RecentHistoryPage> {
  // CosmosDbService will be used for DB operations
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Map<String, dynamic>> _history = [];
  Map<String, dynamic> _songCache = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistoryData();
  }

  void _loadHistoryData() async {
    final user = _auth.currentUser;
    if (user != null && user.email != null) {
      setState(() {
        _isLoading = true;
      });
      
      try {
        final cosmos = CosmosRestService();
        
        // Use the findOne method with partition key header
        final response = await cosmos.findOne(
          'userListeningHistory', 
          user.email!,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["${user.email}"]'
          }
        );
        
        List<Map<String, dynamic>> songs = [];
        
        // Check if we got a valid response with songs array
        if (response != null && response['songs'] is List) {
          songs = List<Map<String, dynamic>>.from(response['songs']);
        }

        

        // Sort songs by timestamp descending
        songs.sort((a, b) {
          final at = a['timestamp'] is DateTime
              ? a['timestamp']
              : DateTime.tryParse(a['timestamp'].toString()) ?? DateTime(1970);
          final bt = b['timestamp'] is DateTime
              ? b['timestamp']
              : DateTime.tryParse(b['timestamp'].toString()) ?? DateTime(1970);
          return bt.compareTo(at);
        });

        // Take only the 50 most recent songs
        final limitedSongs = songs.take(50).toList();
        
        setState(() {
          _history = limitedSongs;
          _isLoading = false;
        });
        
      } catch (e) {
        print('Error loading history: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to load history. Please try again.')),
          );
        }
        setState(() => _isLoading = false);
      }
    }
  }

  // Function to fetch song details (image, full metadata) from NFTs collection
  Future<Map<String, dynamic>> _getSongDetails(String songName, {String? songId}) async {
    final cacheKey = songId ?? songName;
    if (_songCache.containsKey(cacheKey)) {
      return _songCache[cacheKey]!;
    }
    
    try {
      final cosmos = CosmosRestService();
      // Use the findOne method with partition key header
      final response = await cosmos.findOne(
        'nfts', 
        songId ?? songName,
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${songId ?? songName}"]'
        }
      );
      
      if (response != null) {
        String imageUrl = response['image']?.toString() ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }
        
        final songDetails = {
          'imageUrl': imageUrl,
          'artist': response['username']?.toString() ?? 'Unknown Artist',
          'name': response['name']?.toString() ?? songName,
        };
        
        _songCache[cacheKey] = songDetails;
        return songDetails;
      }
      
      // Fallback if no song found
      return _getDefaultSongDetails(songName);
      
    } catch (e) {
      print('Error fetching song details: $e');
      return _getDefaultSongDetails(songName);
    }
  }
  
  // Helper method to get default song details when actual data is not available
  Map<String, dynamic> _getDefaultSongDetails(String songName) {
    return {
      'imageUrl': 'assets/default_cover.png',
      'artist': 'Unknown Artist',
      'name': songName,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Recents',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildHistoryList(),
    );
  }

  Widget _buildHistoryList() {
    if (_history.isEmpty) {
      return const Center(
        child: Text(
          'No listening history found',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    // Group history by date
    Map<String, List<Map<String, dynamic>>> groupedHistory = {};
    for (var item in _history) {
      DateTime date = item['timestamp'] is DateTime
          ? item['timestamp']
          : DateTime.tryParse(item['timestamp'].toString()) ?? DateTime.now();
      String dateKey;
      DateTime now = DateTime.now();
      DateTime yesterday = now.subtract(const Duration(days: 1));
      if (date.year == now.year &&
          date.month == now.month &&
          date.day == now.day) {
        dateKey = "Today";
      } else if (date.year == yesterday.year &&
          date.month == yesterday.month &&
          date.day == yesterday.day) {
        dateKey = "Yesterday";
      } else {
        dateKey = DateFormat('E, MMM d, yyyy').format(date);
      }
      groupedHistory.putIfAbsent(dateKey, () => []).add(item);
    }

    return ListView.builder(
      itemCount: groupedHistory.length,
      itemBuilder: (context, index) {
        String dateKey = groupedHistory.keys.elementAt(index);
        List<Map<String, dynamic>> items = groupedHistory[dateKey]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding:
                  const EdgeInsets.only(left: 16.0, top: 16.0, bottom: 8.0),
              child: Text(
                dateKey,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              itemBuilder: (context, itemIndex) {
                var item = items[itemIndex];
                return FutureBuilder<Map<String, dynamic>>(
                  future: _getSongDetails(
                    item['songName'],
                    songId: item['songId']?.toString(),
                  ),
                  builder: (context, songSnapshot) {
                    if (songSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const ListTile(
                        leading: CircleAvatar(backgroundColor: Colors.grey),
                        title: Text("Loading...",
                            style: TextStyle(color: Colors.white)),
                      );
                    }
                    String imageUrl = songSnapshot.data?['imageUrl'] ??
                        'assets/default_cover.png';
                    String artist = item['artistName'] ??
                        songSnapshot.data?['artist'] ??
                        'Unknown Artist';
                    String songName = item['songName'] ?? 'Unknown Song';
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 4.0),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8.0),
                        child: Image.network(
                          imageUrl,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 48,
                              height: 48,
                              color: Colors.grey[800],
                              child: const Icon(Icons.music_note,
                                  color: Colors.white),
                            );
                          },
                        ),
                      ),
                      title: Text(
                        songName,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        artist,
                        style: TextStyle(color: Colors.grey[400], fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.more_vert, color: Colors.white),
                        onPressed: () {
                          // Show options menu
                        },
                      ),
                      onTap: () {
                        // Handle tap on history item
                      },
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }
}

// Optional time display helper extension
extension DateTimeExtension on DateTime {
  String timeAgo() {
    final now = DateTime.now();
    final difference = now.difference(this);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'just now';
    }
  }
}
