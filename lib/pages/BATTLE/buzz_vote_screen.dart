import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'buzz_vote_thankyou.dart';

class BuzzVoteScreen extends StatelessWidget {
  final String battleId;
  const BuzzVoteScreen({Key? key, required this.battleId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('battles').doc(battleId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Failed to load battle info'));
          }
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final List participants = data['participants'] ?? [];
          if (participants.isEmpty) {
            return const Center(child: Text('No artists found for this battle'));
          }
          return _VoteOptions(battleId: battleId, artistIds: participants);
        },
      ),
    );
  }
}

class _VoteOptions extends StatefulWidget {
  final String battleId;
  final List artistIds;
  const _VoteOptions({required this.battleId, required this.artistIds});

  @override
  State<_VoteOptions> createState() => _VoteOptionsState();
}

class _VoteOptionsState extends State<_VoteOptions> {
  int? selectedIdx;
  bool isSubmitting = false;
  String? errorMsg;
  List<Map<String, dynamic>> artists = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchArtists();
  }

  Future<void> _checkIfVoted() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    final votesQuery = await FirebaseFirestore.instance
      .collection('battles')
      .doc(widget.battleId)
      .collection('votes')
      .where('userId', isEqualTo: userId)
      .get();
    if (votesQuery.docs.isNotEmpty) {
      setState(() {
        // hasVoted = true; // Removed as per edit hint
        // votedArtistId = votesQuery.docs.first['artistId']; // Removed as per edit hint
      });
      // Redirect to thank you page after build // Removed as per edit hint
      // WidgetsBinding.instance.addPostFrameCallback((_) { // Removed as per edit hint
      //   Navigator.pushReplacement( // Removed as per edit hint
      //     context, // Removed as per edit hint
      //     MaterialPageRoute( // Removed as per edit hint
      //       builder: (context) => BuzzVoteThankYou(artistId: votedArtistId!), // Removed as per edit hint
      //     ), // Removed as per edit hint
      //   ); // Removed as per edit hint
      // }); // Removed as per edit hint
    }
  }

  Future<void> _fetchArtists() async {
    setState(() { isLoading = true; });
    try {
      final List<Map<String, dynamic>> loaded = [];
      for (final uid in widget.artistIds) {
        final doc = await FirebaseFirestore.instance.collection('artists').doc(uid).get();
        final data = doc.data();
        if (data != null) {
          loaded.add({
            'id': uid,
            'name': data['stageName'] ?? 'Artist',
            'profilePicture': data['profilePicture'] ?? '',
          });
        }
      }
      setState(() { artists = loaded; isLoading = false; });
    } catch (e) {
      setState(() { errorMsg = 'Failed to load artists'; isLoading = false; });
    }
  }

  Future<void> _submitVote() async {
    if (selectedIdx == null) return;
    setState(() { isSubmitting = true; errorMsg = null; });
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception('Not logged in');
      await FirebaseFirestore.instance
        .collection('battles')
        .doc(widget.battleId)
        .collection('votes')
        .add({
          'artistId': artists[selectedIdx!]['id'],
          'userId': userId,
          'timestamp': FieldValue.serverTimestamp(),
        });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vote submitted!')));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => BuzzVoteThankYou(artistId: artists[selectedIdx!]['id']),
          ),
        );
      }
    } catch (e) {
      setState(() { errorMsg = 'Failed to submit vote'; });
    } finally {
      setState(() { isSubmitting = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMsg != null) {
      return Center(child: Text(errorMsg!));
    }
    // if (hasVoted) { // Removed as per edit hint
    //   return const SizedBox.shrink(); // UI will be replaced by redirect // Removed as per edit hint
    // } // Removed as per edit hint
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6C2EB7), Color(0xFF2D1152)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          const Text(
            'Vote for winner',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Voting is open for 10 min',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Choose your Favorite artist.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 32),
          for (int i = 0; i < artists.length; i++)
            GestureDetector(
              onTap: () => setState(() => selectedIdx = i),
              child: _voteOption(artists[i]['name'], artists[i]['profilePicture'], selectedIdx == i),
            ),
          const SizedBox(height: 40),
          Container(
            width: 260,
            height: 48,
            child: ElevatedButton(
              onPressed: isSubmitting || selectedIdx == null ? null : _submitVote,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF3EDB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                elevation: 0,
              ),
              child: isSubmitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text(
                      'Done',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _voteOption(String name, String img, bool selected) {
    return Container(
      width: 320,
      height: 64,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFC6F7) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? const Color(0xFFFF3EDB) : Colors.transparent, width: 2),
      ),
      child: Row(
        children: [
          const SizedBox(width: 18),
          CircleAvatar(radius: 24, backgroundImage: img.isNotEmpty ? NetworkImage(img) : null, child: img.isEmpty ? const Icon(Icons.person, size: 32) : null),
          const SizedBox(width: 18),
          Text(
            name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
} 