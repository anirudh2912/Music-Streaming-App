import 'package:flutter/material.dart';
import 'waiting_screen.dart';
import 'ask_me_anything_screen.dart' show showAddQuestionDialog;
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UpcomingTab extends StatelessWidget {
  const UpcomingTab({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchUpcomingLives(),
      builder: (context, snapshot) {
        String? liveId;
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          liveId = snapshot.data!.first['id']?.toString();
        }
        
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Live Card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('400 live',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: const [
                        _TimeColumn(label: 'hour', value: '23'),
                        _TimeColumn(label: 'min', value: '45'),
                        _TimeColumn(label: 'sec', value: '30'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              
              // Artist Info
              const Text('35 min ago',
                  style: TextStyle(color: Colors.black54, fontSize: 13)),
              const SizedBox(height: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Artist Name',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (liveId != null) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => WaitingScreen(liveId: liveId!),
                                ),
                              );
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => Scaffold(
                                    appBar: AppBar(title: const Text('Live')),
                                    body: const Center(
                                        child: Text('No lives yet',
                                            style: TextStyle(fontSize: 22))),
                                  ),
                                ),
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: Color(0xFFFF00B8),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            alignment: Alignment.center,
                            child: const Text('Live',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () {
                          if (liveId != null) {
                            showAddArtistCardQuestionDialog(context, liveId!);
                          }
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF00B8),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Text('Q/A',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              
              // Top Question (Upcoming Live Q/A)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Upcoming Live Q/A',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  GestureDetector(
                    onTap: () {
                      if (liveId != null) {
                        showAllArtistCardQuestionsDialog(context, liveId!);
                      }
                    },
                    child: const Text('See all',
                        style: TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _fetchQuestionsForLive(liveId ?? 'default'),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());
                  final questions = snapshot.data!;
                  if (questions.isEmpty) return const Text('No questions yet.');
                  
                  // Sort by likes
                  questions.sort((a, b) {
                    final aLikes = (a['likes'] as Map<String, dynamic>?)?.length ?? 0;
                    final bLikes = (b['likes'] as Map<String, dynamic>?)?.length ?? 0;
                    return bLikes.compareTo(aLikes);
                  });
                  
                  // Only show top 2
                  final topQuestions = questions.take(2).toList();
                  return Column(
                    children: topQuestions
                        .map((q) => UpcomingQuestionTile(question: q))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 18),
              
              // Show Cards (dynamic from CosmosDB)
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _fetchUpcomingLives(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());
                  final lives = snapshot.data!;
                  if (lives.isEmpty) return const Text('No scheduled lives.');
                  return Column(
                    children: lives
                        .map((live) => ScheduledLiveCard(live: live))
                        .toList(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Helper method to fetch upcoming lives
  Future<List<Map<String, dynamic>>> _fetchUpcomingLives() async {
    try {
      print('[UPCOMING][DEBUG] Fetching upcoming lives');
      
      final cosmos = CosmosRestService();
      final allLives = await cosmos.find('live_rooms');
      
      final now = DateTime.now().subtract(Duration(minutes: 1));
      
      // Filter and sort upcoming lives
      final upcomingLives = allLives.where((live) {
        final isLive = live['isLive'] == true;
        final scheduledForString = live['scheduledFor']?.toString();
        
        if (scheduledForString == null) return false;
        
        try {
          final scheduledFor = DateTime.parse(scheduledForString);
          return !isLive && scheduledFor.isAfter(now);
        } catch (e) {
          return false;
        }
      }).toList();
      
      // Sort by scheduled time
      upcomingLives.sort((a, b) {
        final aTime = DateTime.parse(a['scheduledFor']);
        final bTime = DateTime.parse(b['scheduledFor']);
        return aTime.compareTo(bTime);
      });
      
      print('[UPCOMING][DEBUG] Found ${upcomingLives.length} upcoming lives');
      return upcomingLives;
    } catch (e) {
      print('[UPCOMING][ERROR] Error fetching upcoming lives: $e');
      return [];
    }
  }

  // Helper method to fetch questions for a live
  Future<List<Map<String, dynamic>>> _fetchQuestionsForLive(String liveId) async {
    try {
      print('[UPCOMING][DEBUG] Fetching questions for live: $liveId');
      
      final cosmos = CosmosRestService();
      final allQuestions = await cosmos.find('upcoming_live_qa_questions');
      
      // Filter questions by liveId
      final liveQuestions = allQuestions.where((q) => q['liveId'] == liveId).toList();
      
      // Sort by timestamp
      liveQuestions.sort((a, b) {
        final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime(1970);
        return aTime.compareTo(bTime);
      });
      
      print('[UPCOMING][DEBUG] Found ${liveQuestions.length} questions for live $liveId');
      return liveQuestions;
    } catch (e) {
      print('[UPCOMING][ERROR] Error fetching questions: $e');
      return [];
    }
  }
}

class _TimeColumn extends StatelessWidget {
  final String label;
  final String value;
  const _TimeColumn({required this.label, required this.value});
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 54,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 44, height: 1.1)),
          ),
        ),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(color: Colors.black54, fontSize: 16)),
      ],
    );
  }
}

