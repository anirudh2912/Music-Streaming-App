import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/blend/blend_playlist_screen.dart';

class BlendSuccessScreen extends StatefulWidget {
  final String senderUsername;
  final String currentUserEmail;

  BlendSuccessScreen({
    super.key,
    required this.senderUsername,
    required this.currentUserEmail,
  });

  @override
  State<BlendSuccessScreen> createState() => _BlendSuccessScreenState();
}

class _BlendSuccessScreenState extends State<BlendSuccessScreen> {
  double _matchPercentage = 0.0;
  String _commonSong = "Chaleya";
  String _senderEmail = '';

  @override
  void initState() {
    super.initState();
    _calculateMatchPercentage();
    Future.delayed(const Duration(seconds: 5), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => BlendPlaylistScreen()),
      );
    });
  }

  Future<void> _calculateMatchPercentage() async {
    // Get sender's email
    final senderQuery = await FirebaseFirestore.instance
        .collection('users')
        .where('username', isEqualTo: widget.senderUsername)
        .get();

    if (senderQuery.docs.isNotEmpty) {
      _senderEmail = senderQuery.docs.first.id;
    }

    // Get both users' preferences
    final senderPrefs = await FirebaseFirestore.instance
        .collection('preferences')
        .doc(_senderEmail)
        .get();

    final currentUserPrefs = await FirebaseFirestore.instance
        .collection('preferences')
        .doc(widget.currentUserEmail)
        .get();

    // Extract artists and genres
    final senderArtists = List<String>.from(senderPrefs['selectedArtists'] ?? []);
    final senderGenres = List<String>.from(senderPrefs['selectedGenres'] ?? []);
    
    final currentUserArtists = List<String>.from(currentUserPrefs['selectedArtists'] ?? []);
    final currentUserGenres = List<String>.from(currentUserPrefs['selectedGenres'] ?? []);

    // Calculate matches
    final artistMatches = _calculateMatch(senderArtists, currentUserArtists);
    final genreMatches = _calculateMatch(senderGenres, currentUserGenres);

    // Calculate weighted average (60% artists, 40% genres)
    final totalMatch = (artistMatches * 0.6) + (genreMatches * 0.4);
    
    setState(() {
      _matchPercentage = totalMatch;
    });
  }

  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty && list2.isEmpty) return 0.0;
    
    final commonItems = list1.toSet().intersection(list2.toSet()).length;
    final maxLength = list1.length > list2.length ? list1.length : list2.length;
    
    return (commonItems / maxLength) * 100;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF362551),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0C2C), Color(0xFF120A22)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "${widget.senderUsername} + ${FirebaseAuth.instance.currentUser?.displayName ?? 'You'}",
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "${_matchPercentage.toStringAsFixed(0)}% Taste Match",
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            ClipOval(
              child: Image.asset(
                "lib/assets/chaleya.png",
                width: 120,
                height: 120,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50),
              child: Text(
                'The Song That Brings You Two Together Is "$_commonSong"',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}