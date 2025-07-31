import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/blend/blend_playlist_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class BlendSuccessScreen extends StatefulWidget {
  final String senderUsername;
  final String requesterUserId;
  final String acceptorUserId;
  final double matchScore;
  final bool isLinkBasedBlend;  // NEW PARAMETER

  BlendSuccessScreen({
    super.key,
    required this.senderUsername,
    required this.requesterUserId,
    required this.acceptorUserId,
    required this.matchScore,
    this.isLinkBasedBlend = false,  // Default to proximity-based
  });

  @override
  State<BlendSuccessScreen> createState() => _BlendSuccessScreenState();
}

class _BlendSuccessScreenState extends State<BlendSuccessScreen> {
  double _matchPercentage = 0.0;
  String _commonArtist = "Chaleya";
  String _requesterDisplayName = '';
  String _acceptorDisplayName = '';
  List<String> _commonArtists = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    print('[BLEND_SUCCESS][DEBUG] 🚀 Initializing BlendSuccessScreen with:');
    print('[BLEND_SUCCESS][DEBUG] 👤 Sender Username: ${widget.senderUsername}');
    print('[BLEND_SUCCESS][DEBUG] 👤 Requester UUID: ${widget.requesterUserId}');
    print('[BLEND_SUCCESS][DEBUG] 👤 Acceptor UUID: ${widget.acceptorUserId}');
    print('[BLEND_SUCCESS][DEBUG] 📊 Match Score: ${widget.matchScore.toStringAsFixed(1)}%');
    
