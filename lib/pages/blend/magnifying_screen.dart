import 'dart:math';
import 'package:flutter/material.dart';
import 'package:websonix/pages/blend/blend_success_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class MagnifyingScreen extends StatefulWidget {
  final String senderUsername;
  final String requesterUserId;
  final String acceptorUserId;
  final bool isLinkBasedBlend;  // NEW PARAMETER

  const MagnifyingScreen({
    super.key,
    required this.senderUsername,
    required this.requesterUserId,
    required this.acceptorUserId,
    this.isLinkBasedBlend = false,  // Default to proximity-based
  });

  @override
  State<MagnifyingScreen> createState() => _MagnifyingScreenState();
}

class _MagnifyingScreenState extends State<MagnifyingScreen> {
  double _matchPercentage = 0;

  @override
  void initState() {
    super.initState();
    print('[MAGNIFYING][DEBUG] 🔍 Initializing MagnifyingScreen with:');
    print('[MAGNIFYING][DEBUG] 👤 Sender Username: ${widget.senderUsername}');
    print('[MAGNIFYING][DEBUG] 👤 Requester UUID: ${widget.requesterUserId}');
    print('[MAGNIFYING][DEBUG] 👤 Acceptor UUID: ${widget.acceptorUserId}');
    _fetchAndCalculateMatch();
  }

  Future<void> _fetchAndCalculateMatch() async {
    final cosmos = CosmosRestService();

    try {
      print('[MAGNIFYING][DEBUG] 🔄 Fetching preferences for both users...');
      
      // Fetch preferences for both users using their UUIDs directly
      final requesterPrefsList = await cosmos.find('preferences', {'id': widget.requesterUserId});
      final acceptorPrefsList = await cosmos.find('preferences', {'id': widget.acceptorUserId});

      print('[MAGNIFYING][DEBUG] 📊 Requester preferences found: ${requesterPrefsList.length}');
      print('[MAGNIFYING][DEBUG] 📊 Acceptor preferences found: ${acceptorPrefsList.length}');

      // If preferences missing for either user, match = 0
      if (requesterPrefsList.isEmpty) {
        print('[MAGNIFYING][DEBUG] ❌ No preferences found for requester UUID: ${widget.requesterUserId}');
        _navigateToBlendSuccess(0);
        return;
      }

      if (acceptorPrefsList.isEmpty) {
        print('[MAGNIFYING][DEBUG] ❌ No preferences found for acceptor UUID: ${widget.acceptorUserId}');
        _navigateToBlendSuccess(0);
        return;
      }

      final requesterPrefs = requesterPrefsList.first;
      final acceptorPrefs = acceptorPrefsList.first;

      // Extract selected artists and genres - ensure lists of strings
      final List<String> requesterArtists = List<String>.from(requesterPrefs['selectedArtists'] ?? []);
      final List<String> requesterGenres = List<String>.from(requesterPrefs['selectedGenres'] ?? []);
      final List<String> acceptorArtists = List<String>.from(acceptorPrefs['selectedArtists'] ?? []);
      final List<String> acceptorGenres = List<String>.from(acceptorPrefs['selectedGenres'] ?? []);

      print('[MAGNIFYING][DEBUG] 🎵 Requester Artists: ${requesterArtists.length} items');
      print('[MAGNIFYING][DEBUG] 🎵 Requester Genres: ${requesterGenres.length} items');
      print('[MAGNIFYING][DEBUG] 🎵 Acceptor Artists: ${acceptorArtists.length} items');
      print('[MAGNIFYING][DEBUG] 🎵 Acceptor Genres: ${acceptorGenres.length} items');

      // Calculate weighted match percentage: 60% artists + 40% genres
      final artistMatchScore = _calculateMatch(requesterArtists, acceptorArtists);
      final genreMatchScore = _calculateMatch(requesterGenres, acceptorGenres);
      final totalMatchScore = (artistMatchScore * 0.6) + (genreMatchScore * 0.4);

      print('[MAGNIFYING][DEBUG] 📊 Artist Match Score: ${artistMatchScore.toStringAsFixed(1)}%');
      print('[MAGNIFYING][DEBUG] 📊 Genre Match Score: ${genreMatchScore.toStringAsFixed(1)}%');
      print('[MAGNIFYING][DEBUG] 📊 Total Match Score: ${totalMatchScore.toStringAsFixed(1)}%');

      setState(() {
        _matchPercentage = totalMatchScore;
      });

      // Wait for 5 seconds displaying the match score, then navigate
      Future.delayed(const Duration(seconds: 5), () {
        _navigateToBlendSuccess(totalMatchScore);
      });
    } catch (e) {
      print('[MAGNIFYING][ERROR] ❌ Error calculating match: $e');
      _navigateToBlendSuccess(0);
    }
  }

  /// Computes the percentage of items that match between two lists
  /// Returns value 0 to 100
  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty || list2.isEmpty) return 0.0;
    
    final set1 = list1.map((item) => item.toLowerCase().trim()).toSet();
    final set2 = list2.map((item) => item.toLowerCase().trim()).toSet();
    
    final commonItemsCount = set1.intersection(set2).length;
    final maxLength = max(list1.length, list2.length);
    
    final matchPercentage = (commonItemsCount / maxLength) * 100;
    
    print('[MAGNIFYING][DEBUG] 🔍 Match calculation:');
    print('[MAGNIFYING][DEBUG] 📊 Common items: $commonItemsCount');
    print('[MAGNIFYING][DEBUG] 📊 Max length: $maxLength');
    print('[MAGNIFYING][DEBUG] 📊 Match percentage: ${matchPercentage.toStringAsFixed(1)}%');
    
    return matchPercentage;
  }

  /// Navigates to the success screen, passing the match score and user info
  void _navigateToBlendSuccess(double matchScore) {
    print('[MAGNIFYING][DEBUG] 🚀 Navigating to BlendSuccessScreen with:');
    print('[MAGNIFYING][DEBUG] 📊 Match Score: ${matchScore.toStringAsFixed(1)}%');
    print('[MAGNIFYING][DEBUG] 👤 Sender Username: ${widget.senderUsername}');
    print('[MAGNIFYING][DEBUG] 👤 Requester UUID: ${widget.requesterUserId}');
    print('[MAGNIFYING][DEBUG] 👤 Acceptor UUID: ${widget.acceptorUserId}');

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BlendSuccessScreen(
          senderUsername: widget.senderUsername,
          requesterUserId: widget.requesterUserId,  // Pass requester UUID
          acceptorUserId: widget.acceptorUserId,    // Pass acceptor UUID
          matchScore: matchScore,                   // Pass the calculated match score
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
    } else if (_matchPercentage > 0) {
      connectionMessage = "You might have different tastes";
    } else {
      connectionMessage = "Analyzing your music compatibility...";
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
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Column(
                  children: [
                    Text(
                      "Match Score: ${_matchPercentage.toStringAsFixed(0)}%",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE817BB),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Connecting with ${widget.senderUsername}...",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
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
