import 'dart:math';
import 'package:flutter/material.dart';
import 'package:websonix/pages/blend/blend_success_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class MagnifyingScreen extends StatefulWidget {
  final String senderUsername;
  final String currentUserId;  // Changed from currentUserEmail to currentUserId

  const MagnifyingScreen({
    super.key,
    required this.senderUsername,
    required this.currentUserId,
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
      // 1. Lookup sender user document by username (to get their UUID)
      final senderUsers = await cosmos.find('users', {'username': widget.senderUsername});
      if (senderUsers.isEmpty) {
        // Sender user not found - skip with 0 match score
        _navigateToBlendSuccess(0);
        return;
      }
      final senderUser = senderUsers.first;
      final senderId = senderUser['id'] ?? senderUser['_id'] ?? '';

      // 2. Fetch preferences for sender and current user by UUID (id)
      final senderPrefsList = await cosmos.find('preferences', {'id': senderId});
      final currentPrefsList = await cosmos.find('preferences', {'id': widget.currentUserId});

      // If preferences missing for either, match = 0
      if (senderPrefsList.isEmpty || currentPrefsList.isEmpty) {
        _navigateToBlendSuccess(0);
        return;
      }

      final senderPrefs = senderPrefsList.first;
      final currentPrefs = currentPrefsList.first;

      // Extract selected artists and genres - ensure lists of strings
      final List<String> senderArtists = List<String>.from(senderPrefs['selectedArtists'] ?? []);
      final List<String> senderGenres = List<String>.from(senderPrefs['selectedGenres'] ?? []);
      final List<String> currentArtists = List<String>.from(currentPrefs['selectedArtists'] ?? []);
      final List<String> currentGenres = List<String>.from(currentPrefs['selectedGenres'] ?? []);

      // Calculate weighted match percentage: 60% artists + 40% genres
      final artistMatchScore = _calculateMatch(senderArtists, currentArtists);
      final genreMatchScore = _calculateMatch(senderGenres, currentGenres);
      final totalMatchScore = (artistMatchScore * 0.6) + (genreMatchScore * 0.4);

      setState(() {
        _matchPercentage = totalMatchScore;
      });

      // Wait for 5 seconds displaying the match score, then navigate
      Future.delayed(const Duration(seconds: 5), () {
        _navigateToBlendSuccess(totalMatchScore);
      });
    } catch (e) {
      print('Error calculating match: $e');
      _navigateToBlendSuccess(0);
    }
  }

  /// Computes the percentage of items that match between two lists
  /// Returns value 0 to 100
  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty || list2.isEmpty) return 0.0;
    final commonItemsCount = list1.toSet().intersection(list2.toSet()).length;
    final maxLength = max(list1.length, list2.length);
    return (commonItemsCount / maxLength) * 100;
  }

  /// Navigates to the success screen, passing the match score and user info
  void _navigateToBlendSuccess(double matchScore) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BlendSuccessScreen(
          senderUsername: widget.senderUsername,
          currentUserEmail: widget.currentUserId, // Pass UUID if BlendSuccessScreen expects UUID
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    String connectionMessage;
    if (_matchPercentage > 85) {
      connectionMessage = "You have an amazing connection!";
    } else if (_matchPercentage >= 45 && _matchPercentage <= 65) {
      connectionMessage = "You two meet right in the middle";
    } else {
      connectionMessage = "You might have different tastes";
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              connectionMessage,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Color(0xFFE817BB),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            _MagnifyingProgressIndicator(
              percentage: _matchPercentage,
              screenWidth: screenWidth,
              screenHeight: MediaQuery.of(context).size.height,
            ),
            if (_matchPercentage == 0)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(
                  "Calculating your match score...",
                  style: TextStyle(color: Colors.grey[600]),
                ),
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
    Key? key,
  }) : super(key: key);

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
