import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;
import 'dart:async';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

// Move these outside the class as constants
const String _clientId = '1142f6290bb141c0bb9929837a9774fa';
const String _clientSecret = '3108a99ad584469594b89b1420842e2d';
const String _playlistId = '7sTkp2X5Aq84v9w9UtfkaF';

class _QuizScreenState extends State<QuizScreen> {
  // Quiz state
  List<Map<String, dynamic>> questions = [];
  int currentQuestionIndex = 0;
  int? selected;
  bool? isCorrect;
  bool submitted = false;
  List<Map<String, dynamic>> leaderboard = [];
  String playerName = "";
  bool quizStarted = false;
  int score = 0;
  int lives = 3;
  int previousLives = 3; // Add this to track previous lives
  int? playerRank;
  int timer = 120;
  bool _gameEnded = false;
  Timer? _quizTimer;

  // Audio players
  final AudioPlayer backgroundMusicPlayer = AudioPlayer();
  final AudioPlayer correctSoundPlayer = AudioPlayer();
  final AudioPlayer wrongSoundPlayer = AudioPlayer();
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _fetchSpotifyData();
    _fetchLeaderboard();
  }

  Future<String> _getSpotifyToken() async {
    final response = await http.post(
      Uri.parse('https://accounts.spotify.com/api/token'),
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Authorization':
            'Basic ${base64.encode(utf8.encode('${_clientId}:${_clientSecret}'))}',
      },
      body: {
        'grant_type': 'client_credentials',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body)['access_token'];
    } else {
      throw Exception('Failed to get Spotify token');
    }
  }

  Future<List<dynamic>> _fetchSpotifyData() async {
    try {
      final token = await _getSpotifyToken();
      final response = await http.get(
        Uri.parse('https://api.spotify.com/v1/playlists/$_playlistId/tracks'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final tracks = data['items'];
        questions = _generateQuizQuestions(tracks);
        setState(() {});
        return tracks;
      } else {
        throw Exception('Failed to fetch Spotify data');
      }
    } catch (e) {
      print('Error fetching Spotify data: $e');
      return [];
    }
  }

  List<Map<String, dynamic>> _generateQuizQuestions(List<dynamic> spotifyData) {
    final allArtists = spotifyData
        .where((item) => item['track'] != null)
        .expand((item) => item['track']['artists'])
        .map((artist) => artist['name'].toString())
        .toSet()
        .toList();

    final questions =
        spotifyData.where((item) => item['track'] != null).map((item) {
      final track = item['track'];
      final trackName = track['name'] ?? 'Unknown Track';
      final correctArtists =
          track['artists'].map((artist) => artist['name'].toString()).toList();
      final releaseDate =
          track['album']['release_date'].toString().split('-')[0];

      final incorrectArtists = allArtists
          .where((artist) => !correctArtists.contains(artist))
          .toList()
        ..shuffle();

      final options = [
        {
          'question': 'Who is the artist of the song "$trackName"?',
          'options': <String>[
            ...correctArtists.take(1),
            ...incorrectArtists.take(3)
          ]..shuffle(),
          'correctAnswerIndex': null,
        },
        {
          'question': 'Which genre does the song "$trackName" belong to?',
          'options': ['Jazz', 'Pop', 'Rock', 'Hip-hop']..shuffle(),
          'correctAnswerIndex': null,
        },
        {
          'question': 'What year was the song "$trackName" released?',
          'options': [
            releaseDate,
            '2015',
            '2018',
            '2020',
          ]..shuffle(),
          'correctAnswerIndex': null,
        },
      ];

      final selectedQuestion =
          options[DateTime.now().millisecondsSinceEpoch % options.length];
      final questionText = selectedQuestion['question'] as String?;
      final questionOptions = selectedQuestion['options'] as List<String>?;

      selectedQuestion['correctAnswerIndex'] = questionOptions?.indexOf(
            questionText != null && questionText.contains('artist')
                ? correctArtists[0]
                : questionText != null && questionText.contains('year')
                    ? releaseDate
                    : 'Jazz',
          ) ??
          0;

      return selectedQuestion;
    }).toList();

    return questions..shuffle();
  }

  Future<void> _fetchLeaderboard() async {
    try {
      final leaderboardDocs = await _cosmosService.find('leaderboard', {});
      leaderboardDocs
          .sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
      final limited = leaderboardDocs.take(3).toList();
      setState(() {
        leaderboard = limited
            .map((doc) => {
                  'username': doc['username'] ?? doc['id'] ?? 'Anonymous',
                  'score': doc['score'],
                })
            .toList();
      });
    } catch (e) {
      print('Error fetching leaderboard: $e');
    }
  }

  void _handleStartQuiz() {
  setState(() {
    quizStarted = true;
    previousLives = 3; // Initialize previousLives when quiz starts
  });
  _startTimer();
  // Start background music
  // TODO: Implement background music
}

  void _startTimer() {
    _quizTimer?.cancel(); // Cancel any previous timer
    _quizTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (this.timer > 0) {
          this.timer--;
        } else {
          timer.cancel();
          print('Timer reached zero, calling _endGame()');
          _endGame();
        }
      });
    });
  }

  // GAME OVER DIALOG BOX
  void _endGame() async {
    if (_gameEnded) return; // Prevent multiple dialogs
    _gameEnded = true;
    print('END GAME CALLED');
    await _saveScore();
    if (!mounted) return;
    _showLeaderboardPopupAndGameOver();
  }

  Future<void> _saveScore() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final uid = user.uid;
    final displayName = user.displayName ?? 'Anonymous';

    print('[QUIZ][DEBUG] Attempting to save score for UID: $uid');
    print('[QUIZ][DEBUG] Partition key: ["$uid"]');

    // Try to find an existing leaderboard entry for this user
    final existing = await _cosmosService.findOne(
  'leaderboard',
  uid,
  extraHeaders: {'x-ms-documentdb-partitionkey': '["$uid"]'},
);
    print('[QUIZ][DEBUG] Existing leaderboard entry for UID $uid: $existing');

    final scoreDoc = {
      'id': uid,
      'username': displayName,
      'score': score,
      'timestamp': DateTime.now().toIso8601String(),
    };
    if (existing != null && existing['code'] != 'NotFound') {
      // Update existing score (PATCH/PUT)
      print('[QUIZ][DEBUG] Updating leaderboard entry for UID $uid with: $scoreDoc');
      await _cosmosService.updateOne(
        'leaderboard',
        uid,
        scoreDoc, // send full doc including id and username
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$uid"]'},
      );
    } else {
      // Insert new score
      print('[QUIZ][DEBUG] Inserting new leaderboard entry for UID $uid: $scoreDoc');
      await _cosmosService.insertOne(
        'leaderboard',
        scoreDoc,
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$uid"]'},
      );
    }
    await _fetchLeaderboard();
  } catch (e) {
    print('Error saving score: $e');
  }
}



  @override
  Widget build(BuildContext context) {
    if (!quizStarted) {
      return _buildStartScreen();
    }
    return _buildQuizScreen();
  }

  Widget _buildStartScreen() {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFF140A20),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Animated Title
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 800),
                    tween: Tween(begin: 0, end: 1),
                    builder: (context, opacity, child) => Opacity(
                      opacity: opacity,
                      child: Transform.translate(
                        offset: Offset(0, 20 * (1 - opacity)),
                        child: child,
                      ),
                    ),
                    child: Text(
                      'Music Quiz Challenge',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(
                            blurRadius: 10.0,
                            color: Colors.purple.withOpacity(0.5),
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Show the user's display name if available
                  Builder(
                    builder: (context) {
                      final user = FirebaseAuth.instance.currentUser;
                      final displayName = user?.displayName ?? 'Welcome!';
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        child: Text(
                          'Hello, $displayName',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 30),

                  // Animated Start Button
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.purple,
                          Colors.purple.shade700,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        )
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _handleStartQuiz,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 50,
                          vertical: 16,
                        ),
                      ),
                      child: const Text(
                        'Start Quiz',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Enhanced Leaderboard
                  _buildLeaderboard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // QUESTION PART
  Widget _buildQuizScreen() {
    if (questions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final question = questions[currentQuestionIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF181029),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            // Hearts row at the very top, centered with Quit button at right
            Stack(
              children: [
                // Centered hearts
                Align(
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(3, (i) {
                      final isLost = i >= lives;
                      return Row(
                        children: [
                          AnimatedScale(
                            scale: (isLost &&
                                    i == lives &&
                                    previousLives > lives &&
                                    isCorrect == false &&
                                    submitted)
                                ? 1.4
                                : 1.0,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.elasticOut,
                            child: Icon(
                              isLost ? Icons.favorite_border : Icons.favorite,
                              color: isLost ? Colors.white : Colors.redAccent,
                              size: 40,
                            ),
                          ),
                          if (i < 2) const SizedBox(width: 8),
                        ],
                      );
                    }),
                  ),
                ),
                // Quit button at the right end
                Positioned(
                  right: 8,
                  top: 0,
                  child: ElevatedButton(
                    onPressed: () => _endGame(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      elevation: 0,
                    ),
                    child: const Text('Quit',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
              clipBehavior: Clip.none,
            ),
            const SizedBox(height: 4),
            // All other content below
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Centered Quiz heading and question number
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'Quiz',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'QUESTION ${currentQuestionIndex + 1} OF ${questions.length}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _buildQuestion(question),
                    const SizedBox(height: 20),
                    ...List.generate(
                      question['options'].length,
                      (index) => _buildOptionButton(
                        question['options'][index],
                        index,
                        question['correctAnswerIndex'],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSubmitButton(),
                    // Removed Spacer and extra SizedBox
                    // const Spacer(),
                    // const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // HEADER
  Widget _buildHeader() {
    return Column(
      children: [
        // Timer, score, and Quit button row
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Timer with icon and purple background
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Color(0xFF3D2363),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Image.asset(
                    'lib/assets/timer.png',
                    width: 20,
                    height: 20,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${(timer ~/ 60).toString().padLeft(2, '0')} min ${(timer % 60).toString().padLeft(2, '0')} sec',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            // Score - commented out
            // Text(
            //   'Score: $score',
            //   style: const TextStyle(color: Colors.white, fontSize: 18),
            // ),
          ],
        ),
      ],
    );
  }

  // QUESTION
  Widget _buildQuestion(Map<String, dynamic> question) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      // No decoration, just padding and text
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Question text
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              question['question'],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                height: 1.4,
                fontFamily: 'Poppins',
              ),
              textAlign: TextAlign.start,
            ),
          ),
          // Hint button at bottom right
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: () {
                // TODO: Add hint functionality
              },
              child: Image.asset(
                'lib/assets/hint.png',
                width: 32,
                height: 32,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // OPTIONS
  Widget _buildOptionButton(String text, int index, int? correctIndex) {
    final bool isSelected = selected == index;
    final bool showResult = submitted && isSelected;
    final bool isCorrect = correctIndex != null && index == correctIndex;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: submitted ? null : () => setState(() => selected = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          decoration: BoxDecoration(
            gradient: showResult
                ? LinearGradient(
                    colors: isCorrect
                        ? [Colors.green.shade700, Colors.greenAccent.shade400]
                        : [Colors.red.shade700, Colors.redAccent.shade400],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : isSelected
                    ? const LinearGradient(
                        colors: [Colors.white, Colors.white],
                      )
                    : const LinearGradient(
                        colors: [Color(0xFF9A51D7), Color(0xFF9A51D7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              if (isSelected && !showResult)
                BoxShadow(
                  color: const Color(0xFF9A51D7).withOpacity(0.6),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
            ],
            border: isSelected && !showResult
                ? Border.all(color: const Color(0xFF9A51D7), width: 2)
                : null,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              style: TextStyle(
                color: isSelected && !showResult
                    ? const Color(0xFF9A51D7)
                    : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF2196F3),
            Color(0xFF1976D2),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Color(0xFF2196F3).withOpacity(0.8),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF2196F3).withOpacity(0.4),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0xFF2196F3).withOpacity(0.3),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: (selected != null && !submitted) ? _handleSubmit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          minimumSize: const Size(140, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text('Submit',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildLeaderboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Top Players',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                blurRadius: 10.0,
                color: Colors.purple.withOpacity(0.5),
                offset: const Offset(0, 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF3D2363),
                const Color(0xFF7B5CA8).withOpacity(0.7)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Column(
            children: leaderboard.asMap().entries.map((entry) {
              final index = entry.key;
              final player = entry.value;
              return Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade300.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '#${index + 1}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        player['username'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '${player['score']}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _handleSubmit() async {
    if (selected != null) {
      final question = questions[currentQuestionIndex];
      final isAnswerCorrect = selected == question['correctAnswerIndex'];

      setState(() {
        isCorrect = isAnswerCorrect;
        submitted = true;
      });

      if (isAnswerCorrect) {
        try {
          await correctSoundPlayer.play(AssetSource('correct.mp3'));
        } catch (e) {
          print('Error playing correct sound: $e');
        }
        final bonus = math.max(0, 10 - ((120 - timer) ~/ 10));
        setState(() => score += 10 + bonus);
      } else {
        try {
          await wrongSoundPlayer.play(AssetSource('wrong.mp3'));
        } catch (e) {
          print('Error playing wrong sound: $e');
        }
        setState(() {
          previousLives = lives; // Store previous lives before decrementing
          lives--;
        });
      }

      await Future.delayed(const Duration(seconds: 1));

      if (lives <= 0 || currentQuestionIndex >= questions.length - 1) {
        _endGame();
      } else {
        setState(() {
          currentQuestionIndex++;
          selected = null;
          isCorrect = null;
          submitted = false;
        });
      }
    }
  }

  Future<void> _showLeaderboardPopupAndGameOver() async {
    final leaderboardDocs = await _cosmosService.find('leaderboard', {});
    leaderboardDocs
        .sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
    final entries = leaderboardDocs
        .map((doc) => {
              'username': doc['username'],
              'score': doc['score'],
            })
        .toList();
    int userIndex = entries
        .indexWhere((e) => e['username'] == playerName && e['score'] == score);
    if (userIndex == -1) {
      userIndex = entries.indexWhere((e) => e['username'] == playerName);
    }
    int start = (userIndex <= 3) ? 0 : userIndex - 3;
    int end =
        (userIndex >= entries.length - 3) ? entries.length : userIndex + 4;
    final displayEntries = entries.sublist(start, end);
    List<Color> trophyColors = [
      Color(0xFFFFD700),
      Color(0xFFC0C0C0),
      Color(0xFFCD7F32)
    ];
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2D1856), Color(0xFF3D2363)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Color(0xFF7B5CA8), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF1A1134).withOpacity(0.5),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Leaderboard',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                            color: Color(0xFF9A51D7).withOpacity(0.5),
                            blurRadius: 8)
                      ])),
              const SizedBox(height: 18),
              ...displayEntries.asMap().entries.map((entry) {
                int rank = (start + entry.key + 1).toInt();
                bool isUser = (rank - 1) == userIndex;
                Color? rowColor;
                if (rank <= 3) rowColor = trophyColors[rank - 1];
                String medal = '';
                if (isUser && rank == 1)
                  medal = '🥇 ';
                else if (isUser && rank == 2)
                  medal = '🥈 ';
                else if (isUser && rank == 3) medal = '🥉 ';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Container(
                    decoration: isUser
                        ? BoxDecoration(
                            color: Color(0xFF9A51D7).withOpacity(0.8),
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFF9A51D7).withOpacity(0.5),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ],
                          )
                        : null,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      children: [
                        Text('$rank.',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: rowColor ??
                                    (isUser ? Colors.white : Color(0xFFE0E0E0)),
                                fontSize: 16)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isUser
                                ? '$medal$playerName'
                                : entry.value['username'],
                            style: TextStyle(
                              fontWeight:
                                  isUser ? FontWeight.bold : FontWeight.normal,
                              color: isUser
                                  ? Colors.white
                                  : (rowColor ?? Color(0xFFE0E0E0)),
                              fontSize: isUser ? 18 : 16,
                              letterSpacing: isUser ? 0.5 : 0,
                            ),
                          ),
                        ),
                        Text(
                          '${entry.value['score']}',
                          style: TextStyle(
                            fontWeight:
                                isUser ? FontWeight.bold : FontWeight.normal,
                            color:
                                isUser ? Color(0xFF80D8FF) : Color(0xFF80D8FF),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
              const SizedBox(height: 18),
              Divider(color: Colors.white24, thickness: 1),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF3D2363),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Color(0xFF7B5CA8), width: 1),
                    ),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Continue',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.normal)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    _showGameOverDialog();
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2D1856), Color(0xFF3D2363)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Color(0xFF7B5CA8), width: 1.5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.celebration_rounded,
                  color: Colors.purple, size: 50),
              const SizedBox(height: 12),
              const Text(
                'Game Over!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [Shadow(color: Color(0xFF9A51D7), blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your final score: $score',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF3D2363),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Color(0xFF7B5CA8), width: 1),
                    ),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop(); // Close dialog
                    Navigator.of(context)
                        .pop(); // Return to previous screen (game selection)
                  },
                  child: const Text('OK',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.normal)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _quizTimer?.cancel();
    backgroundMusicPlayer.dispose();
    correctSoundPlayer.dispose();
    wrongSoundPlayer.dispose();
    super.dispose();
  }
}
