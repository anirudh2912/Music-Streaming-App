import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/blend/blend_playlist_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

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
  String _commonArtist = "Chaleya";
  String _senderDisplayName = '';
  String _receiverDisplayName = '';
  List<String> _commonArtists = [];

  @override
  void initState() {
    super.initState();
    _loadAndCompute();
  }

  Future<void> _loadAndCompute() async {
    final cosmos = CosmosRestService();

    // Fetch sender's user doc by username
    final senderUsers = await cosmos.find('users', {'username': widget.senderUsername});
    if (senderUsers.isEmpty) {
      setState(() => _senderDisplayName = widget.senderUsername);
      return;
    }
    final senderDoc = senderUsers.first;
    final senderId = senderDoc['id'] ?? senderDoc['_id'] ?? '';
    _senderDisplayName = senderDoc['username'] ?? senderDoc['name'] ?? widget.senderUsername;

    // Fetch preferences for sender and current user
    final senderPrefsList = await cosmos.find('preferences', {'id': senderId});
    final currentUserPrefsList = await cosmos.find('preferences', {'id': widget.currentUserEmail});
    Map<String, dynamic>? senderPrefs = senderPrefsList.isNotEmpty ? senderPrefsList.first : null;
    Map<String, dynamic>? currentUserPrefs = currentUserPrefsList.isNotEmpty ? currentUserPrefsList.first : null;

    _receiverDisplayName = FirebaseAuth.instance.currentUser?.displayName ?? widget.currentUserEmail;

    final senderArtists = List<String>.from(senderPrefs?['selectedArtists'] ?? []);
    final senderGenres = List<String>.from(senderPrefs?['selectedGenres'] ?? []);
    final currentUserArtists = List<String>.from(currentUserPrefs?['selectedArtists'] ?? []);
    final currentUserGenres = List<String>.from(currentUserPrefs?['selectedGenres'] ?? []);

    _commonArtists = senderArtists.toSet().intersection(currentUserArtists.toSet()).toList();

    final artistMatches = _calculateMatch(senderArtists, currentUserArtists);
    final genreMatches = _calculateMatch(senderGenres, currentUserGenres);

    final totalMatch = (artistMatches * 0.6) + (genreMatches * 0.4);

    _commonArtist = _commonArtists.isNotEmpty
        ? _commonArtists.first
        : (senderArtists.isNotEmpty ? senderArtists.first : "Chaleya");

    if (mounted) {
      setState(() {
        _matchPercentage = totalMatch;
      });

      Future.delayed(const Duration(seconds: 3), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => BlendPlaylistScreen(
              user1: _senderDisplayName,
              user2: _receiverDisplayName,
              commonArtists: _commonArtists,
            ),
          ),
        );
      });
    }
  }

  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty || list2.isEmpty) return 0.0;
    final commonItems = list1.toSet().intersection(list2.toSet()).length;
    final maxLength = list1.length > list2.length ? list1.length : list2.length;
    return (commonItems / maxLength) * 100;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF362551),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "$_senderDisplayName + $_receiverDisplayName",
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
                'The Artist That Brings You Two Together: "$_commonArtist"',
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
