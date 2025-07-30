import 'dart:math';
import 'package:flutter/material.dart';
import 'package:websonix/pages/blend/blend_success_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class MagnifyingScreen extends StatefulWidget {
  final String senderUsername;
  final String currentUserEmail;

  const MagnifyingScreen({
    super.key,
    required this.senderUsername,
    required this.currentUserEmail,
  });

  @override
  State<MagnifyingScreen> createState() => _MagnifyingScreenState();
}

class _MagnifyingScreenState extends State<MagnifyingScreen> {
  double _matchPercentage = 0;

  @override
  void initState() {
    super.initState();
    _fetchAndCalculateMatch();
  }

  Future<void> _fetchAndCalculateMatch() async {
    final cosmos = CosmosRestService();

    try {
      // Find sender user info by username to get user id or email
      final senderUsers = await cosmos.find('users', {'username': widget.senderUsername});
      if (senderUsers.isEmpty) {
        _navigateToBlendSuccess(0);
        return;
      }
      final senderUser = senderUsers.first;
      final senderId = senderUser['id'] ?? senderUser['_id'] ?? '';

      // Fetch preferences for sender and current user
      final senderPrefsList = await cosmos.find('preferences', {'id': senderId});
      final currentUserPrefsList = await cosmos.find('preferences', {'id': widget.currentUserEmail});

      if (senderPrefsList.isEmpty || currentUserPrefsList.isEmpty) {
        _navigateToBlendSuccess(0);
        return;
      }
      final senderPrefs = senderPrefsList.first;
      final currentUserPrefs = currentUserPrefsList.first;

      // Prepare artists and genres lists
      final List<String> senderArtists =
          List<String>.from(senderPrefs['selectedArtists'] ?? []);
      final List<String> senderGenres =
          List<String>.from(senderPrefs['selectedGenres'] ?? []);
      final List<String> currentUserArtists =
          List<String>.from(currentUserPrefs['selectedArtists'] ?? []);
      final List<String> currentUserGenres =
          List<String>.from(currentUserPrefs['selectedGenres'] ?? []);

      // Calculate weighted match percentage
      final artistMatches = _calculateMatch(senderArtists, currentUserArtists);
      final genreMatches = _calculateMatch(senderGenres, currentUserGenres);
      final totalMatch = (artistMatches * 0.6) + (genreMatches * 0.4);

      setState(() {
        _matchPercentage = totalMatch;
      });

      Future.delayed(const Duration(seconds: 5), () {
        _navigateToBlendSuccess(totalMatch);
      });
    } catch (e) {
      print('Error calculating match: $e');
      _navigateToBlendSuccess(0);
    }
  }

  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty || list2.isEmpty) return 0.0;
    final commonItems = list1.toSet().intersection(list2.toSet()).length;
    final maxLength = max(list1.length, list2.length);
    return (commonItems / maxLength) * 100;
  }

  void _navigateToBlendSuccess(double match) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => BlendSuccessScreen(
          senderUsername: widget.senderUsername,
          currentUserEmail: widget.currentUserEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _matchPercentage > 85
                  ? "You have an amazing connection!"
                  : _matchPercentage >= 45 && _matchPercentage <= 65
                      ? "You two meet right in the middle"
                      : "You might have different tastes",
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Color(0xFFE817BB),
              ),
            ),
            const SizedBox(height: 20),
            _MagnifyingProgressIndicator(
              percentage: _matchPercentage,
              screenWidth: screenWidth,
              screenHeight: screenHeight,
            ),
          ],
        ),
      ),
    );
  }
}

class _MagnifyingProgressIndicator extends StatelessWidget {
  final double percentage;
  final double screenWidth;
  final double screenHeight;

  const _MagnifyingProgressIndicator({
    required this.percentage,
    required this.screenWidth,
    required this.screenHeight,
  });

  @override
  Widget build(BuildContext context) {
    final double imageSize = screenWidth * 0.4;
    final double textSize = screenWidth * 0.045;
    final double topPosition = imageSize * 0.275;
    final double rightPosition = imageSize * 0.281;

    return Stack(
      alignment: Alignment.center,
      children: [
        Image.asset(
          "lib/assets/magnify.png",
          width: imageSize,
          height: imageSize,
        ),
        Positioned(
          top: topPosition,
          right: rightPosition,
          child: Text(
            "${percentage.toStringAsFixed(0)}%",
            style: TextStyle(
              fontSize: textSize,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFE817BB),
            ),
          ),
        ),
      ],
    );
  }
}
