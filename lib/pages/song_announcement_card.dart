import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class SongAnnouncementCard extends StatefulWidget {
  final Map<String, dynamic> artistData;

  const SongAnnouncementCard({super.key, required this.artistData});

  @override
  State<SongAnnouncementCard> createState() => _SongAnnouncementCardState();
}

class _SongAnnouncementCardState extends State<SongAnnouncementCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchLatestAnnouncement(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error fetching announcements'));
        }
        final announcements = snapshot.data ?? [];
        final announcementData = announcements.isNotEmpty
            ? announcements.first
            : {
                'title': 'New Song is releasing Soon',
                'imageUrl': 'lib/assets/dragons.jpg',
                'timestamp': DateTime.now(),
                'comments': []
              };
        return Card(
          clipBehavior: Clip.antiAlias,
          color: const Color(0xFF25114D),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      announcementData['title'],
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _formatTimestamp(announcementData['timestamp']),
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                child: Image.network(
                  announcementData['imageUrl'].startsWith('ipfs://')
                      ? announcementData['imageUrl']
                          .replaceFirst('ipfs://', 'https://ipfs.io/ipfs/')
                      : announcementData['imageUrl'],
                  fit: BoxFit.cover,
                  height: 200,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset(
                      'lib/assets/dragons.jpg',
                      fit: BoxFit.cover,
                      height: 200,
                      width: double.infinity,
                    );
                  },
                ),
              ),
              AnimatedCrossFade(
                crossFadeState: _isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 300),
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Text(
                            'Comments',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 8),
                          Text(
                            '${(announcementData['comments'] as List<dynamic>?)?.length ?? 0} | 800 reacts',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    ...(announcementData['comments'] as List<dynamic>?)
                            ?.map(
                              (comment) => Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundImage:
                                          AssetImage('assets/user.jpg'),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            comment['userName'] ?? 'Unknown',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            _formatTimestamp(
                                                comment['timestamp']),
                                            style: TextStyle(
                                                color: Colors.white54,
                                                fontSize: 12),
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            comment['text'] ?? '',
                                            style:
                                                TextStyle(color: Colors.white),
                                          ),
                                          SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Icon(Icons.favorite_border,
                                                  size: 18,
                                                  color: Colors.white70),
                                              SizedBox(width: 6),
                                              Text(
                                                '${comment['likes'] ?? 0}',
                                                style: TextStyle(
                                                    color: Colors.white),
                                              ),
                                              SizedBox(width: 16),
                                              Icon(Icons.mode_comment_outlined,
                                                  size: 18,
                                                  color: Colors.white70),
                                              SizedBox(width: 6),
                                              Text(
                                                '${comment['replies']?.length ?? 0}',
                                                style: TextStyle(
                                                    color: Colors.white),
                                              ),
                                              SizedBox(width: 16),
                                              Icon(Icons.share,
                                                  size: 18,
                                                  color: Colors.white70),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            ?.toList() ??
                        [],
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Write your message',
                                  border: InputBorder.none,
                                  hintStyle: TextStyle(color: Colors.purple),
                                ),
                                onSubmitted: (value) async {
                                  if (value.trim().isNotEmpty) {
                                    // await FirebaseFirestore.instance
                                    //     .collection('announcements')
                                    //     .doc(announcements.first.id)
                                    //     .update({
                                    //   'comments': FieldValue.arrayUnion([
                                    //     {
                                    //       'userName': 'Current User',
                                    //       'text': value.trim(),
                                    //       'timestamp': FieldValue.serverTimestamp(),
                                    //       'likes': 0,
                                    //       'replies': [],
                                    //     }
                                    //   ])
                                    // });
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              onPressed: () {},
                              icon:
                                  const Icon(Icons.send, color: Colors.purple),
                            ),
                            IconButton(
                              onPressed: () {},
                              icon: const Icon(Icons.emoji_emotions_outlined,
                                  color: Colors.purple),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Unknown time';
    DateTime date;
    if (timestamp is DateTime) {
      date = timestamp;
    } else if (timestamp is String) {
      date = DateTime.tryParse(timestamp) ?? DateTime.now();
    } else {
      date = DateTime.now();
    }
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}hr ago';
    } else {
      return '${difference.inMinutes}m ago';
    }
  }

  Future<List<Map<String, dynamic>>> _fetchLatestAnnouncement() async {
    final cosmos = CosmosRestService();
    final docs = await cosmos.queryCosmos(
      url:
          '/announcements?username=${Uri.encodeComponent(widget.artistData['username'])}',
      method: 'GET',
    );
    final List<Map<String, dynamic>> announcements =
        List<Map<String, dynamic>>.from(docs);
    // Sort in Dart by timestamp descending and take the first
    announcements.sort((a, b) {
      final at = a['timestamp'] is DateTime
          ? a['timestamp']
          : DateTime.tryParse(a['timestamp'].toString()) ?? DateTime(1970);
      final bt = b['timestamp'] is DateTime
          ? b['timestamp']
          : DateTime.tryParse(b['timestamp'].toString()) ?? DateTime(1970);
      return bt.compareTo(at);
    });
    return announcements.isNotEmpty ? [announcements.first] : [];
  }
}
