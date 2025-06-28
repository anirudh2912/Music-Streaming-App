import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class RecentHistoryPage extends StatefulWidget {
  const RecentHistoryPage({super.key});

  @override
  State<RecentHistoryPage> createState() => _RecentHistoryPageState();
}

class _RecentHistoryPageState extends State<RecentHistoryPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<QuerySnapshot>? _historyStream;
  Map<String, dynamic> _songCache = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistoryData();
  }

  void _loadHistoryData() {
    final user = _auth.currentUser;
    if (user != null && user.email != null) {
      setState(() {
        _historyStream = _firestore
            .collection('userListeningStats')
            .doc(user.email)
            .collection('history')
            .orderBy('timestamp', descending: true)
            .limit(50)
            .snapshots();
        _isLoading = false;
      });
    }
  }

  // Function to fetch song details (image, full metadata) from NFTs collection
  Future<Map<String, dynamic>> _getSongDetails(String songName) async {
    // Check cache first
    if (_songCache.containsKey(songName)) {
      return _songCache[songName];
    }

    try {
      // Query the NFTs collection for the song
      QuerySnapshot songDoc = await _firestore
          .collection('nfts')
          .where('name', isEqualTo: songName)
          .limit(1)
          .get();

      if (songDoc.docs.isNotEmpty) {
        Map<String, dynamic> songData =
            songDoc.docs.first.data() as Map<String, dynamic>;

        // Format the image URL - assuming it's an IPFS URL
        String imageUrl = songData['image'] ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          // Convert IPFS URL to HTTP gateway URL
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }

        // Cache the result
        _songCache[songName] = {
          'imageUrl': imageUrl,
          'artist': songData['username'] ?? 'Unknown Artist',
          'name': songData['name'] ?? 'Unknown Song',
        };

        return _songCache[songName];
      }

      // Default if not found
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
          : StreamBuilder<QuerySnapshot>(
              stream: _historyStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Something went wrong',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No listening history found',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                // Process and group history items by date
                Map<String, List<DocumentSnapshot>> groupedHistory = {};

                for (var doc in snapshot.data!.docs) {
                  Map<String, dynamic> data =
                      doc.data() as Map<String, dynamic>;
                  Timestamp timestamp = data['timestamp'] as Timestamp;
                  DateTime date = timestamp.toDate();

                  String dateKey;
                  DateTime now = DateTime.now();
                  DateTime yesterday =
                      DateTime.now().subtract(const Duration(days: 1));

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

                  if (!groupedHistory.containsKey(dateKey)) {
                    groupedHistory[dateKey] = [];
                  }
                  groupedHistory[dateKey]!.add(doc);
                }

                return ListView.builder(
                  itemCount: groupedHistory.length,
                  itemBuilder: (context, index) {
                    String dateKey = groupedHistory.keys.elementAt(index);
                    List<DocumentSnapshot> items = groupedHistory[dateKey]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                              left: 16.0, top: 16.0, bottom: 8.0),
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
                            var item =
                                items[itemIndex].data() as Map<String, dynamic>;

                            return FutureBuilder<Map<String, dynamic>>(
                              future: _getSongDetails(item['songName']),
                              builder: (context, songSnapshot) {
                                if (songSnapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.grey,
                                    ),
                                    title: Text(
                                      "Loading...",
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  );
                                }

                                String imageUrl =
                                    songSnapshot.data?['imageUrl'] ??
                                        'assets/default_cover.png';
                                String artist = item['artistName'] ??
                                    songSnapshot.data?['artist'] ??
                                    'Unknown Artist';
                                String songName =
                                    item['songName'] ?? 'Unknown Song';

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
                                      errorBuilder:
                                          (context, error, stackTrace) {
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
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    artist,
                                    style: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.more_vert,
                                        color: Colors.white),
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
              },
            ),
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
