import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../../components/battle_timer.dart';
import 'buzz_vote_screen.dart';
import 'buzz_winner_screen.dart'; // Added import for BuzzWinnerScreen

class BuzzBattle2 extends StatefulWidget {
  final String battleId;
  const BuzzBattle2({Key? key, required this.battleId}) : super(key: key);

  @override
  State<BuzzBattle2> createState() => _BuzzBattle2State();
}

class _BuzzBattle2State extends State<BuzzBattle2> with TickerProviderStateMixin {
  List<Map<String, dynamic>> artists = [];
  String? selectedArtistId;
  bool isLoading = true;
  bool isSendingGift = false;
  bool isSendingLike = false;
  String? feedbackMessage;
  final List<Map<String, String>> gifts = [
    {'type': 'flower', 'label': '🌸'},
    {'type': 'star', 'label': '⭐'},
    {'type': 'fire', 'label': '🔥'},
    {'type': 'clap', 'label': '👏'},
    {'type': 'crown', 'label': '👑'},
  ];
  // Animation state
  String? animatingEmoji;
  int? animatingArtistIndex;
  AnimationController? _emojiController;
  Animation<double>? _emojiAnimation;
  // Comment state
  final TextEditingController _commentController = TextEditingController();
  bool isSendingComment = false;

  @override
  void dispose() {
    _emojiController?.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchArtists();
    _startBattleIfNeeded();
  }

  Future<void> _startBattleIfNeeded() async {
    final docRef = FirebaseFirestore.instance.collection('battles').doc(widget.battleId);
    final doc = await docRef.get();
    final data = doc.data();
    if (data == null || data['battleStartTime'] == null) {
      // Only the host/artist should do this! Add your own host check if needed.
      await docRef.set({
        'battleStartTime': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        'battleDuration': 180, // 3 minutes, change as needed
        'battleEnded': false,
      }, SetOptions(merge: true));
    }
  }

  Future<void> _fetchArtists() async {
    setState(() => isLoading = true);
    final battleDoc = await FirebaseFirestore.instance.collection('battles').doc(widget.battleId).get();
    final data = battleDoc.data();
    if (data == null || data['participants'] == null) {
      setState(() { isLoading = false; });
      return;
    }
    final List uids = data['participants'];
    final List<Map<String, dynamic>> loadedArtists = [];
    for (final uid in uids) {
      final artistDoc = await FirebaseFirestore.instance.collection('artists').doc(uid).get();
      final artistData = artistDoc.data();
      if (artistData != null) {
        loadedArtists.add({
          'id': uid,
          'name': artistData['stageName'] ?? 'Artist',
          'profilePicture': artistData['profilePicture'] ?? '',
        });
      }
    }
    setState(() {
      artists = loadedArtists;
      selectedArtistId = loadedArtists.isNotEmpty ? loadedArtists[0]['id'] : null;
      isLoading = false;
    });
  }

