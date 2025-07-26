import 'package:flutter/material.dart';
import 'upcoming_tab.dart';
import 'collectibles_page.dart';
import 'community_chatroom.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class AskMeAnythingScreen extends StatefulWidget {
  final String artistId;
  const AskMeAnythingScreen({Key? key, required this.artistId})
      : super(key: key);

  @override
  State<AskMeAnythingScreen> createState() => _AskMeAnythingScreenState();
}

class _AskMeAnythingScreenState extends State<AskMeAnythingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> tabs = ['Upcoming', 'Past'];
  final CosmosRestService _cosmosService = CosmosRestService();
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _upcomingEvents = [];
  List<Map<String, dynamic>> _pastEvents = [];
  final _refreshKey = GlobalKey<RefreshIndicatorState>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: tabs.length, vsync: this);
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Fetch all events for the artist
      final allEvents = await _cosmosService.find('events', {
        'artistId': widget.artistId,
      });
      
      // Filter and sort events based on time
      final now = DateTime.now().toUtc().toIso8601String();
      
      // Filter for upcoming events (endTime > now) and sort by startTime
      final upcomingResults = allEvents
          .where((event) {
            final endTime = event['endTime'] as String?;
            return endTime != null && endTime.compareTo(now) > 0;
          })
          .toList()
        ..sort((a, b) => (a['startTime'] as String?)?.compareTo(b['startTime'] as String? ?? '') ?? 0);
      
      // Filter for past events (endTime <= now) and sort by endTime in descending order
      final pastResults = allEvents
          .where((event) {
            final endTime = event['endTime'] as String?;
            return endTime != null && endTime.compareTo(now) <= 0;
          })
          .toList()
        ..sort((a, b) => (b['endTime'] as String?)?.compareTo(a['endTime'] as String? ?? '') ?? 0);

      if (mounted) {
        setState(() {
          _upcomingEvents = List<Map<String, dynamic>>.from(upcomingResults);
          _pastEvents = List<Map<String, dynamic>>.from(pastResults);
          _isLoading = false;
        });
      }
    } catch (e) {
      print('[AskMeAnything] Error loading events: $e');
      if (mounted) {
        setState(() {
          _error = 'Failed to load events. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      child: const Icon(Icons.chevron_left,
                          size: 28, color: Colors.black),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Ask me Anything',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.black),
                      textAlign: TextAlign.left,
                    ),
                  ),
                ],
              ),
            ),
            // Tab Bar
            Container(
              height: 44,
              child: TabBar(
                controller: _tabController,
                indicatorColor: Colors.blue,
                indicatorWeight: 2,
                labelColor: Colors.black,
                unselectedLabelColor: Colors.black54,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.normal, fontSize: 15),
                tabs: tabs.map((tab) => Tab(text: tab)).toList(),
                isScrollable: false,
              ),
            ),
            // Main Content
            Expanded(
              child: RefreshIndicator(
                key: _refreshKey,
                onRefresh: _loadEvents,
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_error!,
                                    style: const TextStyle(color: Colors.red)),
                                TextButton(
                                  onPressed: _loadEvents,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              // Upcoming Tab
                              _UpcomingTab(
                                events: _upcomingEvents,
                                onRefresh: _loadEvents,
                                artistId: widget.artistId,
                              ),
                              // Past Tab
                              _PastTab(
                                events: _pastEvents,
                                onRefresh: _loadEvents,
                                artistId: widget.artistId,
                              ),
                            ],
                          ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar:
          _BottomNavBar(selectedIndex: 1, artistId: widget.artistId),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final String artistId;
  const _BottomNavBar({required this.selectedIndex, required this.artistId});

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
          _NavBarItem(
            icon: Icons.add,
            label: 'Live',
            selected: selectedIndex == 0,
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                    builder: (context) =>
                        AskMeAnythingScreen(artistId: artistId)),
              );
            },
          ),
          _NavBarItem(
            icon: Icons.chat_bubble_outline,
            label: 'Chatroom',
            selected: selectedIndex == 1,
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                    builder: (context) =>
                        CommunityChatRoom(artistId: artistId)),
              );
            },
          ),
          _NavBarItem(
            icon: Icons.card_giftcard,
            label: 'Collectibles',
            selected: selectedIndex == 2,
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                    builder: (context) => CollectiblesPage(artistId: artistId)),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const _NavBarItem(
      {required this.icon,
      required this.label,
      this.selected = false,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: selected
            ? BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(8),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28, color: Colors.black),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.black)),
          ],
        ),
      ),
    );
  }
}

