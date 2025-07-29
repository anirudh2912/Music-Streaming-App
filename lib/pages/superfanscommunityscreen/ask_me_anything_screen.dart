import 'package:flutter/material.dart';
import 'upcoming_tab.dart';
import 'collectibles_page.dart';
import 'community_chatroom.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class AskMeAnythingScreen extends StatefulWidget {
  final String artistId;
  final bool showBottomNav;
  
  const AskMeAnythingScreen({
    Key? key,
    required this.artistId,
    this.showBottomNav = true,
  }) : super(key: key);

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
      // Get all events and filter by artistId
      final allEvents = await _cosmosService.find('events');
      
      // Filter events for this specific artist
      final artistEvents = allEvents.where((event) {
        return event['artistId'] == widget.artistId;
      }).toList();
      
      print('[AskMeAnything] Found ${artistEvents.length} events for artist ${widget.artistId}');
      
      // Get current time for comparison
      final now = DateTime.now();
      
      // Process events and handle date parsing
      final processedEvents = artistEvents.map((event) {
        final eventData = Map<String, dynamic>.from(event);
        
        // Parse start time
        if (eventData['startTime'] is String) {
          try {
            eventData['startTimeParsed'] = DateTime.parse(eventData['startTime']);
          } catch (e) {
            print('[AskMeAnything] Error parsing startTime: $e');
            eventData['startTimeParsed'] = now;
          }
        }
        
        // Parse end time
        if (eventData['endTime'] is String) {
          try {
            eventData['endTimeParsed'] = DateTime.parse(eventData['endTime']);
          } catch (e) {
            print('[AskMeAnything] Error parsing endTime: $e');
            eventData['endTimeParsed'] = now;
          }
        }
        
        return eventData;
      }).toList();
      
      // Separate upcoming and past events
      final upcoming = processedEvents.where((event) {
        final endTime = event['endTimeParsed'] as DateTime?;
        return endTime != null && endTime.isAfter(now);
      }).toList();
      
      final past = processedEvents.where((event) {
        final endTime = event['endTimeParsed'] as DateTime?;
        return endTime != null && (endTime.isBefore(now) || endTime.isAtSameMomentAs(now));
      }).toList();
      
      // Sort upcoming by start time (ascending)
      upcoming.sort((a, b) {
        final aStart = a['startTimeParsed'] as DateTime?;
        final bStart = b['startTimeParsed'] as DateTime?;
        if (aStart == null || bStart == null) return 0;
        return aStart.compareTo(bStart);
      });
      
      // Sort past by end time (descending - most recent first)
      past.sort((a, b) {
        final aEnd = a['endTimeParsed'] as DateTime?;
        final bEnd = b['endTimeParsed'] as DateTime?;
        if (aEnd == null || bEnd == null) return 0;
        return bEnd.compareTo(aEnd);
      });

      if (mounted) {
        setState(() {
          _upcomingEvents = upcoming;
          _pastEvents = past;
          _isLoading = false;
        });
        
        print('[AskMeAnything] Upcoming: ${_upcomingEvents.length}, Past: ${_pastEvents.length}');
      }
    } catch (e) {
      print('[AskMeAnything] Error loading events: $e');
      if (mounted) {
        setState(() {
          _error = 'Failed to load events. Please try again.';
          _isLoading = false;
          _upcomingEvents = [];
          _pastEvents = [];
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
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        size: 24,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Ask me Anything',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _loadEvents,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            
            // Tab Bar
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                indicatorColor: Colors.blue,
                indicatorWeight: 3,
                labelColor: Colors.blue,
                unselectedLabelColor: Colors.grey[600],
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.normal,
                  fontSize: 16,
                ),
                tabs: tabs.map((tab) => Tab(text: tab)).toList(),
              ),
            ),
            
            // Main Content
            Expanded(
              child: RefreshIndicator(
                key: _refreshKey,
                onRefresh: _loadEvents,
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                        ),
                      )
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 64,
                                  color: Colors.red[300],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 16,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _loadEvents,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                  ),
                                  child: const Text(
                                    'Retry',
                                    style: TextStyle(color: Colors.white),
                                  ),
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
      bottomNavigationBar: widget.showBottomNav
          ? _BottomNavBar(selectedIndex: 0, artistId: widget.artistId)
          : null,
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavBarItem(
            icon: Icons.live_tv,
            label: 'Live',
            selected: selectedIndex == 0,
            onTap: () {
              // Already on this screen
            },
          ),
          _NavBarItem(
            icon: Icons.chat_bubble_outline,
            label: 'Chatroom',
            selected: selectedIndex == 1,
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => CommunityChatRoom(artistId: artistId),
                ),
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
                  builder: (context) => CollectiblesPage(artistId: artistId),
                ),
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
  
  const _NavBarItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: selected
            ? BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: selected ? Colors.blue : Colors.grey[600],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: selected ? Colors.blue : Colors.grey[600],
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No upcoming events scheduled',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        final startTime = event['startTimeParsed'] as DateTime?;
        final now = DateTime.now();
        
        String daysLabel = 'Starting soon';
        if (startTime != null) {
          final difference = startTime.difference(now);
          final daysLeft = difference.inDays;
          final hoursLeft = difference.inHours;
          
          if (daysLeft > 0) {
            daysLabel = '$daysLeft day${daysLeft == 1 ? '' : 's'} left';
          } else if (hoursLeft > 0) {
            daysLabel = '$hoursLeft hour${hoursLeft == 1 ? '' : 's'} left';
          } else {
            daysLabel = 'Starting soon';
          }
        }
        
        return _ArtistCard(
          daysLabel: daysLabel,
          artistName: event['artistName'] ?? 'Artist',
          eventName: event['title'] ?? 'Live Event',
          buttonText: 'Join',
          buttonColor: Colors.green,
          eventId: event['id'] ?? '',
          event: event,
          onPressed: () {
            // Handle join event
            print('Joining event: ${event['id']}');
          },
          showQA: true,
        );
      },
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No past events available',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        final endTime = event['endTimeParsed'] as DateTime?;
        final now = DateTime.now();
        
        String daysLabel = 'Recently';
        if (endTime != null) {
          final difference = now.difference(endTime);
          final daysAgo = difference.inDays;
          final hoursAgo = difference.inHours;
          
          if (daysAgo > 0) {
            daysLabel = '$daysAgo day${daysAgo == 1 ? '' : 's'} ago';
          } else if (hoursAgo > 0) {
            daysLabel = '$hoursAgo hour${hoursAgo == 1 ? '' : 's'} ago';
          } else {
            daysLabel = 'Recently';
          }
        }
        
        return _ArtistCard(
          daysLabel: daysLabel,
          artistName: event['artistName'] ?? 'Artist',
          eventName: event['title'] ?? 'Past Event',
          buttonText: 'View',
          buttonColor: Colors.grey[700]!,
          eventId: event['id'] ?? '',
          event: event,
          onPressed: () {
            // Handle view past event
            print('Viewing past event: ${event['id']}');
          },
          showQA: false,
        );
      },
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
  final Map<String, dynamic> event;
  final bool showQA;
  
  const _ArtistCard({
    required this.daysLabel,
    required this.artistName,
    required this.eventName,
    required this.buttonText,
    required this.buttonColor,
    required this.eventId,
    required this.event,
    this.onPressed,
    this.showQA = false,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Event image placeholder
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: event['imageUrl'] != null && event['imageUrl'].toString().isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            event['imageUrl'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(Icons.event, size: 40);
                            },
                          ),
                        )
                      : const Icon(Icons.event, size: 40),
                ),
                
                const SizedBox(width: 16),
                
                // Event details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        daysLabel,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        artistName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        eventName,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 15,
                        ),
                      ),
                      
                      const SizedBox(height: 12),
                      
                      // Action buttons
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: onPressed,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: buttonColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 8,
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              buttonText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          
                          if (showQA) ...[
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: () => showAddQuestionDialog(context, eventId),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFF00B8),
                                  shape: BoxShape.circle,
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
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            // Questions section
            if (showQA) QuestionsSection(eventId: eventId),
          ],
        ),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Ask a Question',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Type your question...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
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
                try {
                  final cosmos = CosmosRestService();
                  
                  // Get current user name
                  String userName = 'Anonymous';
                  try {
                    final userDoc = await cosmos.findOne('users', user.uid);
                    if (userDoc != null && userDoc['name'] != null) {
                      userName = userDoc['name'];
                    } else if (user.displayName != null) {
                      userName = user.displayName!;
                    }
                  } catch (e) {
                    print('[Questions] Error getting user name: $e');
                  }
                  
                  // Create question document
                  final questionId = '${user.uid}_${DateTime.now().millisecondsSinceEpoch}';
                  final questionData = {
                    'id': questionId,
                    'eventId': eventId,
                    'text': controller.text.trim(),
                    'userId': user.uid,
                    'userName': userName,
                    'timestamp': DateTime.now().toIso8601String(),
                    'likes': <String, dynamic>{},
                    'createdAt': DateTime.now().toIso8601String(),
                  };
                  
                  await cosmos.insertOne('questions', questionData);
                  
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Question submitted successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  print('[Questions] Error submitting question: $e');
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error submitting question: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              } else {
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
            ),
            child: const Text(
              'Submit',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      );
    },
  );
}

