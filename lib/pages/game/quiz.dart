import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;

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
  int? playerRank;
  int timer = 120;

  // Audio players
  final AudioPlayer backgroundMusicPlayer = AudioPlayer();
  final AudioPlayer correctSoundPlayer = AudioPlayer();
  final AudioPlayer wrongSoundPlayer = AudioPlayer();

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
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('leaderboard')
          .orderBy('score', descending: true)
          .limit(3)
          .get();

      setState(() {
        leaderboard = snapshot.docs
            .map((doc) => {
                  'username': doc['username'],
                  'score': doc['score'],
                })
            .toList();
      });
    } catch (e) {
      print('Error fetching leaderboard: $e');
    }
  }

  void _handleStartQuiz() {
    if (playerName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name!')),
      );
      return;
    }
    setState(() {
      quizStarted = true;
    });
    _startTimer();
    // Start background music
    // TODO: Implement background music
  }

  void _startTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;

      setState(() {
        if (timer > 0) {
          timer--;
        } else {
          _endGame();
        }
      });
      return timer > 0;
    });
  }

  // GAME OVER DIALOG BOX
  void _endGame() async {
  // Save score and show game over dialog
  await _saveScore();
  if (!mounted) return;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.celebration_rounded, color: Colors.purple, size: 50),
            const SizedBox(height: 12),
            const Text(
              'Game Over!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.purple,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your final score: $score',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // Return to previous screen
              },
              child: const Text('OK', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    ),
  );
}


  Future<void> _saveScore() async {
    try {
      await FirebaseFirestore.instance.collection('leaderboard').add({
        'username': playerName,
        'score': score,
        'timestamp': FieldValue.serverTimestamp(),
      });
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

                  // Enhanced Name Input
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
                    child: TextField(
                      onChanged: (value) => setState(() => playerName = value),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        hintText: 'Enter your name',
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                        ),
                        border: InputBorder.none,
                        prefixIcon: Icon(
                          Icons.person,
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),
                    ),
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
      backgroundColor: const Color(0xFF140A20),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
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
              const Spacer(),
              _buildSubmitButton(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // HEADER
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Time Left: ${timer ~/ 60}:${(timer % 60).toString().padLeft(2, '0')}',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        Text(
          'Lives: $lives',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        Text(
          'Score: $score',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
      ],
    );
  }

  // QUESTION
  Widget _buildQuestion(Map<String, dynamic> question) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple, Colors.purpleAccent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              question['question'],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                height: 1.4,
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
                    : LinearGradient(
                        colors: index.isEven
                            ? [Color(0xFF7B5CA8), Color(0xFF5E3C8C)]
                            : [Color(0xFF3D2363), Color(0xFF24123E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              if (isSelected && !showResult)
                BoxShadow(
                  color: const Color(0xFF7B5CA8).withOpacity(0.6),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
            ],
            border: isSelected && !showResult
                ? Border.all(color: const Color(0xFF7B5CA8), width: 2)
                : null,
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                color: isSelected && !showResult
                    ? const Color(0xFF7B5CA8)
                    : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: (selected != null && !submitted) ? _handleSubmit : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.purple,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        minimumSize: const Size(200, 50),
      ),
      child: const Text('Submit', style: TextStyle(fontSize: 18)),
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
        setState(() => lives--);
      }

      await Future.delayed(const Duration(seconds: 2));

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

  @override
  void dispose() {
    backgroundMusicPlayer.dispose();
    correctSoundPlayer.dispose();
    wrongSoundPlayer.dispose();
    super.dispose();
  }
}
