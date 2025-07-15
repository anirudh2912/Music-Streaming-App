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
      final cosmos = CosmosRestService();
      final docs = await cosmos.queryCosmos(
        url: '/userListeningHistory?userEmail=${Uri.encodeComponent(user.email!)}',
        method: 'GET',
      );
      final List<Map<String, dynamic>> history = List<Map<String, dynamic>>.from(docs);
      // Sort in Dart by timestamp descending and take the first 50
      history.sort((a, b) {
        final at = a['timestamp'] is DateTime
            ? a['timestamp']
            : DateTime.tryParse(a['timestamp'].toString()) ?? DateTime(1970);
        final bt = b['timestamp'] is DateTime
            ? b['timestamp']
            : DateTime.tryParse(b['timestamp'].toString()) ?? DateTime(1970);
        return bt.compareTo(at);
      });
      final limitedDocs = history.take(50).toList();
      setState(() {
        _history = limitedDocs;
        _isLoading = false;
      });
    }
  }

  // Function to fetch song details (image, full metadata) from NFTs collection
  Future<Map<String, dynamic>> _getSongDetails(String songName) async {
    if (_songCache.containsKey(songName)) {
      return _songCache[songName];
    }
    try {
      final cosmos = CosmosRestService();
      final songDoc = await cosmos.queryCosmos(
        url: '/nfts?name=${Uri.encodeComponent(songName)}',
        method: 'GET',
      );
      final song = (songDoc is List && songDoc.isNotEmpty) ? songDoc.first : songDoc;
      if (song != null) {
        String imageUrl = song['image'] ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }
        _songCache[songName] = {
          'imageUrl': imageUrl,
          'artist': song['username'] ?? 'Unknown Artist',
          'name': song['name'] ?? 'Unknown Song',
        };
        return _songCache[songName];
      }
      return {
        'imageUrl': 'assets/default_cover.png',
        'artist': 'Unknown Artist',
        'name': songName,
      };
    } catch (e) {
      print('Error fetching song details: $e');
      return {
        'imageUrl': 'assets/default_cover.png',
        'artist': 'Unknown Artist',
        'name': songName,
      };
    }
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
                  future: _getSongDetails(item['songName']),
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