class ScheduledLiveCard extends StatelessWidget {
  final Map<String, dynamic> live;
  const ScheduledLiveCard({required this.live});

  @override
  Widget build(BuildContext context) {
    final scheduledForString = live['scheduledFor']?.toString();
    if (scheduledForString == null) {
      return SizedBox.shrink();
    }
    
    final scheduledFor = DateTime.parse(scheduledForString);
    final now = DateTime.now();
    final diff = scheduledFor.difference(now);
    
    String timeLabel;
    if (diff.inDays > 0) {
      timeLabel = "${diff.inDays} days later";
    } else if (diff.inHours > 0) {
      timeLabel = "${diff.inHours} hours later";
    } else if (diff.inMinutes > 0) {
      timeLabel = "${diff.inMinutes} min later";
    } else {
      timeLabel = "Starting soon";
    }
    
    final artistName = live['hostName'] ?? 'Artist';
    final eventTitle = live['title'] ?? 'Live Show';
    final liveId = live['id']?.toString() ?? live['_id']?.toString() ?? '';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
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
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(timeLabel,
                    style: const TextStyle(color: Colors.black54, fontSize: 15)),
                const SizedBox(height: 4),
                Text(artistName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 4),
                Text(eventTitle,
                    style: const TextStyle(color: Colors.black54, fontSize: 15)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => WaitingScreen(liveId: liveId),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[700],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 28, vertical: 8),
                          elevation: 0,
                        ),
                        child: const Text('Join',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              showAllArtistCardQuestionsDialog(context, liveId),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('See all',
                                style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: () =>
                              showAddArtistCardQuestionDialog(context, liveId),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void showAddArtistCardQuestionDialog(BuildContext context, String liveId) {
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
                await _addQuestion(liveId, controller.text.trim(), user);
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

Future<void> _addQuestion(String liveId, String questionText, User user) async {
  try {
    print('[QUESTION][DEBUG] Adding question for live: $liveId');
    
    final cosmos = CosmosRestService();
    
    // Check if question already exists
    final existingQuestions = await cosmos.find('upcoming_live_qa_questions');
    final duplicateQuestion = existingQuestions.any((q) =>
        q['text']?.toString().trim().toLowerCase() == questionText.toLowerCase() &&
        q['liveId'] == liveId);
    
    if (duplicateQuestion) {
      print('[QUESTION][DEBUG] Question already exists, skipping');
      return;
    }
    
    final questionId = '${user.uid}_${liveId}_${DateTime.now().millisecondsSinceEpoch}';
    
    final newQuestion = {
      'id': questionId,
      'text': questionText,
      'userId': user.uid,
      'userName': user.displayName ?? 'User',
      'timestamp': DateTime.now().toIso8601String(),
      'likes': <String, dynamic>{},
      'liveId': liveId,
    };
    
    // Add partition key header
    final headers = <String, String>{
      'x-ms-documentdb-partitionkey': '["$questionId"]'
    };
    
    await cosmos.insertOne('upcoming_live_qa_questions', newQuestion, extraHeaders: headers);
    
    print('[QUESTION][DEBUG] ✅ Question added successfully');
  } catch (e) {
    print('[QUESTION][ERROR] Error adding question: $e');
  }
}

void showAllArtistCardQuestionsDialog(BuildContext context, String liveId) {
  showDialog(
    context: context,
    builder: (context) {
      return Dialog(
        child: Container(
          width: double.maxFinite,
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('All Questions',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 12),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchAndSortQuestions(liveId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final questions = snapshot.data!;
                    if (questions.isEmpty)
                      return const Text('No questions yet.');
                    
                    return ListView.builder(
                      itemCount: questions.length,
                      itemBuilder: (context, index) {
                        final question = questions[index];
                        return QuestionListTile(question: question, liveId: liveId);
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

Future<List<Map<String, dynamic>>> _fetchAndSortQuestions(String liveId) async {
  try {
    final cosmos = CosmosRestService();
    final allQuestions = await cosmos.find('upcoming_live_qa_questions');
    
    // Filter by liveId
    final liveQuestions = allQuestions.where((q) => q['liveId'] == liveId).toList();
    
    // Sort by likes (most liked first)
    liveQuestions.sort((a, b) {
      final aLikes = (a['likes'] as Map<String, dynamic>?)?.length ?? 0;
      final bLikes = (b['likes'] as Map<String, dynamic>?)?.length ?? 0;
      return bLikes.compareTo(aLikes);
    });
    
    return liveQuestions;
  } catch (e) {
    print('[QUESTIONS][ERROR] Error fetching questions: $e');
    return [];
  }
}

class QuestionListTile extends StatefulWidget {
  final Map<String, dynamic> question;
  final String liveId;
  
  const QuestionListTile({required this.question, required this.liveId});
  
  @override
  _QuestionListTileState createState() => _QuestionListTileState();
}

class _QuestionListTileState extends State<QuestionListTile> {
  late Map<String, dynamic> _likes;
  bool _isUpdating = false;
  
  @override
  void initState() {
    super.initState();
    _likes = Map<String, dynamic>.from(widget.question['likes'] ?? {});
  }
  
  Future<void> _toggleLike() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _isUpdating) return;
    
    setState(() {
      _isUpdating = true;
    });
    
    try {
      final questionId = widget.question['id'];
      
      // Toggle like locally first for immediate UI feedback
      setState(() {
        if (_likes.containsKey(user.uid)) {
          _likes.remove(user.uid);
        } else {
          _likes[user.uid] = true;
        }
      });
      
      // Update in database
      final cosmos = CosmosRestService();
      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["$questionId"]'
      };
      
      await cosmos.updateOne('upcoming_live_qa_questions', questionId, {
        'likes': _likes,
      }, extraHeaders: headers);
      
      print('[LIKE][DEBUG] ✅ Like toggled successfully');
    } catch (e) {
      print('[LIKE][ERROR] Error toggling like: $e');
      
      // Revert the local change if database update failed
      setState(() {
        if (_likes.containsKey(user.uid)) {
          _likes.remove(user.uid);
        } else {
          _likes[user.uid] = true;
        }
      });
    } finally {
      setState(() {
        _isUpdating = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final hasLiked = user != null && _likes.containsKey(user.uid);
    
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(radius: 18, backgroundColor: Colors.grey),
      title: Text(widget.question['text'] ?? '',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      subtitle: Text(
          '${widget.question['userName'] ?? ''} • ${formatTime(widget.question['timestamp'])}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _isUpdating ? null : _toggleLike,
            child: Icon(
              Icons.favorite,
              color: hasLiked ? Colors.pink : Colors.grey,
              size: 20,
            ),
          ),
          const SizedBox(width: 4),
          Text('${_likes.length}', style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

class UpcomingQuestionTile extends StatefulWidget {
  final Map<String, dynamic> question;
  
  const UpcomingQuestionTile({required this.question});
  
  @override
  _UpcomingQuestionTileState createState() => _UpcomingQuestionTileState();
}

class _UpcomingQuestionTileState extends State<UpcomingQuestionTile> {
  late Map<String, dynamic> _likes;
  bool _isUpdating = false;
  
  @override
  void initState() {
    super.initState();
    _likes = Map<String, dynamic>.from(widget.question['likes'] ?? {});
  }
  
  Future<void> _toggleLike() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _isUpdating) return;
    
    setState(() {
      _isUpdating = true;
    });
    
    try {
      final questionId = widget.question['id'];
      
      // Toggle like locally first
      setState(() {
        if (_likes.containsKey(user.uid)) {
          _likes.remove(user.uid);
        } else {
          _likes[user.uid] = true;
        }
      });
      
      // Update in database
      final cosmos = CosmosRestService();
      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["$questionId"]'
      };
      
      await cosmos.updateOne('upcoming_live_qa_questions', questionId, {
        'likes': _likes,
      }, extraHeaders: headers);
      
    } catch (e) {
      print('[LIKE][ERROR] Error toggling like: $e');
      
      // Revert if failed
      setState(() {
        if (_likes.containsKey(user.uid)) {
          _likes.remove(user.uid);
        } else {
          _likes[user.uid] = true;
        }
      });
    } finally {
      setState(() {
        _isUpdating = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final hasLiked = user != null && _likes.containsKey(user.uid);
    
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(radius: 18, backgroundColor: Colors.grey),
      title: Text(widget.question['text'] ?? '',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      subtitle: Text(
          '${widget.question['userName'] ?? ''} • ${formatTime(widget.question['timestamp'])}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _isUpdating ? null : _toggleLike,
            child: Icon(
              Icons.favorite,
              color: hasLiked ? Colors.pink : Colors.grey,
              size: 20,
            ),
          ),
          const SizedBox(width: 4),
          Text('${_likes.length}', style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

// Helper function to format time
String formatTime(dynamic timeInput) {
  if (timeInput == null) return '';
  
  DateTime timestamp;
  
  try {
    if (timeInput is String) {
      timestamp = DateTime.parse(timeInput);
    } else if (timeInput is DateTime) {
      timestamp = timeInput;
    } else {
      return '';
    }
    
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  } catch (e) {
    return '';
  }
}