class QuestionsSection extends StatefulWidget {
  final String eventId;
  
  const QuestionsSection({required this.eventId});

  @override
  State<QuestionsSection> createState() => _QuestionsSectionState();
}

class _QuestionsSectionState extends State<QuestionsSection> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchQuestions(widget.eventId),
      builder: (context, snapshot) {
        // FIXED: Changed from ConnectionState.loading to ConnectionState.waiting
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox();
        }
        
        final questions = snapshot.data!;
        
        // Sort by likes count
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
                const Text(
                  'Top Question',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                TextButton(
                  onPressed: () => showAllQuestionsDialog(context, widget.eventId),
                  child: const Text('See all'),
                ),
              ],
            ),
            QuestionTile(
              question: topQuestion,
              eventId: widget.eventId,
              showLike: true,
              onUpdate: () {
                setState(() {}); // Refresh when likes are updated
              },
            ),
          ],
        );
      },
    );
  }
}

Future<List<Map<String, dynamic>>> _fetchQuestions(String eventId) async {
  try {
    final cosmos = CosmosRestService();
    
    // Get all questions and filter by eventId
    final allQuestions = await cosmos.find('questions');
    
    final filteredQuestions = allQuestions.where((question) {
      return question['eventId'] == eventId;
    }).toList();
    
    print('[Questions] Found ${filteredQuestions.length} questions for event $eventId');
    
    return filteredQuestions;
  } catch (e) {
    print('[Questions] Error fetching questions: $e');
    return [];
  }
}

