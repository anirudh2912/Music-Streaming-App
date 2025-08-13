import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:stream_video/stream_video.dart' as stream_core;
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import '../live_rooms/live_stream_screen.dart';
import 'dart:async'; // Added for Timer
import 'community_chatroom.dart';
import 'collectibles_page.dart';

class AskMeAnythingScreen extends StatefulWidget {
  final String artistId;
  final bool showBottomNav;

  const AskMeAnythingScreen({
    super.key,
    required this.artistId,
    this.showBottomNav = true,
  });

  @override
  State<AskMeAnythingScreen> createState() => _AskMeAnythingScreenState();
}

class _AskMeAnythingScreenState extends State<AskMeAnythingScreen> with TickerProviderStateMixin {
  final CosmosRestService _cosmosService = CosmosRestService();
  List<Map<String, dynamic>> _topQuestions = [];
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _pastEvents = [];
  bool _isLoading = true;
  late TabController _tabController;
  int _selectedTabIndex = 0;
  String _artistName = '';
  int _bottomIndex = 0;

  // Countdown timer
  late Timer _timer;
  Duration _timeUntilEvent = const Duration(hours: 23, minutes: 45, seconds: 30);

  // Auth helpers
  User? get _currentUser => FirebaseAuth.instance.currentUser;
  String get _currentUserId => _currentUser?.uid ?? 'anonymous_user';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedTabIndex = _tabController.index;
      });
    });
    _loadTopQuestions();
    _loadEvents();
    _loadPastEvents();
    _loadArtistName();
    _startCountdownTimer();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _timer.cancel();
    super.dispose();
  }

  void _startCountdownTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_timeUntilEvent.inSeconds > 0) {
            _timeUntilEvent = _timeUntilEvent - const Duration(seconds: 1);
          } else {
            timer.cancel();
          }
        });
      }
    });
  }

  String _formatDuration(Duration duration) {
    int hours = duration.inHours;
    int minutes = duration.inMinutes.remainder(60);
    int seconds = duration.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')} hour\n${minutes.toString().padLeft(2, '0')} min\n${seconds.toString().padLeft(2, '0')} sec';
  }

  Future<String> _getCurrentUserName() async {
    final displayName = _currentUser?.displayName;
    if (displayName != null && displayName.trim().isNotEmpty) {
      return displayName.trim();
    }
    return 'Anonymous';
  }

  Future<bool> _sendQuestion(String text) async {
    if (text.trim().isEmpty) return false;

    try {
      final senderName = await _getCurrentUserName();
      final messageId = '${_currentUserId}_${DateTime.now().millisecondsSinceEpoch}';
      final chatRoomId = 'community_chat_room_${widget.artistId}';

      final messageData = <String, dynamic>{
        'id': messageId,
        'artistId': widget.artistId,
        'senderId': _currentUserId,
        'senderName': senderName,
        'text': text.trim(),
        'timestamp': DateTime.now().toIso8601String(),
        'reactions': <String, String>{},
        'parentId': null,
        'chatRoomId': chatRoomId,
        'type': 'question',
        'origin': 'ask_me_anything',
      };

      await _cosmosService.insertOne('community_live_chat', messageData);
      if (mounted) {
        await _loadTopQuestions();
      }
      return true;
    } catch (e) {
      developer.log('Failed to send question: $e');
      return false;
    }
  }

  Future<void> _openAskQuestionDialog() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Ask a question'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            style: const TextStyle(color: Colors.black),
            cursorColor: Colors.black,
            decoration: const InputDecoration(
              hintText: 'Type your question...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = controller.text;
                Navigator.of(ctx).pop();
                final ok = await _sendQuestion(text);
                if (!mounted) return;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  final snackBar = SnackBar(
                    content: Text(ok ? 'Question sent to everyone' : 'Failed to send question'),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                });
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleLiveTap() async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Checking live status...')),
      );

      // Check for active live rooms with proper criteria
      final rooms = await _cosmosService.find('live_rooms', {
        'hostId': widget.artistId,
        'isLive': true,
        'isActive': true,
      });

      // Hide loading indicator
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (rooms.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Not live at the moment'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Find the most recent active live room
      final activeRoom = rooms.firstWhere(
        (room) => 
          room['isLive'] == true && 
          room['isActive'] == true && 
          room['hostId'] == widget.artistId,
        orElse: () => rooms.first,
      );

      final roomId = (activeRoom['id'] ?? activeRoom['callId'] ?? '').toString();
      if (roomId.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to join: invalid room configuration'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Additional validation - check if room is actually live
      if (activeRoom['isLive'] != true || activeRoom['isActive'] != true) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Artist is not currently live'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Show joining message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Joining live stream...')),
      );

      final call = stream_core.StreamVideo.instance.makeCall(
        callType: stream_core.StreamCallType.liveStream(),
        id: roomId,
      );
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.disabled(),
      );

      final result = await call.join();
      if (!mounted) return;
      
      // Hide joining message
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      
      if (!result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to join live stream: ${result.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Successfully joined - navigate to live stream
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LiveStreamScreen(
            call: call,
            isHost: false,
            roomId: roomId,
            roomTitle: activeRoom['title']?.toString(),
            hostName: activeRoom['hostName']?.toString(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error checking live status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _loadTopQuestions() async {
    try {
      final results = await _cosmosService.find('community_live_chat', {
        'artistId': widget.artistId,
        'type': 'question',
      });

      final now = DateTime.now();
      final processed = results.map((msg) {
        DateTime? ts;
        final rawTs = msg['timestamp'];
        if (rawTs is String) {
          ts = DateTime.tryParse(rawTs);
        } else if (rawTs is Map<String, dynamic> && rawTs.containsKey('\$date')) {
          ts = DateTime.tryParse(rawTs['\$date'] ?? '');
        }

        final reactions = Map<String, String>.from(msg['reactions'] ?? {});
        final likesCount = reactions.values
            .where((e) => e == '👍' || e == '❤️')
            .length;

        return <String, dynamic>{
          'text': (msg['text'] ?? '').toString(),
          'timestampParsed': ts ?? now,
          'likesCount': likesCount,
        };
      }).toList();

      processed.sort((a, b) {
        final byLikes = (b['likesCount'] as int).compareTo(a['likesCount'] as int);
        if (byLikes != 0) return byLikes;
        final aTs = a['timestampParsed'] as DateTime;
        final bTs = b['timestampParsed'] as DateTime;
        return bTs.compareTo(aTs);
      });

      if (mounted) {
        setState(() {
          _topQuestions = processed.take(2).toList();
        });
      }
    } catch (e) {
      developer.log('Failed to load top questions: $e');
    }
  }

  Future<void> _loadEvents() async {
    try {
      final events = await _cosmosService.find('events', {
        'artistId': widget.artistId,
      });

      // Filter for upcoming events only
      final now = DateTime.now();
      final upcomingEvents = events.where((event) {
        final eventDate = _parseEventDate(event);
        return eventDate != null && eventDate.isAfter(now);
      }).toList();

      if (mounted) {
        setState(() {
          _events = upcomingEvents;
          _isLoading = false;
        });
      }
    } catch (e) {
      developer.log('Failed to load events: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadPastEvents() async {
    try {
      final events = await _cosmosService.find('events', {
        'artistId': widget.artistId,
      });

      // Filter for past events only
      final now = DateTime.now();
      final pastEvents = events.where((event) {
        final eventDate = _parseEventDate(event);
        return eventDate != null && eventDate.isBefore(now);
      }).toList();

      // Sort past events by date (most recent first)
      pastEvents.sort((a, b) {
        final aDate = _parseEventDate(a);
        final bDate = _parseEventDate(b);
        if (aDate == null || bDate == null) return 0;
        return bDate.compareTo(aDate); // Most recent first
      });

      if (mounted) {
        setState(() {
          _pastEvents = pastEvents;
        });
      }
    } catch (e) {
      developer.log('Failed to load past events: $e');
    }
  }

  DateTime? _parseEventDate(Map<String, dynamic> event) {
    final dateField = event['date'] ?? event['eventDate'] ?? event['startDate'];
    if (dateField is String) {
      return DateTime.tryParse(dateField);
    } else if (dateField is Map<String, dynamic> && dateField.containsKey('\$date')) {
      return DateTime.tryParse(dateField['\$date'] ?? '');
    }
    return null;
  }

  Future<void> _loadArtistName() async {
    try {
      final artists = await _cosmosService.find('artists', {
        'id': widget.artistId,
      });
      
      if (artists.isNotEmpty) {
        final artist = artists.first;
        final name = artist['name'] ?? artist['artistName'] ?? artist['displayName'] ?? widget.artistId;
        if (mounted) {
          setState(() {
            _artistName = name.toString();
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _artistName = widget.artistId;
          });
        }
      }
    } catch (e) {
      developer.log('Failed to load artist name: $e');
      if (mounted) {
        setState(() {
          _artistName = widget.artistId;
        });
      }
    }
  }

  Future<void> _reloadAll() async {
    await Future.wait([
      _loadEvents(),
      _loadPastEvents(),
      _loadTopQuestions(),
      _loadArtistName(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Ask me Anything',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blue,
          indicatorWeight: 3,
          labelColor: Colors.black,
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Past'),
          ],
        ),
      ),
              body: RefreshIndicator(
          onRefresh: _reloadAll,
          child: TabBarView(
            controller: _tabController,
            children: [
              // Upcoming Tab
              SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    // Live Event Countdown Section
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          // Live tag - only show if there's an active live stream
                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: _cosmosService.find('live_rooms', {
                              'hostId': widget.artistId,
                              'isLive': true,
                              'isActive': true,
                            }),
                            builder: (context, snapshot) {
                              if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      '${snapshot.data!.length} live',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                          const SizedBox(height: 20),
                          
                          // Countdown timer
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildCountdownItem(_timeUntilEvent.inHours.toString().padLeft(2, '0'), 'hour'),
                              _buildCountdownItem(_timeUntilEvent.inMinutes.remainder(60).toString().padLeft(2, '0'), 'min'),
                              _buildCountdownItem(_timeUntilEvent.inSeconds.remainder(60).toString().padLeft(2, '0'), 'sec'),
                            ],
                          ),
                          const SizedBox(height: 20),
                          
                          // Artist name
                          Text(
                            _artistName.isNotEmpty ? _artistName : 'Loading...',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // Action buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Live button
                              GestureDetector(
                                onTap: _handleLiveTap,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.pink,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'Live',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Q/A button
                              GestureDetector(
                                onTap: _openAskQuestionDialog,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.pink,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Q/A',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Top Questions Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Top Question',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              // Navigate to all questions
                            },
                            child: const Text(
                              'See all',
                              style: TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Questions list
                    ..._topQuestions.map((q) {
                      final ts = q['timestampParsed'] as DateTime?;
                      final diff = ts != null ? DateTime.now().difference(ts) : null;
                      String timeAgo = '';
                      if (diff != null) {
                        if (diff.inMinutes < 60) {
                          timeAgo = '${diff.inMinutes}m ago';
                        } else if (diff.inHours < 24) {
                          timeAgo = '${diff.inHours}hr ago';
                        } else {
                          timeAgo = '${diff.inDays}d ago';
                        }
                      }
                      return _buildQuestionItem(
                        question: (q['text'] ?? '').toString(),
                        timeAgo: timeAgo,
                        likes: '${q['likesCount'] ?? 0} likes',
                      );
                    }).toList(),

                    if (_topQuestions.isEmpty) ...[
                      _buildQuestionItem(
                        question: "No questions yet. Be the first to ask!",
                        timeAgo: "",
                        likes: "",
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Upcoming Events Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Upcoming Events',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Events list
                    if (_events.isNotEmpty) ...[
                      ..._events.map((event) => _buildEventItem(event)).toList(),
                    ] else ...[
                      // No upcoming events message
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_busy,
                              size: 48,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No upcoming events',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Check back later for new events',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 100), // Space for bottom navigation
                  ],
                ),
              ),

              // Past Tab
              SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 24),

                    // Past Events Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Past Events',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Past Events list
                    if (_pastEvents.isNotEmpty) ...[
                      ..._pastEvents.map((event) => _buildPastEventItem(event)).toList(),
                    ] else ...[
                      // No past events message
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.history,
                              size: 48,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No past events',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No previous events found',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 100), // Space for bottom navigation
                  ],
                ),
              ),
            ],
          ),
        ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavigationBar(
              currentIndex: _bottomIndex,
              onTap: (index) async {
                setState(() => _bottomIndex = index);
                if (index == 0) {
                  await _handleLiveTap();
                } else if (index == 1) {
                  if (!mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CommunityChatRoom(
                        artistId: widget.artistId,
                      ),
                    ),
                  );
                } else if (index == 2) {
                  if (!mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CollectiblesPage(
                        artistId: widget.artistId,
                        showBottomNav: false,
                      ),
                    ),
                  );
                }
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
            )
          : null,
    );
  }

  Widget _buildCountdownItem(String value, String unit) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        Text(
          unit,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionItem({
    required String question,
    required String timeAgo,
    required String likes,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Profile picture placeholder
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          // Question content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  timeAgo,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // Likes count
          Text(
            likes,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventItem(Map<String, dynamic> event) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          // Event image placeholder
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 16),
          // Event details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${event['daysLater'] ?? 12} days later',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event['title']?.toString() ?? 'Artist Name',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event['description']?.toString() ?? 'Live Show',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // Action buttons
          Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Join',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _openAskQuestionDialog,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.pink,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text(
                      'Q/A',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPastEventItem(Map<String, dynamic> event) {
    final eventDate = _parseEventDate(event);
    String timeAgo = '';
    if (eventDate != null) {
      final diff = DateTime.now().difference(eventDate);
      if (diff.inDays > 0) {
        timeAgo = '${diff.inDays} days ago';
      } else if (diff.inHours > 0) {
        timeAgo = '${diff.inHours} hours ago';
      } else {
        timeAgo = '${diff.inMinutes} minutes ago';
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          // Event image placeholder
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 16),
          // Event details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  timeAgo.isNotEmpty ? timeAgo : 'Past event',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event['title']?.toString() ?? 'Artist Name',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event['description']?.toString() ?? 'Live Show',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // Past event indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Past',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}