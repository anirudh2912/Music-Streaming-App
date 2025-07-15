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
      future: (() async {
        final cosmos = CosmosRestService();
        final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
        final db = dotenv.env['COSMOSDB_DATABASE'];
        final collection =
            dotenv.env['COSMOSDB_LIVE_ROOMS_COLLECTION'] ?? 'live_rooms';
        final url =
            'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
        final now =
            DateTime.now().subtract(Duration(minutes: 1)).toIso8601String();
        final body = {
          "query":
              "SELECT * FROM c WHERE c.isLive = false AND c.scheduledFor > @now",
          "parameters": [
            {"name": "@now", "value": now}
          ]
        };
        final result =
            await cosmos.queryCosmos(url: url, method: 'POST', body: body);
        final lives =
            (result['Documents'] ?? result['documents'] ?? []) as List;
        lives.sort((a, b) => (DateTime.parse(a['scheduledFor']))
            .compareTo(DateTime.parse(b['scheduledFor'])));
        return lives.cast<Map<String, dynamic>>();
      })(),
      builder: (context, snapshot) {
        String? liveId;
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          liveId = snapshot.data!.first['_id'].toString();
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 2),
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
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (liveId != null) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      WaitingScreen(liveId: liveId!),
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
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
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
                future: (() async {
                  final cosmos = CosmosRestService();
                  final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
                  final db = dotenv.env['COSMOSDB_DATABASE'];
                  final collection =
                      dotenv.env['COSMOSDB_UPCOMING_QA_COLLECTION'] ??
                          'upcoming_live_qa_questions';
                  final url =
                      'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                  final body = {
                    "query": "SELECT * FROM c WHERE c.liveId = @liveId",
                    "parameters": [
                      {"name": "@liveId", "value": liveId ?? 'default'}
                    ]
                  };
                  final result = await cosmos.queryCosmos(
                      url: url, method: 'POST', body: body);
                  final questions = (result['Documents'] ??
                      result['documents'] ??
                      []) as List;
                  questions.sort((a, b) => (DateTime.parse(a['timestamp']))
                      .compareTo(DateTime.parse(b['timestamp'])));
                  return questions.cast<Map<String, dynamic>>();
                })(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());
                  final questions = snapshot.data!;
                  if (questions.isEmpty) return const Text('No questions yet.');
                  // Sort by likes
                  questions.sort((a, b) {
                    final aLikes =
                        (a['likes'] as Map<String, dynamic>?)?.length ?? 0;
                    final bLikes =
                        (b['likes'] as Map<String, dynamic>?)?.length ?? 0;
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
                future: (() async {
                  final cosmos = CosmosRestService();
                  final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
                  final db = dotenv.env['COSMOSDB_DATABASE'];
                  final collection =
                      dotenv.env['COSMOSDB_LIVE_ROOMS_COLLECTION'] ??
                          'live_rooms';
                  final url =
                      'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                  final now = DateTime.now()
                      .subtract(Duration(minutes: 1))
                      .toIso8601String();
                  final body = {
                    "query":
                        "SELECT * FROM c WHERE c.isLive = false AND c.scheduledFor > @now",
                    "parameters": [
                      {"name": "@now", "value": now}
                    ]
                  };
                  final result = await cosmos.queryCosmos(
                      url: url, method: 'POST', body: body);
                  final lives = (result['Documents'] ??
                      result['documents'] ??
                      []) as List;
                  lives.sort((a, b) => (DateTime.parse(a['scheduledFor']))
                      .compareTo(DateTime.parse(b['scheduledFor'])));
                  return lives.cast<Map<String, dynamic>>();
                })(),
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

class _QuestionItem extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(radius: 22, backgroundColor: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "What's your approach to designing for accessibility?",
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500),
                  maxLines: null,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('2hr ago',
                        style: TextStyle(color: Colors.black38, fontSize: 13)),
                    const Spacer(),
                    Row(
                      children: const [
                        Icon(Icons.favorite, color: Colors.black26, size: 14),
                        SizedBox(width: 2),
                        Text('480 likes',
                            style:
                                TextStyle(color: Colors.black38, fontSize: 13)),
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

class ScheduledLiveCard extends StatelessWidget {
  final Map<String, dynamic> live;
  const ScheduledLiveCard({required this.live});

  @override
  Widget build(BuildContext context) {
    final scheduledFor = (live['scheduledFor'] as DateTime);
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
    final liveId = live['_id'];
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
                    style:
                        const TextStyle(color: Colors.black54, fontSize: 15)),
                const SizedBox(height: 4),
                Text(artistName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 4),
                Text(eventTitle,
                    style:
                        const TextStyle(color: Colors.black54, fontSize: 15)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 0, vertical: 0),
                        alignment: Alignment.centerLeft,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) =>
                                    WaitingScreen(liveId: liveId),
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
                final cosmos = CosmosRestService();
                final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
                final db = dotenv.env['COSMOSDB_DATABASE'];
                final collection =
                    dotenv.env['COSMOSDB_UPCOMING_QA_COLLECTION'] ??
                        'upcoming_live_qa_questions';
                final url =
                    'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                final body = {
                  "query": "SELECT * FROM c WHERE c.liveId = @liveId",
                  "parameters": [
                    {"name": "@liveId", "value": liveId}
                  ]
                };
                final result = await cosmos.queryCosmos(
                    url: url, method: 'POST', body: body);
                final existingQuestions =
                    (result['Documents'] ?? result['documents'] ?? []) as List;
                final existingQuestion = existingQuestions.firstWhere(
                    (q) =>
                        (q['text'] as String).trim() == controller.text.trim(),
                    orElse: () => null);

                if (existingQuestion == null) {
                  final newQuestion = {
                  'text': controller.text.trim(),
                  'userId': user.uid,
                  'userName': user.displayName ?? 'User',
                    'timestamp': DateTime.now().toIso8601String(),
                  'likes': {},
                  'liveId': liveId,
                  };
                  final insertUrl =
                      'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                  final insertBody = {
                    "query":
                        "INSERT INTO c (text, userId, userName, timestamp, likes, liveId) VALUES (@text, @userId, @userName, @timestamp, @likes, @liveId)",
                    "parameters": [
                      {"name": "@text", "value": newQuestion['text']},
                      {"name": "@userId", "value": newQuestion['userId']},
                      {"name": "@userName", "value": newQuestion['userName']},
                      {"name": "@timestamp", "value": newQuestion['timestamp']},
                      {"name": "@likes", "value": newQuestion['likes']},
                      {"name": "@liveId", "value": newQuestion['liveId']}
                    ]
                  };
                  await cosmos.queryCosmos(
                      url: insertUrl, method: 'POST', body: insertBody);
                }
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

void showAllArtistCardQuestionsDialog(BuildContext context, String liveId) {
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
                  future: (() async {
                    final cosmos = CosmosRestService();
                    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
                    final db = dotenv.env['COSMOSDB_DATABASE'];
                    final collection =
                        dotenv.env['COSMOSDB_UPCOMING_QA_COLLECTION'] ??
                            'upcoming_live_qa_questions';
                    final url =
                        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                    final body = {
                      "query": "SELECT * FROM c WHERE c.liveId = @liveId",
                      "parameters": [
                        {"name": "@liveId", "value": liveId}
                      ]
                    };
                    final result = await cosmos.queryCosmos(
                        url: url, method: 'POST', body: body);
                    final questions = (result['Documents'] ??
                        result['documents'] ??
                        []) as List;
                    questions.sort((a, b) => (DateTime.parse(a['timestamp']))
                        .compareTo(DateTime.parse(b['timestamp'])));
                    return questions.cast<Map<String, dynamic>>();
                  })(),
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
                        final question = questions[index];
                        final user = FirebaseAuth.instance.currentUser;
                        final likes =
                            Map<String, dynamic>.from(question['likes'] ?? {});
                        final hasLiked =
                            user != null && likes.containsKey(user.uid);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                              radius: 18, backgroundColor: Colors.grey),
                          title: Text(question['text'] ?? '',
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w500)),
                          subtitle: Text(
                              '${question['userName'] ?? ''} • ${formatTime(question['timestamp'])}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: user == null
                                    ? null
                                    : () async {
                                        final cosmos = CosmosRestService();
                                        final baseUrl =
                                            dotenv.env['COSMOSDB_BASE_URL'];
                                        final db =
                                            dotenv.env['COSMOSDB_DATABASE'];
                                        final collection = dotenv.env[
                                                'COSMOSDB_UPCOMING_QA_COLLECTION'] ??
                                            'upcoming_live_qa_questions';
                                        final url =
                                            'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                                        final body = {
                                          "query":
                                              "SELECT * FROM c WHERE c.liveId = @liveId",
                                          "parameters": [
                                            {"name": "@liveId", "value": liveId}
                                          ]
                                        };
                                        final result = await cosmos.queryCosmos(
                                            url: url,
                                            method: 'POST',
                                            body: body);
                                        final existingQuestions =
                                            (result['Documents'] ??
                                                result['documents'] ??
                                                []) as List;
                                        final existingQuestion =
                                            existingQuestions.firstWhere(
                                                (q) =>
                                                    (q['text'] as String)
                                                            .trim() ==
                                                        question['text'] &&
                                                    (q['userId'] as String) ==
                                                        user.uid,
                                                orElse: () => null);

                                        if (existingQuestion != null) {
                                          likes.remove(user.uid);
                                        } else {
                                          likes[user.uid] = true;
                                        }
                                        final updateUrl =
                                            'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                                        final updateBody = {
                                          "query":
                                              "UPDATE c SET likes = @likes WHERE _id = @id",
                                          "parameters": [
                                            {"name": "@likes", "value": likes},
                                            {
                                              "name": "@id",
                                              "value": question['_id']
                                            }
                                          ]
                                        };
                                        await cosmos.queryCosmos(
                                            url: updateUrl,
                                            method: 'POST',
                                            body: updateBody);
                                      },
                                child: Icon(Icons.favorite,
                                    color: hasLiked ? Colors.pink : Colors.grey,
                                    size: 20),
                              ),
                              const SizedBox(width: 4),
                              Text('${likes.length}',
                                  style: const TextStyle(fontSize: 14)),
                            ],
                          ),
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