  void _showGiftPicker() async {
    if (selectedArtistId == null) return;
    final selectedGift = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Send a Gift', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            ...gifts.map((gift) => ListTile(
              leading: Text(gift['label']!, style: TextStyle(fontSize: 24)),
              title: Text(gift['type']!.capitalize()),
              onTap: () => Navigator.pop(context, gift['type']),
            )),
            const SizedBox(height: 16),
          ],
        );
      },
    );
    if (selectedGift != null) {
      _sendGift(selectedGift);
    }
  }

  void _triggerEmojiAnimation(String emoji, int artistIndex) {
    _emojiController?.dispose();
    _emojiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _emojiAnimation = Tween<double>(begin: 0, end: -120).animate(
      CurvedAnimation(parent: _emojiController!, curve: Curves.easeOut),
    );
    setState(() {
      animatingEmoji = emoji;
      animatingArtistIndex = artistIndex;
    });
    _emojiController!.forward().then((_) {
      setState(() {
        animatingEmoji = null;
        animatingArtistIndex = null;
      });
    });
  }

  void _sendGift(String giftType) async {
    if (selectedArtistId == null) return;
    setState(() { isSendingGift = true; feedbackMessage = null; });
    try {
      await FirebaseFirestore.instance
        .collection('battles')
        .doc(widget.battleId)
        .collection('gifts')
        .add({
          'artistId': selectedArtistId,
          'userId': FirebaseAuth.instance.currentUser?.uid,
          'giftType': giftType,
          'timestamp': FieldValue.serverTimestamp(),
        });
      final idx = artists.indexWhere((a) => a['id'] == selectedArtistId);
      final emoji = gifts.firstWhere((g) => g['type'] == giftType)['label']!;
      _triggerEmojiAnimation(emoji, idx);
      setState(() { feedbackMessage = 'Gift sent!'; });
    } catch (e) {
      setState(() { feedbackMessage = 'Failed to send gift.'; });
    } finally {
      setState(() { isSendingGift = false; });
      Future.delayed(const Duration(seconds: 1), () => setState(() => feedbackMessage = null));
    }
  }

  void _sendLike() async {
    if (selectedArtistId == null) return;
    setState(() { isSendingLike = true; feedbackMessage = null; });
    try {
      await FirebaseFirestore.instance
        .collection('battles')
        .doc(widget.battleId)
        .collection('likes')
        .add({
          'artistId': selectedArtistId,
          'userId': FirebaseAuth.instance.currentUser?.uid,
          'timestamp': FieldValue.serverTimestamp(),
        });
      final idx = artists.indexWhere((a) => a['id'] == selectedArtistId);
      _triggerEmojiAnimation('❤️', idx);
      setState(() { feedbackMessage = 'Liked!'; });
    } catch (e) {
      setState(() { feedbackMessage = 'Failed to send like.'; });
    } finally {
      setState(() { isSendingLike = false; });
      Future.delayed(const Duration(seconds: 1), () => setState(() => feedbackMessage = null));
    }
  }

  void _sendComment() async {
    final comment = _commentController.text.trim();
    if (comment.isEmpty || selectedArtistId == null) return;
    setState(() { isSendingComment = true; feedbackMessage = null; });
    try {
      await FirebaseFirestore.instance
        .collection('battles')
        .doc(widget.battleId)
        .collection('comments')
        .add({
          'artistId': selectedArtistId,
          'userId': FirebaseAuth.instance.currentUser?.uid,
          'comment': comment,
          'timestamp': FieldValue.serverTimestamp(),
        });
      setState(() { feedbackMessage = 'Comment sent!'; });
      _commentController.clear();
    } catch (e) {
      setState(() { feedbackMessage = 'Failed to send comment.'; });
    } finally {
      setState(() { isSendingComment = false; });
      Future.delayed(const Duration(seconds: 1), () => setState(() => feedbackMessage = null));
    }
  }

  /// Static helper for listeners app to send a gift to the correct Firestore path for this battle.
  static Future<void> sendGiftFromListener({
    required String battleId,
    required String artistId,
    required String giftType,
    required String userId,
  }) async {
    await FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .collection('gifts')
        .add({
      'artistId': artistId,
      'userId': userId,
      'giftType': giftType,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Static helper for listeners app to send a like/heart to the correct Firestore path for this battle.
  static Future<void> sendLikeFromListener({
    required String battleId,
    required String artistId,
    required String userId,
  }) async {
    await FirebaseFirestore.instance
        .collection('battles')
        .doc(battleId)
        .collection('likes')
        .add({
      'artistId': artistId,
      'userId': userId,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final imageHeight = (screenHeight - 180) / 2;

    return Scaffold(
      backgroundColor: const Color(0xFFB0B0B0),
      resizeToAvoidBottomInset: true,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Column(
                    children: [
                      // Purple header with timer and viewers
                      Container(
                        color: const Color(0xFF6C2EB7),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFB0B0B0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: BattleTimer(
                                battleId: widget.battleId,
                                onTimerEnd: () async {
                                  // Fetch votes and determine winner
                                  final votesSnapshot = await FirebaseFirestore.instance
                                      .collection('battles')
                                      .doc(widget.battleId)
                                      .collection('votes')
                                      .get();
                                  final voteCounts = <String, int>{};
                                  for (final doc in votesSnapshot.docs) {
                                    final artistId = doc['artistId'] as String?;
                                    if (artistId != null) {
                                      voteCounts[artistId] = (voteCounts[artistId] ?? 0) + 1;
                                    }
                                  }
                                  if (voteCounts.isNotEmpty) {
                                    final winnerId = voteCounts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
                                    final artistDoc = await FirebaseFirestore.instance.collection('artists').doc(winnerId).get();
                                    final artistData = artistDoc.data();
                                    if (artistData != null && mounted) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => BuzzWinnerScreen(
                                            winnerData: {
                                              'name': artistData['stageName'] ?? 'Winner',
                                              'profilePicture': artistData['profilePicture'] ?? '',
                                              'votes': voteCounts[winnerId] ?? 0,
                                            },
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(Icons.remove_red_eye, color: Colors.white, size: 18),
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB0B0B0),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text('3.1K', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 16)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Artists (vertical, scrollable if needed)
                      Expanded(
                        child: SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight - 220, // leave space for bottom bar and comment
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (int i = 0; i < artists.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          selectedArtistId = artists[i]['id'];
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(24),
                                          border: Border.all(
                                            color: selectedArtistId == artists[i]['id'] ? Colors.purple : Colors.transparent,
                                            width: 4,
                                          ),
                                          boxShadow: [
                                            if (selectedArtistId == artists[i]['id'])
                                              const BoxShadow(
                                                color: Colors.purpleAccent,
                                                blurRadius: 12,
                                                spreadRadius: 1,
                                              ),
                                          ],
                                        ),
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                const SizedBox(height: 16),
                                                ClipRRect(
                                                  borderRadius: BorderRadius.circular(24),
                                                  child: artists[i]['profilePicture'] != ''
                                                      ? Image.network(
                                                          artists[i]['profilePicture'],
                                                          fit: BoxFit.cover,
                                                          height: imageHeight * 0.5,
                                                          width: screenWidth * 0.7,
                                                          errorBuilder: (c, e, s) => const Icon(Icons.person, size: 80, color: Colors.grey),
                                                        )
                                                      : const Icon(Icons.person, size: 80, color: Colors.grey),
                                                ),
                                                const SizedBox(height: 12),
                                                Text(
                                                  artists[i]['name'] ?? 'Artist',
                                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: Colors.black),
                                                ),
                                                if (selectedArtistId == artists[i]['id'])
                                                  const Padding(
                                                    padding: EdgeInsets.only(top: 8.0),
                                                    child: Icon(Icons.check_circle, color: Colors.purple, size: 24),
                                                  ),
                                                const SizedBox(height: 16),
                                              ],
                                            ),
                                            // Floating emoji animation
                                            if (animatingEmoji != null && animatingArtistIndex == i && _emojiAnimation != null)
                                              AnimatedBuilder(
                                                animation: _emojiAnimation!,
                                                builder: (context, child) {
                                                  return Positioned(
                                                    bottom: 60 + _emojiAnimation!.value,
                                                    child: Opacity(
                                                      opacity: 1 - (_emojiAnimation!.value.abs() / 120),
                                                      child: Text(
                                                        animatingEmoji!,
                                                        style: const TextStyle(fontSize: 48),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Bottom bar
                      Container(
                        color: const Color(0xFF2D1152),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.card_giftcard, color: Colors.purpleAccent, size: 28),
                              onPressed: isSendingGift ? null : _showGiftPicker,
                              tooltip: 'Send Gift',
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.share, color: Colors.white, size: 28),
                              onPressed: () {},
                              tooltip: 'Share',
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.favorite, color: Colors.redAccent, size: 28),
                              onPressed: isSendingLike ? null : _sendLike,
                              tooltip: 'Send Like',
                            ),
                          ],
                        ),
                      ),
                      // Comment box
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentController,
                                style: const TextStyle(color: Colors.black),
                                decoration: const InputDecoration(
                                  hintText: 'Send a comment...',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                minLines: 1,
                                maxLines: 2,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: isSendingComment ? null : _sendComment,
                              child: isSendingComment ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Send'),
                            ),
                          ],
                        ),
                      ),
                      if (feedbackMessage != null)
                        Container(
                          color: Colors.black.withOpacity(0.7),
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: Text(
                              feedbackMessage!,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                        ),
                      Container(
                        color: const Color(0xFF7EE6F5),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: const Center(
                          child: Text(
                            'Votes',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 18),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BuzzVoteScreen(battleId: widget.battleId),
            ),
          );
        },
        backgroundColor: Colors.purple,
        child: const Icon(Icons.arrow_forward, color: Colors.white),
        tooltip: 'Go to Voting',
            ),
    );
  }
}

extension StringCasingExtension on String {
  String capitalize() => this.isNotEmpty ? "${this[0].toUpperCase()}${substring(1)}" : "";
} 