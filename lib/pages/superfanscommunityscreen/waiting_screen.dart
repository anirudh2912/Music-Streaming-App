import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class WaitingScreen extends StatelessWidget {
  final String? liveId;
  const WaitingScreen({Key? key, this.liveId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF181028),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  // Artist image
                  Container(
                    height: 220,
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage('assets/land_singer.jpg'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  // Hourglass overlay
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('lib/assets/Hourglass.png',
                          width: 48, height: 48),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '14hr,33 min',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18),
                        ),
                      ),
                    ],
                  ),
                  // Live badge
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.pink,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Live',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                    ),
                  ),
                ],
              ),
              Container(
                color: const Color(0xFF181028),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Arijit Singh',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 22),
                          ),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.white24),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {},
                          icon: const Icon(Icons.share,
                              size: 18, color: Colors.white),
                          label: const Text('Share',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: const [
                        Icon(Icons.remove_red_eye,
                            color: Colors.pink, size: 18),
                        SizedBox(width: 4),
                        Text('14k view',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Join Arijit Singh for an unforgettable live session filled with soulful melodies, personal stories ...',
                      style: TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    // Icon row with labels
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Image.asset('lib/assets/Googlecalendar.png',
                                  width: 32, height: 32),
                              const SizedBox(height: 2),
                              const Text('Set Reminder',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Center(
                                  child: Image.asset('lib/assets/chat.png',
                                      width: 32, height: 32)),
                              const SizedBox(height: 2),
                              const Text('Chat',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Image.asset('lib/assets/Gift box.png',
                                  width: 32, height: 32),
                              const SizedBox(height: 2),
                              const Text('Gift',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Dynamic Poll Section
                    PollCard(liveId: liveId),
                    const SizedBox(height: 16),
                    // Chat input row (Sticker and Gift box to the left of the text field)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          // Place sticker and giftbox right before the text field
                          Image.asset('lib/assets/Sticker.png',
                              width: 28, height: 28),
                          const SizedBox(width: 8),
                          Image.asset('lib/assets/Gift box.png',
                              width: 28, height: 28),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              decoration: const InputDecoration(
                                hintText: 'Chat here',
                                hintStyle: TextStyle(color: Colors.white54),
                                border: InputBorder.none,
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.send, color: Colors.pink),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  const _IconLabel({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.pink, size: 28),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
      ],
    );
  }
}

class PollCard extends StatefulWidget {
  final String? liveId;
  const PollCard({Key? key, this.liveId}) : super(key: key);
  @override
  State<PollCard> createState() => _PollCardState();
}

class _PollCardState extends State<PollCard> {
  Map<String, dynamic>? pollData;
  List selectedOptions = [];
  bool hasVoted = false;
  bool loading = true;
  Map<String, int> voteCounts = {};
  int totalVotes = 0;
  bool allowMultiple = false;

  @override
  void initState() {
    super.initState();
    print('[PollCard] liveId received: \\${widget.liveId}');
    fetchPoll();
  }

  Future<void> fetchPoll() async {
    final liveId = widget.liveId;
    if (liveId == null) {
      print('[PollCard] liveId is null, cannot fetch poll.');
      setState(() {
        loading = false;
      });
      return;
    }
    final doc = await getLiveRoomRest(liveId);
    if (doc != null && doc['poll'] != null) {
      pollData = doc['poll'];
      print('[PollCard] pollData fetched: \\${pollData}');
      allowMultiple = pollData?['allowMultipleAnswers'] ?? false;
      await fetchUserVote(liveId);
      await fetchVoteCounts(liveId);
    } else {
      print('[PollCard] No poll data found for liveId: \\${liveId}');
    }
    setState(() {
      loading = false;
    });
  }

  Future<void> fetchUserVote(String liveId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final voteDoc = await getUserVoteRest(liveId, user.uid);
    if (voteDoc != null) {
      selectedOptions = List.from(voteDoc['selectedOptions'] ?? []);
      hasVoted = true;
    }
  }

  Future<void> fetchVoteCounts(String liveId) async {
    final votesSnap = await getPollVotesRest(liveId);
    voteCounts = {};
    totalVotes = 0;
    for (var doc in votesSnap) {
      final opts = List.from(doc['selectedOptions'] ?? []);
      for (var opt in opts) {
        voteCounts[opt] = (voteCounts[opt] ?? 0) + 1;
        totalVotes++;
      }
    }
  }

  Future<void> submitVote() async {
    final user = FirebaseAuth.instance.currentUser;
    final liveId = widget.liveId;
    if (user == null || liveId == null) return;
    await submitVoteRest(liveId, user.uid, selectedOptions);
    await fetchVoteCounts(liveId);
    setState(() {
      hasVoted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (widget.liveId == null) {
      print('[PollCard] Widget build: liveId is null');
      return const SizedBox();
    }
    if (pollData == null) {
      print('[PollCard] Widget build: pollData is null');
      return const SizedBox();
    }
    final question = pollData?['question'] ?? '';
    final options = List<String>.from(pollData?['options'] ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(question,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16)),
        const SizedBox(height: 10),
        ...options.asMap().entries.map((entry) {
          final idx = entry.key;
          final opt = entry.value;
          final isSelected = selectedOptions.contains(opt);
          final votes = voteCounts[opt] ?? 0;
          final percent = totalVotes > 0
              ? (votes / totalVotes * 100).toStringAsFixed(1)
              : '0';
          return GestureDetector(
            onTap: hasVoted
                ? null
                : () {
                    setState(() {
                      if (allowMultiple) {
                        if (isSelected) {
                          selectedOptions.remove(opt);
                        } else {
                          selectedOptions.add(opt);
                        }
                      } else {
                        selectedOptions = [opt];
                      }
                    });
                  },
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color:
                    isSelected ? Colors.pink.withOpacity(0.2) : Colors.white10,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: isSelected ? Colors.pink : Colors.white24),
              ),
              child: Row(
                children: [
                  if (hasVoted)
                    Icon(Icons.bar_chart, color: Colors.pink, size: 20),
                  if (!hasVoted)
                    Icon(
                      allowMultiple
                          ? (isSelected
                              ? Icons.check_box
                              : Icons.check_box_outline_blank)
                          : (isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked),
                      color: isSelected ? Colors.pink : Colors.white54,
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(opt,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 15)),
                  ),
                  if (hasVoted)
                    Text('$votes',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14)),
                  if (hasVoted)
                    Text('  ($percent%)',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 13)),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        if (!hasVoted)
          ElevatedButton(
            onPressed: selectedOptions.isEmpty ? null : submitVote,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pink,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(allowMultiple ? 'Submit Answers' : 'Submit Answer'),
          ),
        if (hasVoted)
          Text('Thank you for voting!',
              style: const TextStyle(
                  color: Colors.pink, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// Replace CosmosDbService.getLiveRoom(liveId)
Future<Map<String, dynamic>?> getLiveRoomRest(String liveId) async {
  final cosmos = CosmosRestService();
  final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
  final db = dotenv.env['COSMOSDB_DATABASE'];
  final collection =
      dotenv.env['COSMOSDB_LIVE_ROOMS_COLLECTION'] ?? 'live_rooms';
  final url =
      'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/$liveId';
  final result = await cosmos.queryCosmos(url: url, method: 'GET');
  return result['Document'] ?? result['document'];
}

// Replace CosmosDbService.getUserVote(liveId, userId)
Future<Map<String, dynamic>?> getUserVoteRest(
    String liveId, String userId) async {
  final room = await getLiveRoomRest(liveId);
  if (room == null) return null;
  final pollVotes = room['poll_votes'] as List<dynamic>? ?? [];
  return pollVotes.cast<Map<String, dynamic>?>().firstWhere(
        (vote) => vote?['userId'] == userId,
        orElse: () => null,
      );
}

// Replace CosmosDbService.getPollVotes(liveId)
Future<List<Map<String, dynamic>>> getPollVotesRest(String liveId) async {
  final room = await getLiveRoomRest(liveId);
  if (room == null) return [];
  final pollVotes = room['poll_votes'] as List<dynamic>? ?? [];
  return pollVotes.cast<Map<String, dynamic>>();
}

// Replace CosmosDbService.submitVote(liveId, userId, selectedOptions)
Future<void> submitVoteRest(
    String liveId, String userId, List selectedOptions) async {
  final cosmos = CosmosRestService();
  final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
  final db = dotenv.env['COSMOSDB_DATABASE'];
  final collection =
      dotenv.env['COSMOSDB_LIVE_ROOMS_COLLECTION'] ?? 'live_rooms';
  final url =
      'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/$liveId';
  final room = await getLiveRoomRest(liveId);
  if (room == null) return;
  List<dynamic> pollVotes = room['poll_votes'] as List<dynamic>? ?? [];
  pollVotes = pollVotes.where((vote) => vote['userId'] != userId).toList();
  pollVotes.add({
    'userId': userId,
    'selectedOptions': selectedOptions,
    'timestamp': DateTime.now().toUtc().toIso8601String(),
  });
  await cosmos.queryCosmos(
    url: url,
    method: 'PUT',
    body: {
      'id': liveId,
      ...room,
      'poll_votes': pollVotes,
    },
  );
}
