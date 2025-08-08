import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'buzz_vote_thankyou.dart';
import 'buzz_winner_screen.dart';
import 'dart:async'; // Added for Timer

class BuzzVoteScreen extends StatefulWidget {
  final String battleId;
  final List<String> participants;
  final String roomId;

  const BuzzVoteScreen({
    Key? key,
    required this.battleId,
    required this.participants,
    required this.roomId,
  }) : super(key: key);

  @override
  State<BuzzVoteScreen> createState() => _BuzzVoteScreenState();
}

class _BuzzVoteScreenState extends State<BuzzVoteScreen> {
  int? selectedIdx;
  bool isSubmitting = false;
  String? errorMsg;
  List<Map<String, dynamic>> artists = [];
  bool isLoading = true;
  bool hasVoted = false;
  String? votedArtistId;
  late Timer _votingTimer;
  int _timeLeft = 10; // 10 seconds voting time

  // Static timer to ensure it persists even if user navigates away
  static Timer? _globalVotingTimer;
  static bool _winnerShown = false;

  // Cosmos DB configuration
  static const String _cosmosDbEndpoint = 'https://websonixsql.documents.azure.com:443';
  static const String _cosmosDbKey = 'hlMWFzqZu6mnm7caII4YtXfTNzAd5L9aaILkw5ijatyYykG5Tnmc2uRlqgsQKHyq8a3CrWGk8imeACDbSV0ppQ=='; // Replace with actual key

  @override
  void initState() {
    super.initState();
    debugPrint('BuzzVoteScreen initialized with ${widget.participants.length} participants: ${widget.participants}');
    _fetchArtists();
    _checkIfVoted();
    // Start voting timer immediately when screen opens
    _startVotingTimer();
  }