void showAllQuestionsDialog(BuildContext context, String eventId) {
  showDialog(
    context: context,
    builder: (context) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          width: double.maxFinite,
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'All Questions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchQuestions(eventId),
                  builder: (context, snapshot) {
                    // FIXED: Changed from ConnectionState.loading to ConnectionState.waiting
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text('No questions yet.'),
                      );
                    }
                    
                    final questions = snapshot.data!;
                    
                    // Sort by likes count
                    questions.sort((a, b) {
                      final aLikes = (a['likes'] as Map<String, dynamic>?)?.length ?? 0;
                      final bLikes = (b['likes'] as Map<String, dynamic>?)?.length ?? 0;
                      return bLikes.compareTo(aLikes);
                    });
                    
                    return ListView.builder(
                      itemCount: questions.length,
                      itemBuilder: (context, index) {
                        return QuestionTile(
                          question: questions[index],
                          eventId: eventId,
                          showLike: true,
                          onUpdate: () {
                            // Refresh dialog when likes are updated
                            (context as Element).markNeedsBuild();
                          },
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

class QuestionTile extends StatefulWidget {
  final Map<String, dynamic> question;
  final String eventId;
  final bool showLike;
  final VoidCallback? onUpdate;
  
  const QuestionTile({
    required this.question,
    required this.eventId,
    this.showLike = false,
    this.onUpdate,
  });

  @override
  State<QuestionTile> createState() => _QuestionTileState();
}

class _QuestionTileState extends State<QuestionTile> {
  bool _isUpdating = false;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final likes = Map<String, dynamic>.from(widget.question['likes'] ?? {});
    final hasLiked = user != null && likes.containsKey(user.uid);
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.blue[300],
            child: Text(
              (widget.question['userName'] ?? 'U')[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.question['text'] ?? '',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.question['userName'] ?? 'Unknown'} • ${formatTime(widget.question['timestamp'])}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          if (widget.showLike)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: _isUpdating || user == null ? null : _toggleLike,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Icon(
                          hasLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                          color: hasLiked ? Colors.blue : Colors.grey[600],
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${likes.length}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _toggleLike() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      final cosmos = CosmosRestService();
      final questionId = widget.question['id'];
      
      // Get current question document
      final currentQuestion = await cosmos.findOne('questions', questionId);
      if (currentQuestion == null) {
        print('[Questions] Question not found: $questionId');
        return;
      }

      // Update likes
      final currentLikes = Map<String, dynamic>.from(currentQuestion['likes'] ?? {});
      
      if (currentLikes.containsKey(user.uid)) {
        currentLikes.remove(user.uid);
      } else {
        currentLikes[user.uid] = true;
      }

      // Update the question document
      await cosmos.updateOne('questions', questionId, {
        'likes': currentLikes,
        'lastUpdated': DateTime.now().toIso8601String(),
      });

      // Update local state
      widget.question['likes'] = currentLikes;
      
      // Notify parent to refresh
      widget.onUpdate?.call();
      
    } catch (e) {
      print('[Questions] Error toggling like: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating like: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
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
  if (diff.inDays == 1) return 'yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  
  return '${dt.month}/${dt.day}/${dt.year}';
}