    _matchPercentage = widget.matchScore; // Use pre-calculated match score
    _loadAndCompute();
  }

  Future<void> _loadAndCompute() async {
    final cosmos = CosmosRestService();

    try {
      print('[BLEND_SUCCESS][DEBUG] 🔄 Loading user data and computing common interests...');

      // Fetch user documents for both users using their UUIDs
      final requesterUsersList = await cosmos.find('users', {'id': widget.requesterUserId});
      final acceptorUsersList = await cosmos.find('users', {'id': widget.acceptorUserId});

      // Set display names
      if (requesterUsersList.isNotEmpty) {
        final requesterDoc = requesterUsersList.first;
        _requesterDisplayName = requesterDoc['username'] ?? 
                               requesterDoc['name'] ?? 
                               widget.senderUsername;
      } else {
        _requesterDisplayName = widget.senderUsername;
      }

      if (acceptorUsersList.isNotEmpty) {
        final acceptorDoc = acceptorUsersList.first;
        _acceptorDisplayName = acceptorDoc['username'] ?? 
                              acceptorDoc['name'] ?? 
                              "User";
      } else {
        // Fallback to Firebase Auth display name
        _acceptorDisplayName = FirebaseAuth.instance.currentUser?.displayName ?? "User";
      }

      print('[BLEND_SUCCESS][DEBUG] 👤 Requester Display Name: $_requesterDisplayName');
      print('[BLEND_SUCCESS][DEBUG] 👤 Acceptor Display Name: $_acceptorDisplayName');

      // Fetch preferences for both users using their UUIDs
      final requesterPrefsList = await cosmos.find('preferences', {'id': widget.requesterUserId});
      final acceptorPrefsList = await cosmos.find('preferences', {'id': widget.acceptorUserId});

      Map<String, dynamic>? requesterPrefs = requesterPrefsList.isNotEmpty ? requesterPrefsList.first : null;
      Map<String, dynamic>? acceptorPrefs = acceptorPrefsList.isNotEmpty ? acceptorPrefsList.first : null;

      print('[BLEND_SUCCESS][DEBUG] 📊 Requester preferences available: ${requesterPrefs != null}');
      print('[BLEND_SUCCESS][DEBUG] 📊 Acceptor preferences available: ${acceptorPrefs != null}');

      // Extract preferences
      final requesterArtists = List<String>.from(requesterPrefs?['selectedArtists'] ?? []);
      final requesterGenres = List<String>.from(requesterPrefs?['selectedGenres'] ?? []);
      final acceptorArtists = List<String>.from(acceptorPrefs?['selectedArtists'] ?? []);
      final acceptorGenres = List<String>.from(acceptorPrefs?['selectedGenres'] ?? []);

      print('[BLEND_SUCCESS][DEBUG] 🎵 Requester Artists: ${requesterArtists.length} items');
      print('[BLEND_SUCCESS][DEBUG] 🎵 Requester Genres: ${requesterGenres.length} items');
      print('[BLEND_SUCCESS][DEBUG] 🎵 Acceptor Artists: ${acceptorArtists.length} items');
      print('[BLEND_SUCCESS][DEBUG] 🎵 Acceptor Genres: ${acceptorGenres.length} items');

      // Find common artists
      _commonArtists = requesterArtists.toSet().intersection(acceptorArtists.toSet()).toList();
      print('[BLEND_SUCCESS][DEBUG] 🎵 Common Artists: ${_commonArtists.length} items: $_commonArtists');

      // Find common genres for additional context
      final commonGenres = requesterGenres.toSet().intersection(acceptorGenres.toSet()).toList();
      print('[BLEND_SUCCESS][DEBUG] 🎵 Common Genres: ${commonGenres.length} items: $commonGenres');

      // Determine the common artist to display
      _commonArtist = _commonArtists.isNotEmpty
          ? _commonArtists.first
          : (requesterArtists.isNotEmpty 
              ? requesterArtists.first 
              : (acceptorArtists.isNotEmpty 
                  ? acceptorArtists.first 
                  : "Chaleya"));

      print('[BLEND_SUCCESS][DEBUG] 🎵 Selected Common Artist: $_commonArtist');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Navigate to playlist screen after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            print('[BLEND_SUCCESS][DEBUG] 🚀 Navigating to BlendPlaylistScreen with:');
            print('[BLEND_SUCCESS][DEBUG] 👤 User 1: $_requesterDisplayName');
            print('[BLEND_SUCCESS][DEBUG] 👤 User 2: $_acceptorDisplayName');
            print('[BLEND_SUCCESS][DEBUG] 🎵 Common Artists: $_commonArtists');

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => BlendPlaylistScreen(
                  user1: _requesterDisplayName,
                  user2: _acceptorDisplayName,
                  commonArtists: _commonArtists,
                  requesterUserId: widget.requesterUserId,    // Pass UUIDs if needed
                  acceptorUserId: widget.acceptorUserId,      // Pass UUIDs if needed
                  matchScore: _matchPercentage,               // Pass match score
                ),
              ),
            );
          }
        });
      }
    } catch (e) {
      print('[BLEND_SUCCESS][ERROR] ❌ Error loading and computing data: $e');
      
      // Set fallback values
      _requesterDisplayName = widget.senderUsername;
      _acceptorDisplayName = FirebaseAuth.instance.currentUser?.displayName ?? "User";
      _commonArtist = "Chaleya";
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Still navigate after delay even with error
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => BlendPlaylistScreen(
                  user1: _requesterDisplayName,
                  user2: _acceptorDisplayName,
                  commonArtists: _commonArtists,
                  requesterUserId: widget.requesterUserId,
                  acceptorUserId: widget.acceptorUserId,
                  matchScore: _matchPercentage,
                ),
              ),
            );
          }
        });
      }
    }
  }

  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty || list2.isEmpty) return 0.0;
    
    final set1 = list1.map((item) => item.toLowerCase().trim()).toSet();
    final set2 = list2.map((item) => item.toLowerCase().trim()).toSet();
    
    final commonItems = set1.intersection(set2).length;
    final maxLength = list1.length > list2.length ? list1.length : list2.length;
    
    return (commonItems / maxLength) * 100;
  }

  String _getConnectionMessage() {
    if (_matchPercentage > 85) {
      return "Perfect Musical Harmony!";
    } else if (_matchPercentage >= 70) {
      return "Great Musical Connection!";
    } else if (_matchPercentage >= 45) {
      return "Interesting Musical Mix!";
    } else {
      return "Diverse Musical Tastes!";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF362551),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  SizedBox(height: 16),
                  Text(
                    "Creating your blend...",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "$_requesterDisplayName + $_acceptorDisplayName",
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "${_matchPercentage.toStringAsFixed(0)}% Taste Match",
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getConnectionMessage(),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontStyle: FontStyle.italic,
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
                      _commonArtists.isNotEmpty
                          ? 'The Artist That Brings You Two Together: "$_commonArtist"'
                          : 'Discovering new music together with "$_commonArtist"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (_commonArtists.length > 1) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 50),
                      child: Text(
                        "Plus ${_commonArtists.length - 1} more artists in common!",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