  void _startVotingTimer() {
    debugPrint('Starting voting timer with $_timeLeft seconds');

    // Cancel any existing global timer
    _globalVotingTimer?.cancel();
    _winnerShown = false;

    // Start global timer that persists even if user navigates away
    _globalVotingTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      debugPrint('Global timer tick: $_timeLeft seconds remaining');
      if (_timeLeft > 0) {
        _timeLeft--;
        if (mounted) {
          setState(() {});
        }
      } else {
        debugPrint('Global timer finished - showing winner screen');
        t.cancel();
        _globalVotingTimer = null;
        // Show winner screen globally regardless of current screen
        if (!_winnerShown) {
          _winnerShown = true;
          _showWinnerScreenGlobally();
        }
      }
    });

    // Also start local timer for UI updates
    _votingTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        t.cancel();
      }
    });
  }

  void _showWinnerScreenGlobally() {
    debugPrint('_showWinnerScreenGlobally called');
    // This will show the winner screen even if user navigated away
    _fetchVotesAndShowWinner();
  }

  // Global method to show winner screen from anywhere
  static void showWinnerScreenGlobally(BuildContext context, Map<String, dynamic> winnerData) {
    debugPrint('showWinnerScreenGlobally called with data: $winnerData');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => BuzzWinnerScreen(winnerData: winnerData),
        ),
            (route) => false,
      );
    });
  }

  void _navigateToResults() {
    // Fetch votes and show winner screen
    _fetchVotesAndShowWinner();
  }

  Future<void> _fetchVotesAndShowWinner() async {
    debugPrint('_fetchVotesAndShowWinner called for battle: ${widget.battleId}');
    try {
      // Query the live room to get participants (votes)
      final queryBody = {
        'query': 'SELECT * FROM c WHERE c.id = @roomId',
        'parameters': [
          {'name': '@roomId', 'value': widget.roomId},
        ]
      };

      final response = await http.post(
        Uri.parse('$_cosmosDbEndpoint/dbs/musicAppDB/colls/live_rooms/docs'),
        headers: {
          'Content-Type': 'application/query+json',
          'Authorization': _generateCosmosAuthToken('POST', 'docs', 'dbs/musicAppDB/colls/live_rooms'),
          'x-ms-documentdb-isquery': 'true',
        },
        body: jsonEncode(queryBody),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final documents = data['Documents'] as List;

        if (documents.isNotEmpty) {
          final roomData = documents.first;
          final participants = roomData['participants'] as List? ?? [];

          debugPrint('Found ${participants.length} participants in room');

          // Calculate vote counts for each artist based on participants
          Map<String, int> voteCounts = {};
          for (final participant in participants) {
            final userId = participant['userId'];
            // Count each participant as a vote for their respective artist
            voteCounts[userId] = (voteCounts[userId] ?? 0) + 1;
          }

          // Find the winner
          String? winnerId;
          int maxVotes = 0;
          for (final entry in voteCounts.entries) {
            if (entry.value > maxVotes) {
              maxVotes = entry.value;
              winnerId = entry.key;
            }
          }

          // Find winner data from artists list
          Map<String, dynamic>? winnerData;
          if (winnerId != null) {
            winnerData = artists.firstWhere(
                  (artist) => artist['id'] == winnerId,
              orElse: () => {
                'id': winnerId,
                'name': 'Winner',
                'profilePicture': '',
                'bio': '',
              },
            );
            winnerData['votes'] = maxVotes;
          } else {
            // If no votes, show first artist as winner
            winnerData = artists.isNotEmpty ? artists.first : {
              'id': 'no_winner',
              'name': 'No Winner',
              'profilePicture': '',
              'bio': '',
              'votes': 0,
            };
          }

          // Navigate to winner screen globally - ensure it shows even if user navigated away
          debugPrint('Attempting to navigate to winner screen with data: $winnerData');
          if (mounted) {
            debugPrint('Widget is mounted, proceeding with navigation');
            // Use a more robust navigation approach
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                debugPrint('Post frame callback - navigating to winner screen');
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) => BuzzWinnerScreen(winnerData: winnerData!),
                  ),
                      (route) => false, // Remove all previous routes
                );
              } else {
                debugPrint('Widget not mounted in post frame callback');
              }
            });
          } else {
            debugPrint('Widget not mounted, cannot navigate');
          }
        }
      } else {
        debugPrint('Failed to fetch votes: ${response.statusCode}');
        // Show default winner screen
        if (mounted && artists.isNotEmpty) {
          final defaultWinner = {
            ...artists.first,
            'votes': 0,
          };
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => BuzzWinnerScreen(winnerData: defaultWinner),
                ),
                    (route) => false, // Remove all previous routes
              );
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching votes for winner: $e');
      // Show default winner screen
      if (mounted && artists.isNotEmpty) {
        final defaultWinner = {
          ...artists.first,
          'votes': 0,
        };
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => BuzzWinnerScreen(winnerData: defaultWinner),
              ),
                  (route) => false, // Remove all previous routes
            );
          }
        });
      }
    }
  }

  Future<void> _checkIfVoted() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      // Query the live room to check if user has voted
      final queryBody = {
        'query': 'SELECT * FROM c WHERE c.id = @roomId',
        'parameters': [
          {'name': '@roomId', 'value': widget.roomId},
        ]
      };

      final response = await http.post(
        Uri.parse('$_cosmosDbEndpoint/dbs/musicAppDB/colls/live_rooms/docs'),
        headers: {
          'Content-Type': 'application/query+json',
          'Authorization': _generateCosmosAuthToken('POST', 'docs', 'dbs/musicAppDB/colls/live_rooms'),
          'x-ms-documentdb-isquery': 'true',
        },
        body: jsonEncode(queryBody),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final documents = data['Documents'] as List;

        if (documents.isNotEmpty) {
          final roomData = documents.first;
          final participants = roomData['participants'] as List? ?? [];

          // Check if user has already voted
          for (final participant in participants) {
            if (participant['voterId'] == userId && participant['role'] == 'voter') {
              setState(() {
                hasVoted = true;
                votedArtistId = participant['userId']; // This is the artist they voted for
              });
              // Redirect to thank you page
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BuzzVoteThankYou(artistId: votedArtistId!),
                  ),
                );
              });
              break;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking vote: $e');
    }
  }

  Future<void> _fetchArtists() async {
    setState(() { isLoading = true; });
    try {
      final List<Map<String, dynamic>> loaded = [];

      for (final participantId in widget.participants) {
        try {
          // Query users by ID
          final queryBody = {
            'query': 'SELECT * FROM c WHERE c.id = @userId',
            'parameters': [
              {'name': '@userId', 'value': participantId},
            ]
          };

          final response = await http.post(
            Uri.parse('$_cosmosDbEndpoint/dbs/musicAppDB/colls/users/docs'),
            headers: {
              'Content-Type': 'application/query+json',
              'Authorization': _generateCosmosAuthToken('POST', 'docs', 'dbs/musicAppDB/colls/users'),
              'x-ms-documentdb-isquery': 'true',
            },
            body: jsonEncode(queryBody),
          );

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            final users = data['Documents'] as List;

            if (users.isNotEmpty) {
              final userData = users.first;
              loaded.add({
                'id': participantId,
                'name': userData['stageName'] ?? userData['name'] ?? 'Artist',
                'profilePicture': userData['profilePicture'] ?? '',
                'bio': userData['bio'] ?? '',
              });
            } else {
              // Add placeholder if user not found
              loaded.add({
                'id': participantId,
                'name': 'Artist $participantId',
                'profilePicture': '',
                'bio': '',
              });
            }
          } else {
            debugPrint('Error fetching artist $participantId: Status ${response.statusCode}');
            // Add placeholder if request failed
            loaded.add({
              'id': participantId,
              'name': 'Artist $participantId',
              'profilePicture': '',
              'bio': '',
            });
          }
        } catch (e) {
          debugPrint('Error fetching artist $participantId: $e');
          // Add placeholder if user data not found
          loaded.add({
            'id': participantId,
            'name': 'Artist $participantId',
            'profilePicture': '',
            'bio': '',
          });
        }
      }

      // If no artists were loaded, create fallback artists
      if (loaded.isEmpty && widget.participants.isNotEmpty) {
        debugPrint('No artists loaded from DB, creating fallback artists');
        for (int i = 0; i < widget.participants.length; i++) {
          loaded.add({
            'id': widget.participants[i],
            'name': 'Artist ${i + 1}',
            'profilePicture': '',
            'bio': 'Battle participant',
          });
        }
      }

      setState(() {
        artists = loaded;
        isLoading = false;
      });

      debugPrint('Loaded ${artists.length} artists: ${artists.map((a) => a['name']).toList()}');
    } catch (e) {
      debugPrint('Error in _fetchArtists: $e');
      // Create fallback artists even if there's an error
      final List<Map<String, dynamic>> fallbackArtists = [];
      for (int i = 0; i < widget.participants.length; i++) {
        fallbackArtists.add({
          'id': widget.participants[i],
          'name': 'Artist ${i + 1}',
          'profilePicture': '',
          'bio': 'Battle participant',
        });
      }
      setState(() {
        artists = fallbackArtists;
        isLoading = false;
      });
    }
  }

  Future<void> _submitVote() async {
    if (selectedIdx == null) return;
    setState(() { isSubmitting = true; errorMsg = null; });

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception('Not logged in');

      final selectedArtist = artists[selectedIdx!];

      // Add vote as a participant to the live room
      final voteData = {
        'userId': selectedArtist['id'],
        'userName': selectedArtist['name'],
        'role': 'voter',
        'joinedAt': DateTime.now().toIso8601String(),
        'voterId': userId,
        'battleId': widget.battleId,
      };

      // Update the live room document to add this vote
      await http.patch(
        Uri.parse('$_cosmosDbEndpoint/dbs/musicAppDB/colls/live_rooms/docs/${Uri.encodeComponent(widget.roomId)}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': _generateCosmosAuthToken('PATCH', 'docs', 'dbs/musicAppDB/colls/live_rooms'),
          'x-ms-documentdb-partitionkey': '["${widget.roomId}"]',
        },
        body: jsonEncode({
          'participants': [voteData],
        }),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vote submitted for ${selectedArtist['name']}!')),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => BuzzVoteThankYou(artistId: selectedArtist['id']),
          ),
        );
      }
    } catch (e) {
      setState(() { errorMsg = 'Failed to submit vote: $e'; });
    } finally {
      setState(() { isSubmitting = false; });
    }
  }

  String _generateCosmosAuthToken(String verb, String resourceType, String resourceLink) {
    final masterKey = _cosmosDbKey;
    final baseUrl = _cosmosDbEndpoint;

    String utcString = HttpDate.format(DateTime.now().toUtc());
    String strippedurl = resourceLink.replaceAllMapped(RegExp(r'^https?://[^/]+/'), (match) {
      return '/';
    });

    List strippedparts = strippedurl.split('/');
    int truestrippedcount = strippedparts.length - 1;

    String? resourceId;
    String? resType;

    if (truestrippedcount % 2 != 0) {
      resType = strippedparts[truestrippedcount];
      if (truestrippedcount > 1) {
        int lastPart = strippedurl.lastIndexOf('/');
        resourceId = strippedurl.substring(1, lastPart);
      }
    } else {
      resType = strippedparts[truestrippedcount - 1];
      strippedurl = strippedurl.substring(1);
      resourceId = strippedurl;
    }

    String text = verb.toLowerCase() +
        '\n' +
        (resType ?? '').toLowerCase() +
        '\n' +
        (resourceId ?? '') +
        '\n' +
        utcString.toLowerCase() +
        '\n' +
        '' +
        '\n';

    var key = base64.decode(masterKey);
    var hmacSha256 = Hmac(sha256, key);
    List<int> utf8Text = utf8.encode(text);
    var hashSignature = hmacSha256.convert(utf8Text);
    String base64Bits = base64.encode(hashSignature.bytes);

    return Uri.encodeComponent('type=master&ver=1.0&sig=$base64Bits');
  }

  String _fmt(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _votingTimer.cancel();
    // Don't cancel global timer as it should persist
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF6C2EB7),
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    if (errorMsg != null) {
      return Scaffold(
        backgroundColor: const Color(0xFF6C2EB7),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                errorMsg!,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchArtists,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF3A1100),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              // Timer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Voting ends in ${_fmt(_timeLeft)} (Debug: $_timeLeft)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 20),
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
              const Text(
                'Choose your favorite artist',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: artists.length,
                  itemBuilder: (context, index) {
                    final artist = artists[index];
                    return GestureDetector(
                      onTap: () => setState(() => selectedIdx = index),
                      child: _voteOption(
                        artist['name'],
                        artist['profilePicture'],
                        selectedIdx == index,
                        artist['bio'],
                      ),
                    );
                  },
                ),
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
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'Submit Vote',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _voteOption(String name, String img, bool selected, String bio) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFC6F7) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? const Color(0xFFFF3EDB) : Colors.transparent,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundImage: img.isNotEmpty ? NetworkImage(img) : null,
              child: img.isEmpty ? const Icon(Icons.person, size: 40) : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  if (bio.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      bio,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black.withOpacity(0.7),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                color: Color(0xFFFF3EDB),
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
} 