class UpcomingQuestionTile extends StatelessWidget {
  final Map<String, dynamic> question;
  const UpcomingQuestionTile({required this.question});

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
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: user == null
                ? null
                : () async {
                    final cosmos = CosmosRestService();
                    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
                    final db = dotenv.env['COSMOSDB_DATABASE'];
                    final collection =
                        dotenv.env['COSMOSDB_UPCOMING_QA_COLLECTION'] ??
                            'upcoming_live_qa_questions';
                    final url =
                        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                    final body = {
                      "query": "SELECT * FROM c WHERE c.liveId = @liveId",
                      "parameters": [
                        {"name": "@liveId", "value": question['liveId']}
                      ]
                    };
                    final result = await cosmos.queryCosmos(
                        url: url, method: 'POST', body: body);
                    final existingQuestions = (result['Documents'] ??
                        result['documents'] ??
                        []) as List;
                    final existingQuestion = existingQuestions.firstWhere(
                        (q) =>
                            (q['text'] as String).trim() == question['text'] &&
                            (q['userId'] as String) == user.uid,
                        orElse: () => null);

                    if (existingQuestion != null) {
                      likes.remove(user.uid);
                    } else {
                      likes[user.uid] = true;
                    }
                    final updateUrl =
                        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                    final updateBody = {
                      "query": "UPDATE c SET likes = @likes WHERE _id = @id",
                      "parameters": [
                        {"name": "@likes", "value": likes},
                        {"name": "@id", "value": question['_id']}
                      ]
                    };
                    await cosmos.queryCosmos(
                        url: updateUrl, method: 'POST', body: updateBody);
                  },
            child: Icon(Icons.favorite,
                color: hasLiked ? Colors.pink : Colors.grey, size: 20),
          ),
          const SizedBox(width: 4),
          Text('${likes.length}', style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

void showAllUpcomingQuestionsDialog(BuildContext context) {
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
                  future: () async {
                    final cosmos = CosmosRestService();
                    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
                    final db = dotenv.env['COSMOSDB_DATABASE'];
                    final collection =
                        dotenv.env['COSMOSDB_UPCOMING_QA_COLLECTION'] ??
                            'upcoming_live_qa_questions';
                    final url =
                        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
                    final body = {
                      "query": "SELECT * FROM c WHERE c.liveId = @liveId",
                      "parameters": [
                        {"name": "@liveId", "value": 'default'}
                      ]
                    };
                    final result = await cosmos.queryCosmos(
                        url: url, method: 'POST', body: body);
                    final questions = (result['Documents'] ??
                        result['documents'] ??
                        []) as List;
                    questions.sort((a, b) => (DateTime.parse(a['timestamp']))
                        .compareTo(DateTime.parse(b['timestamp'])));
                    return questions.cast<Map<String, dynamic>>();
                  }(),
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
                        return UpcomingQuestionTile(question: questions[index]);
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

String formatTime(DateTime? ts) {
  if (ts == null) return '';
  final dt = ts;
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${dt.month}/${dt.day}/${dt.year}';
}