// Upcoming Tab UI
class _UpcomingTab extends StatelessWidget {
  final List<Map<String, dynamic>> events;
  final VoidCallback onRefresh;
  final String artistId;

  const _UpcomingTab({
    Key? key,
    required this.events,
    required this.onRefresh,
    required this.artistId,
  }) : super(key: key);
  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const Center(
        child: Text('No upcoming events scheduled'),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: events.map((event) {
          final startTime = DateTime.parse(event['startTime'] ?? DateTime.now().toIso8601String());
          final now = DateTime.now();
          final difference = startTime.difference(now);
          final daysLeft = difference.inDays;
          
          return _ArtistCard(
            daysLabel: daysLeft > 0 ? '$daysLeft days left' : 'Starting soon',
            artistName: event['artistName'] ?? 'Artist',
            eventName: event['title'] ?? 'Live Event',
            buttonText: 'Join',
            buttonColor: Colors.black,
            eventId: event['id'] ?? '',
            onPressed: () {
              // Handle join event
            },
            showQA: true,
          );
        }).toList(),
      ),
    );
  }
}

class _PastTab extends StatelessWidget {
  final List<Map<String, dynamic>> events;
  final VoidCallback onRefresh;
  final String artistId;

  const _PastTab({
    Key? key,
    required this.events,
    required this.onRefresh,
    required this.artistId,
  }) : super(key: key);
  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const Center(
        child: Text('No past events available'),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: events.map((event) {
          final endTime = DateTime.parse(event['endTime'] ?? DateTime.now().toIso8601String());
          final now = DateTime.now();
          final difference = now.difference(endTime);
          final daysAgo = difference.inDays;
          
          return _ArtistCard(
            daysLabel: daysAgo > 0 ? '$daysAgo days ago' : 'Recently',
            artistName: event['artistName'] ?? 'Artist',
            eventName: event['title'] ?? 'Past Event',
            buttonText: 'View',
            buttonColor: Colors.grey[700]!,
            eventId: event['id'] ?? '',
            onPressed: () {
              // Handle view past event
            },
            showQA: false,
          );
        }).toList(),
      ),
    );
  }
}

class _ArtistCard extends StatelessWidget {
  final String daysLabel;
  final String artistName;
  final String eventName;
  final String buttonText;
  final Color buttonColor;
  final VoidCallback? onPressed;
  final String eventId;
  final bool showQA;
  const _ArtistCard({
    required this.daysLabel,
    required this.artistName,
    required this.eventName,
    required this.buttonText,
    required this.buttonColor,
    required this.eventId,
    this.onPressed,
    this.showQA = false,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(daysLabel,
                        style: const TextStyle(
                            color: Colors.black54, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(artistName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 4),
                    Text(eventName,
                        style: const TextStyle(
                            color: Colors.black54, fontSize: 15)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 0, vertical: 0),
                            alignment: Alignment.centerLeft,
                            child: ElevatedButton(
                              onPressed: onPressed,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: buttonColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 32, vertical: 8),
                                elevation: 0,
                              ),
                              child: Text(buttonText,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (showQA)
                          GestureDetector(
                            onTap: () =>
                                showAddQuestionDialog(context, eventId),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF00B8),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Text('Q/A',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showQA) QuestionsSection(eventId: eventId),
        ],
      ),
    );
  }
}

void showAddQuestionDialog(BuildContext context, String eventId) {
  final TextEditingController controller = TextEditingController();
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Ask a Question'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Type your question...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null && controller.text.trim().isNotEmpty) {
                final cosmos = CosmosRestService();
                await cosmos.queryCosmos(
                  url: '/questions',
                  method: 'POST',
                  body: {
                    'eventId': eventId,
                    'question': controller.text.trim(),
                    'userId': user.uid,
                    'timestamp': DateTime.now().toIso8601String(),
                  },
                );
              }
              Navigator.pop(context);
            },
            child: const Text('Submit'),
          ),
        ],
      );
    },
  );
}

