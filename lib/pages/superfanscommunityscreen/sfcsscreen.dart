import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart'; // Adjust path as needed
import 'package:uuid/uuid.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'ask_me_anything_screen.dart';
import '../album.dart';
import 'community_chatroom.dart';
import 'collectibles_page.dart';
import 'collectible_payment_page.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import '../buy_superfan/superfandescription.dart';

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
  }

  Future<void> fetchArtistName() async {
    bool hasName = widget.artistName != null && widget.artistName!.isNotEmpty;
    bool hasImage =
        widget.artistImage != null && widget.artistImage!.isNotEmpty;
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
    print('Fetching artist for id: ${artistId ?? 'null'}');
    if (artistId != null) {
      final artistDoc = await cosmosRestService.findOne('artists', artistId);
      print('Fetched data: ${artistDoc?.toString() ?? 'null'}');
      setState(() {
        artistName = artistDoc?['stageName'] ??
            artistDoc?['artistName'] ??
            'Artist Name';
        artistImage = artistDoc?['profileImage'] ?? '';
      });
    } else {
      setState(() {
        artistName = 'Artist Name';
        artistImage = '';
      });
    }
  }

  Future<void> fetchLatestCollectible() async {
    if (widget.artistId == null) return;
    final url =
        '${cosmosRestService.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/collectibles/docs';
    final body = {
      'query':
          'SELECT TOP 1 * FROM c WHERE c.artistId = @artistId ORDER BY c.dropTime DESC',
      'parameters': [
        {'name': '@artistId', 'value': widget.artistId}
      ]
    };
    final result = await cosmosRestService.queryCosmos(
        url: url, method: 'POST', body: body);
    final documents = result['Documents'] as List<dynamic>?;
    if (documents != null && documents.isNotEmpty) {
      setState(() {
        latestCollectible = documents.first;
      });
    }
  }

  Future<void> fetchLatestCollectibleDoc() async {
    final url =
        '${cosmosRestService.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/collectibles/docs';
    final body = {
      'query': 'SELECT TOP 1 * FROM c ORDER BY c.createdAt DESC',
      'parameters': []
    };
    final result = await cosmosRestService.queryCosmos(
        url: url, method: 'POST', body: body);
    final documents = result['Documents'] as List<dynamic>?;
    if (documents != null && documents.isNotEmpty) {
      setState(() {
        latestCollectibleDoc = documents.first;
      });
    } else {
      setState(() {
        latestCollectibleDoc = null;
      });
    }
  }

  Future<List<dynamic>> _fetchPosts() async {
    final url =
        '${cosmosRestService.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/posts/docs';
    final body = {
      'query':
          'SELECT * FROM c WHERE c.artistId = @artistId ORDER BY c.createdAt DESC',
      'parameters': [
        {'name': '@artistId', 'value': widget.artistId}
      ]
    };
    final result = await cosmosRestService.queryCosmos(
        url: url, method: 'POST', body: body);
    return result['Documents'] as List<dynamic>? ?? [];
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
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          children: [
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
                                fontWeight: FontWeight.bold, fontSize: 20),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Member since Apr 2025 | Valid till Apr 2026',
                            style:
                                TextStyle(fontSize: 15, color: Colors.black87),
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
            Builder(
              builder: (context) {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null) {
                  return const Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                    child: Text('Please log in to see posts.'),
                  );
                }
                return FutureBuilder<Map<String, dynamic>?>(
                  future: cosmosRestService
                      .find('users', {'uid': user.uid}).then(
                          (users) => users.isNotEmpty ? users.first : null),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (userSnapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text('User data error: ${userSnapshot.error}'),
                      );
                    }
                    final userData = userSnapshot.data;
                    final userSuperfans =
                        (userData?['superfans'] as List<dynamic>? ?? [])
                            .cast<String>();
                    final isSuperfan = userSuperfans.contains(widget.artistId);
                    return FutureBuilder<List<dynamic>>(
                      future: _fetchPosts(),
                      builder: (context, postSnapshot) {
                        if (postSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (postSnapshot.hasError) {
                          return Padding(
                            padding: const EdgeInsets.all(16.0),
                            child:
                                Text('Post query error: ${postSnapshot.error}'),
                          );
                        }
                        final posts = postSnapshot.data ?? [];
                        final filteredPosts = posts.where((data) {
                          final visibility = data['visibility'] ?? '';
                          if (widget.superFanMode) {
                            return visibility == 'SuperFans only';
                          } else {
                            return visibility == 'Everyone';
                          }
                        }).toList();
                        if (filteredPosts.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 8),
                            child: Text('No posts available.'),
                          );
                        }
                        return Column(
                          children: filteredPosts.map((data) {
                            final title = data['title'] as String?;
                            final description = data['description'] as String?;
                            final caption = data['caption'] as String?;
                            final rawMediaUrls = data['mediaUrls'];
                            List<String> mediaUrls = rawMediaUrls is List &&
                                    rawMediaUrls.isNotEmpty
                                ? rawMediaUrls.cast<String>()
                                : (data['imageUrl'] != null &&
                                        (data['imageUrl'] as String).isNotEmpty
                                    ? [data['imageUrl']]
                                    : <String>[]);
                            final rawMediaTypes = data['mediaTypes'];
                            List<String> mediaTypes = rawMediaTypes is List &&
                                    rawMediaTypes.isNotEmpty
                                ? rawMediaTypes.cast<String>()
                                : (data['mediaType'] != null &&
                                        (data['mediaType'] as String).isNotEmpty
                                    ? [data['mediaType']]
                                    : <String>[]);
                            return _PostCard(
                              title: title,
                              description: description,
                              caption: caption,
                              mediaUrls: mediaUrls,
                              mediaTypes: mediaTypes,
                              postId: data['id'],
                              artistId: widget.artistId,
                              superFanMode: widget.superFanMode,
                            );
                          }).toList(),
                        );
                      },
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
                        artist: 'Various Artists',
                        coverUrl: '',
                        musicFileUrl: '',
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
                            Text('Curated playlist',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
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
            Builder(
              builder: (context) {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null) {
                  return const Text('Please log in to see polls.');
                }
                final userId = user.uid;
                return FutureBuilder<Map<String, dynamic>?>(
                  future: cosmosRestService.find('users', {'uid': userId}).then(
                      (users) => users.isNotEmpty ? users.first : null),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final userData = userSnapshot.data;
                    final userSuperfans =
                        (userData?['superfans'] as List<dynamic>? ?? [])
                            .cast<String>();
                    final isSuperfan = userSuperfans.contains(widget.artistId);
                    return FutureBuilder<List<dynamic>>(
                      future: _fetchPolls(),
                      builder: (context, pollSnapshot) {
                        if (pollSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (pollSnapshot.hasError) {
                          return Padding(
                            padding: const EdgeInsets.all(16.0),
                            child:
                                Text('Poll query error: ${pollSnapshot.error}'),
                          );
                        }
                        final polls = pollSnapshot.data ?? [];
                        if (polls.isEmpty) {
                          return const Center(
                              child: Text('No polls available.'));
                        }
                        return Column(
                            children: polls.map((data) {
                          return _CosmosPollCard(
                            pollData: data,
                            userId: userId,
                            isSuperfan: isSuperfan,
                            cosmosRestService: cosmosRestService,
                          );
                        }).toList());
                      },
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 16),
            if (widget.superFanMode && latestCollectibleDoc != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: latestCollectibleDoc!['mediaUrl'] != null &&
                              latestCollectibleDoc!['mediaUrl']
                                  .toString()
                                  .isNotEmpty
                          ? Image.network(
                              latestCollectibleDoc!['mediaUrl'],
                              height: 50,
                              width: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  height: 50,
                                  width: 50,
                                  color: Colors.grey[300],
                                  child: const Icon(Icons.image,
                                      color: Colors.grey, size: 20),
                                );
                              },
                            )
                          : Container(
                              height: 50,
                              width: 50,
                              color: Colors.grey[300],
                              child: const Icon(Icons.image,
                                  color: Colors.grey, size: 20),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      (latestCollectibleDoc!['editionType'] ==
                                              'Platinum')
                                          ? Colors.pink
                                          : Colors.grey,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  (latestCollectibleDoc!['editionType'] ==
                                          'Platinum')
                                      ? 'Rare'
                                      : 'Common',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 9),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            latestCollectibleDoc!['name'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Price: ₹${latestCollectibleDoc!['price'] ?? 0}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black54),
                          ),
                          if (latestCollectibleDoc!['dropTime'] != null)
                            Text(
                              'Drop: ${DateFormat('MMM d, h:mm a').format(DateTime.parse(latestCollectibleDoc!['dropTime']))}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black87),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () {
                        final isArtistDrop =
                            latestCollectibleDoc!['artistId'] ==
                                widget.artistId;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => CollectiblesPage(
                              initialTab: isArtistDrop ? 1 : 0,
                              artistId: widget.artistId!,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF00B8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        elevation: 0,
                      ),
                      child: const Text('Claim',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                    ),
                  ],
                ),
              ),
            if (widget.superFanMode) const SizedBox(height: 24),
          ],
        ),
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
  final String? title;
  final String? description;
  final String? caption;
  final List<String> mediaUrls;
  final List<String> mediaTypes;
  final String? postId;
  final String? artistId;
  final bool superFanMode;
  const _PostCard({
    this.title,
    this.description,
    this.caption,
    this.mediaUrls = const [],
    this.mediaTypes = const [],
    this.postId,
    this.artistId,
    this.superFanMode = false,
  });

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _showVideo = false;
  bool _showEmojiPicker = false;
  OverlayEntry? _emojiOverlay;
  Map<String, dynamic> reactions = {};
  String? userReaction;
  final List<String> emojiSet = [
    '❤️',
    '😂',
    '😮',
    '😢',
    '👍',
    '👎',
    '🔥',
    '🎉'
  ];
  bool _showComments = false;
  bool _isEmojiPickerOpen = false;
  String? _replyToCommentId;
  String? _replyToCommentUsername;
  String? _editingCommentId;
  String _editingCommentText = '';
  late CosmosRestService cosmosRestService;

  @override
  void initState() {
    super.initState();
    cosmosRestService = CosmosRestService();
    _fetchReactions();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _removeEmojiOverlay();
    super.dispose();
  }

  Future<void> _fetchReactions() async {
    if (widget.postId == null) return;
    final postDoc = await cosmosRestService.findOne('posts', widget.postId!);
    if (postDoc != null && postDoc['reactions'] != null) {
      setState(() {
        reactions = Map<String, dynamic>.from(postDoc['reactions']);
      });
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && reactions.containsKey(user.uid)) {
      setState(() {
        userReaction = reactions[user.uid];
      });
    } else {
      setState(() {
        userReaction = null;
      });
    }
  }

  Future<void> _setReaction(String? emoji) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || widget.postId == null) return;
    final postDoc = await cosmosRestService.findOne('posts', widget.postId!);
    if (postDoc == null) return;
    Map<String, dynamic> newReactions =
        Map<String, dynamic>.from(postDoc['reactions'] ?? {});
    if (emoji == null) {
      newReactions.remove(user.uid);
    } else {
      newReactions[user.uid] = emoji;
    }
    await cosmosRestService.updateOne('posts', widget.postId!, {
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
    int displayCount = imageUrls.length > 3 ? 3 : imageUrls.length;
    double imageWidth = 120;
    double imageHeight = 140;
    double overlap = 40.0;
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
          height: imageHeight,
          width: imageWidth +
              (displayCount - 1) * overlap +
              (imageUrls.length > 3 ? overlap : 0),
          child: Stack(
            children: [
              for (int i = 0; i < displayCount; i++)
                Positioned(
                  left: i * overlap,
                  child: Transform.rotate(
                    angle: i == 0 ? -0.12 : (i == 1 ? 0.0 : 0.10),
                    child: i == displayCount - 1 && imageUrls.length > 3
                        ? Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  imageUrls[i],
                                  width: imageWidth,
                                  height: imageHeight,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '+${imageUrls.length - 3}',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(
                              imageUrls[i],
                              width: imageWidth,
                              height: imageHeight,
                              fit: BoxFit.cover,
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

  Future<List<dynamic>> _fetchComments() async {
    final url =
        '${cosmosRestService.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/comments/docs';
    final body = {
      'query':
          'SELECT * FROM c WHERE c.postId = @postId AND c.parentId IS NULL ORDER BY c.timestamp ASC',
      'parameters': [
        {'name': '@postId', 'value': widget.postId}
      ]
    };
    final result = await cosmosRestService.queryCosmos(
        url: url, method: 'POST', body: body);
    return result['Documents'] as List<dynamic>? ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final reactionCounts = _reactionCounts();
    final hasReactions = reactionCounts.values.any((count) => count > 0);

    if (widget.mediaUrls.length > 1) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildImageCollage(widget.mediaUrls, widget.mediaTypes),
        ],
      );
    }

    final isSuperfanOnly = widget.superFanMode;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isSuperfanOnly ? Color(0xFF6C6A6A) : Color(0xFF251440),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.title != null && widget.title!.isNotEmpty)
              Text(widget.title!,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.white)),
            if (widget.description != null &&
                widget.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(widget.description!,
                  style: const TextStyle(fontSize: 14, color: Colors.white)),
            ],
            if (widget.caption != null && widget.caption!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(widget.caption!,
                  style: const TextStyle(fontSize: 14, color: Colors.white)),
            ],
            if (widget.mediaUrls.length == 1 &&
                widget.mediaTypes.length == 1) ...[
              const SizedBox(height: 10),
              if (widget.mediaUrls[0].isEmpty ||
                  widget.mediaUrls[0] == 'https:///')
                Container(
                  width: double.infinity,
                  height: 300,
                  color: Colors.red[100],
                  child: Center(
                    child: Text('No media found',
                        style: TextStyle(color: Colors.red, fontSize: 16)),
                  ),
                )
              else if (widget.mediaTypes[0] == 'image')
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    widget.mediaUrls[0],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: 300,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: double.infinity,
                        height: 300,
                        color: Colors.red[100],
                        child: Center(
                          child: Text('Failed to load image',
                              style:
                                  TextStyle(color: Colors.red, fontSize: 16)),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        width: double.infinity,
                        height: 300,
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
              else if (widget.mediaTypes[0] == 'video')
                GestureDetector(
                  onTap: () async {
                    if (!_isVideoInitialized) {
                      _videoController =
                          VideoPlayerController.network(widget.mediaUrls[0]);
                      await _videoController!.initialize();
                      setState(() {
                        _isVideoInitialized = true;
                        _showVideo = true;
                      });
                      _videoController!.play();
                    } else {
                      setState(() {
                        _showVideo = !_showVideo;
                        _showVideo
                            ? _videoController!.play()
                            : _videoController!.pause();
                      });
                    }
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 300,
                          color: Colors.black12,
                          child: _showVideo &&
                                  _isVideoInitialized &&
                                  _videoController != null
                              ? AspectRatio(
                                  aspectRatio:
                                      _videoController!.value.aspectRatio,
                                  child: VideoPlayer(_videoController!),
                                )
                              : Container(
                                  width: double.infinity,
                                  height: 300,
                                  color: Colors.black26,
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.videocam,
                                            color: Colors.white, size: 48),
                                        SizedBox(height: 8),
                                        Text('Tap to play video',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 14)),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                        if (!_showVideo || !_isVideoInitialized)
                          Icon(Icons.play_circle_fill,
                              color: Colors.white, size: 48),
                      ],
                    ),
                  ),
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
              const SizedBox(height: 10),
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
                  if (!widget.superFanMode)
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
            if (!widget.superFanMode && _showComments)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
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
                                            Text(data['text'] ?? '',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14)),
                                            Row(
                                              children: [
                                                Wrap(
                                                  spacing: 4,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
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
                                                SizedBox(width: 12),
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
                                                  SizedBox(width: 8),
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
                                                    icon: Icon(Icons.delete,
                                                        color: Colors.red[300],
                                                        size: 18),
                                                    onPressed: () async {
                                                      await cosmosRestService
                                                          .deleteOne('comments',
                                                              commentId,
                                                              extraHeaders: {
                                                            'x-ms-documentdb-partitionkey':
                                                                '["$commentId"]'
                                                          });
                                                      setState(
                                                          () {}); // Refresh UI
                                                    },
                                                    tooltip: 'Delete',
                                                  ),
                                                ],
                                              ],
                                            ),
                                            _RepliesList(
                                              postId: widget.postId!,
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
                      postId: widget.postId!,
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
    if (user == null) return;
    final users =
        await widget.cosmosRestService.find('users', {'uid': user.uid});
    final userDoc = users.isNotEmpty ? users.first : null;
    final userData = userDoc ?? {};
    String username = userData['name']?.trim().isNotEmpty == true
        ? userData['name']
        : userData['username']?.trim().isNotEmpty == true
            ? userData['username']
            : user.displayName?.trim().isNotEmpty == true
                ? user.displayName!
                : 'User';
    final commentData = {
      'id': _uuid.v4(),
      'userId': user.uid,
      'username': username,
      'userImage': userData['profileImage'] ?? '',
      'text': _controller.text.trim(),
      'timestamp': DateTime.now().toIso8601String(),
      'likes': [],
      'parentId': widget.replyToCommentId,
      'postId': widget.postId,
      'edited': false,
    };
    if (widget.editingCommentId != null) {
      await widget.cosmosRestService
          .updateOne('comments', widget.editingCommentId!, {
        r'$set': {'text': _controller.text.trim(), 'edited': true}
      });
      if (widget.onCancelEdit != null) widget.onCancelEdit!();
    } else {
      await widget.cosmosRestService.insertOne('comments', commentData);
      if (widget.onSend != null) widget.onSend!();
    }
    _controller.clear();
    setState(() {
      _isSending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (widget.replyToCommentId != null)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Text('Replying to ${widget.replyToCommentUsername ?? ''}',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        if (widget.editingCommentId != null)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Text('Editing',
                style: TextStyle(color: Colors.amber, fontSize: 12)),
          ),
        Expanded(
          child: TextField(
            controller: _controller,
            decoration: InputDecoration(
              hintText: widget.editingCommentId != null
                  ? 'Edit comment...'
                  : widget.replyToCommentId != null
                      ? 'Write a reply...'
                      : 'Add a comment...',
              hintStyle: TextStyle(color: Colors.white54),
              filled: true,
              fillColor: Color(0xFF251440),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            style: TextStyle(color: Colors.white),
            minLines: 1,
            maxLines: 3,
          ),
        ),
        IconButton(
          icon: _isSending
              ? CircularProgressIndicator()
              : Icon(Icons.send, color: Colors.white),
          onPressed: _isSending ? null : _sendComment,
        ),
        if ((widget.replyToCommentId != null ||
                widget.editingCommentId != null) &&
            widget.onCancelEdit != null)
          IconButton(
            icon: Icon(Icons.close, color: Colors.white54),
            onPressed: widget.onCancelEdit,
          ),
      ],
    );
  }
}

class _RepliesList extends StatelessWidget {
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

  Future<List<dynamic>> _fetchReplies() async {
    final url =
        '${cosmosRestService.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/comments/docs';
    final body = {
      'query':
          'SELECT * FROM c WHERE c.postId = @postId AND c.parentId = @parentId ORDER BY c.timestamp ASC',
      'parameters': [
        {'name': '@postId', 'value': postId},
        {'name': '@parentId', 'value': parentCommentId}
      ]
    };
    final result = await cosmosRestService.queryCosmos(
        url: url, method: 'POST', body: body);
    return result['Documents'] as List<dynamic>? ?? [];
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _fetchReplies(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox.shrink();
        }
        final replies = snapshot.data ?? [];
        if (replies.isEmpty) return SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(left: 32.0, top: 4),
          child: Column(
            children: replies.map((data) {
              final replyId = data['id'];
              final user = FirebaseAuth.instance.currentUser;
              final isOwn = user != null && data['userId'] == user.uid;
              final likes = List<String>.from(data['likes'] ?? []);
              final isLiked = user != null && likes.contains(user.uid);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundImage:
                            data['userImage'] != null && data['userImage'] != ''
                                ? NetworkImage(data['userImage'])
                                : null,
                        backgroundColor: Colors.white24,
                        child:
                            data['userImage'] == null || data['userImage'] == ''
                                ? Icon(Icons.person, color: Colors.white)
                                : null,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(data['username'] ?? 'User',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13)),
                                SizedBox(width: 8),
                                Text(_formatCommentTime(data['timestamp']),
                                    style: TextStyle(
                                        color: Colors.white54, fontSize: 10)),
                              ],
                            ),
                            Text(data['text'] ?? '',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 13)),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Wrap(
                                spacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                        isLiked
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        color: isLiked
                                            ? Colors.pink
                                            : Colors.white54,
                                        size: 18),
                                    onPressed: user == null
                                        ? null
                                        : () async {
                                            if (isLiked) {
                                              await cosmosRestService.updateOne(
                                                  'comments', replyId, {
                                                r'$pull': {'likes': user.uid}
                                              });
                                            } else {
                                              await cosmosRestService.updateOne(
                                                  'comments', replyId, {
                                                r'$push': {'likes': user.uid}
                                              });
                                            }
                                          },
                                    tooltip: isLiked ? 'Unlike' : 'Like',
                                    constraints: BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                  ),
                                  Text('${likes.length}',
                                      style: TextStyle(
                                          color: Colors.white70, fontSize: 12)),
                                  TextButton(
                                    onPressed: user == null
                                        ? null
                                        : () {
                                            onReply(replyId,
                                                data['username'] ?? 'User');
                                          },
                                    child: Text('Reply',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12),
                                        overflow: TextOverflow.ellipsis,
                                        softWrap: false),
                                    style: TextButton.styleFrom(
                                        minimumSize: Size(0, 0),
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 4)),
                                  ),
                                  if (isOwn) ...[
                                    IconButton(
                                      icon: Icon(Icons.edit,
                                          color: Colors.white54, size: 16),
                                      onPressed: () {
                                        onEdit(replyId, data['text'] ?? '');
                                      },
                                      tooltip: 'Edit',
                                      constraints: BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.delete,
                                          color: Colors.red[300], size: 16),
                                      onPressed: () async {
                                        await cosmosRestService.deleteOne(
                                            'comments', replyId, extraHeaders: {
                                          'x-ms-documentdb-partitionkey':
                                              '["$replyId"]'
                                        });
                                      },
                                      tooltip: 'Delete',
                                      constraints: BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

class SfcsBottomNavBar extends StatelessWidget {
  final String artistId;
  const SfcsBottomNavBar({Key? key, required this.artistId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (context) =>
                        AskMeAnythingScreen(artistId: artistId)),
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 28),
                SizedBox(height: 4),
                Text('Live',
                    style: TextStyle(fontSize: 12, color: Colors.black)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (context) =>
                        CommunityChatRoom(artistId: artistId)),
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chat_bubble_outline, size: 28),
                SizedBox(height: 4),
                Text('Chatroom',
                    style: TextStyle(fontSize: 12, color: Colors.black)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (context) => CollectiblesPage(artistId: artistId)),
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.card_giftcard, size: 28),
                SizedBox(height: 4),
                Text('Collectibles',
                    style: TextStyle(fontSize: 12, color: Colors.black)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SfcsScreen extends StatelessWidget {
  final String? artistId;
  final String? artistImage;
  final String? artistName;
  const SfcsScreen({Key? key, this.artistId, this.artistImage, this.artistName})
      : super(key: key);

  Future<bool> _isSuperFan(String userId, String artistId,
      CosmosRestService cosmosRestService) async {
    final users = await cosmosRestService.find('users', {'uid': userId});
    final userDoc = users.isNotEmpty ? users.first : null;
    if (userDoc == null) return false;
    final superfans =
        (userDoc['superfans'] as List<dynamic>? ?? []).cast<String>();
    return superfans.contains(artistId);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final cosmosRestService = CosmosRestService();
    if (user == null || artistId == null) {
      Future.microtask(() {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => SuperfandescriptionPage(
              artistId: artistId ?? '',
              artistName: '',
              image: '',
              artistData: {},
            ),
          ),
        );
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return FutureBuilder<bool>(
      future: _isSuperFan(user.uid, artistId!, cosmosRestService),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (!snapshot.data!) {
          Future.microtask(() {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => SuperfandescriptionPage(
                  artistId: artistId!,
                  artistName: '',
                  image: '',
                  artistData: {},
                ),
              ),
            );
          });
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return Scaffold(
          backgroundColor: Colors.white,
          body: SfcsContent(
            artistId: artistId,
            artistImage: artistImage,
            artistName: artistName,
            superFanMode: true,
          ),
          bottomNavigationBar: SfcsBottomNavBar(artistId: artistId!),
        );
      },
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

class MusicPlayerScreen extends StatelessWidget {
  final String title;
  final String artist;
  final String coverUrl;
  final String musicFileUrl;

  const MusicPlayerScreen({
    Key? key,
    required this.title,
    required this.artist,
    required this.coverUrl,
    required this.musicFileUrl,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_note, size: 100, color: Colors.grey),
            SizedBox(height: 20),
            Text(title,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text(artist, style: TextStyle(fontSize: 18, color: Colors.grey)),
            SizedBox(height: 30),
            Text('Music player functionality coming soon...',
                style: TextStyle(fontSize: 16, color: Colors.grey)),
          ],
        ),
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