class QuestionsSection extends StatelessWidget {
  final String eventId;
  const QuestionsSection({required this.eventId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchQuestions(eventId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final questions = snapshot.data!;
        if (questions.isEmpty) return const SizedBox();
        questions.sort((a, b) {
          final aLikes = (a['likes'] as Map<String, dynamic>?)?.length ?? 0;
          final bLikes = (b['likes'] as Map<String, dynamic>?)?.length ?? 0;
          return bLikes.compareTo(aLikes);
        });
        final topQuestion = questions.first;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Top Question',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                TextButton(
                  onPressed: () => showAllQuestionsDialog(context, eventId),
                  child: const Text('See all'),
                ),
              ],
            ),
            QuestionTile(
              question: topQuestion,
              eventId: eventId,
              showLike: true,
            ),
          ],
        );
      },
    );
  }
}

Future<List<Map<String, dynamic>>> _fetchQuestions(String eventId) async {
  final cosmos = CosmosRestService();
  final questions = await cosmos.queryCosmos(
    url: '/questions?eventId=${eventId}',
    method: 'GET',
  );
  return List<Map<String, dynamic>>.from(questions);
}

void showAllQuestionsDialog(BuildContext context, String eventId) {
  print('Opening See all for eventId: ' + eventId);
  showDialog(
    context: context,
    builder: (context) {
      return Dialog(
        child: Container(
          width: double.maxFinite,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('All Questions',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchQuestions(eventId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final questions = snapshot.data!;
                    if (questions.isEmpty)
                      return const Text('No questions yet.');
                    questions.sort((a, b) {
                      final aLikes =
                          (a['likes'] as Map<String, dynamic>?)?.length ?? 0;
                      final bLikes =
                          (b['likes'] as Map<String, dynamic>?)?.length ?? 0;
                      return bLikes.compareTo(aLikes);
                    });
                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: questions.length,
                      itemBuilder: (context, index) {
                        return QuestionTile(
                          question: questions[index],
                          eventId: eventId,
                          showLike: true,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class QuestionTile extends StatelessWidget {
  final Map<String, dynamic> question;
  final String eventId;
  final bool showLike;
  const QuestionTile(
      {required this.question, required this.eventId, this.showLike = false});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final likes = Map<String, dynamic>.from(question['likes'] ?? {});
    final hasLiked = user != null && likes.containsKey(user.uid);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(radius: 18, backgroundColor: Colors.grey),
      title: Text(question['text'] ?? '',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      subtitle: Text(
          '${question['userName'] ?? ''} • ${formatTime(question['timestamp'])}'),
      trailing: showLike
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: user == null
                      ? null
                      : () async {
                          final cosmos = CosmosRestService();
                          final ref = await cosmos.queryCosmos(
                            url: '/questions/${question['_id']}',
                            method: 'GET',
                          );
                          if (ref == null) return;
                          if (hasLiked) {
                            likes.remove(user.uid);
                          } else {
                            likes[user.uid] = true;
                          }
                          await cosmos.queryCosmos(
                            url: '/questions/${question['_id']}',
                            method: 'PUT',
                            body: {'likes': likes},
                          );
                        },
                  child: Icon(Icons.thumb_up,
                      color: hasLiked ? Colors.blue : Colors.grey, size: 20),
                ),
                const SizedBox(width: 4),
                Text('${likes.length}', style: const TextStyle(fontSize: 14)),
              ],
            )
          : null,
    );
  }
}

String formatTime(dynamic ts) {
  if (ts == null) return '';
  DateTime dt;
  if (ts is DateTime) {
    dt = ts;
  } else if (ts is String) {
    dt = DateTime.tryParse(ts) ?? DateTime.now();
  } else {
    return '';
  }
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${dt.month}/${dt.day}/${dt.year}';
}
