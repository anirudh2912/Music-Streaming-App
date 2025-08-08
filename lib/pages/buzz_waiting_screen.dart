import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'buzz_session_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class BuzzWaitingScreen extends StatefulWidget {
  final String matchedUserId;
  const BuzzWaitingScreen({Key? key, required this.matchedUserId}) : super(key: key);

  @override
  State<BuzzWaitingScreen> createState() => _BuzzWaitingScreenState();
}

class _BuzzWaitingScreenState extends State<BuzzWaitingScreen> {
  late String currentUserId;
  late String sessionId;
  bool _navigated = false;
  DateTime? _screenOpenedAt;
  String matchedUserName = '';
  final CosmosRestService _cosmosService = CosmosRestService();

  Timer? _sessionCheckTimer;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final ids = [currentUserId, widget.matchedUserId]..sort();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
  sessionId = 'session_${ids[0]}_${ids[1]}_$timestamp';
    _screenOpenedAt = DateTime.now();
    _fetchMatchedUserName();
    _initializeSession();
  }

Future<void> _initializeSession() async {
  try {
    await _createOrFindSession(); // Create session but don't join yet
    await _actuallyJoinSession(); // Now actually join when in waiting screen
    await _setActiveStatus(true);
    _startSessionCheck();
  } catch (e) {
    print('[BUZZ][ERROR] Error initializing session: $e');
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) _initializeSession();
  }
}

// First method: Create or find session (but don't join)
Future<void> _createOrFindSession() async {
  try {
    print('[BUZZ] Creating or finding session: $sessionId');
    
    final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
    
    if (sessionDocs.isEmpty) {
      print('[BUZZ] Creating new session with id: $sessionId');
      await _cosmosService.insertOne('buzz_sessions', {
        'id': sessionId,
        'users': [currentUserId, widget.matchedUserId],
        'joined': [], // ✅ Start with empty joined array
        'createdAt': DateTime.now().toIso8601String(),
        'lastUpdated': DateTime.now().toIso8601String(),
        'status': 'waiting',
      });
      print('[BUZZ] Successfully created new session');
    } else {
      print('[BUZZ] Session already exists');
    }
  } catch (e) {
    print('[BUZZ][ERROR] Error in _createOrFindSession: $e');
    rethrow;
  }
}

// Second method: Actually join the session (only when in waiting screen)
Future<void> _actuallyJoinSession() async {
  try {
    print('[BUZZ] Actually joining session: $sessionId (user now in waiting screen)');
    
    final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
    if (sessionDocs.isEmpty) {
      await _createOrFindSession();
      return;
    }

    final sessionDoc = sessionDocs.first;
    List<dynamic> joined = List<dynamic>.from(sessionDoc['joined'] ?? []);
    
    if (!joined.contains(currentUserId)) {
      joined.add(currentUserId);
      print('[BUZZ] ✅ Adding user $currentUserId to joined list (now actually in waiting screen)');
      
      await _cosmosService.updateOne(
        'buzz_sessions',
        sessionDoc['id'],
        {
          r'$set': {
            'joined': joined,
            'status': joined.length == 2 ? 'ready' : 'waiting',
            'lastUpdated': DateTime.now().toIso8601String(),
          }
        },
      );
      print('[BUZZ] Successfully updated session with joined user');
    }
  } catch (e) {
    print('[BUZZ][ERROR] Error in _actuallyJoinSession: $e');
    rethrow;
  }
}



void _startSessionCheck() {
  print('[BUZZ] Starting session check for session: $sessionId');
  _sessionCheckTimer?.cancel();
  _sessionCheckTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
    if (_navigated) {
      print('[BUZZ] Navigation already in progress, stopping timer');
      timer.cancel();
      return;
    }

    try {
      print('[BUZZ] Checking session status...');
      final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});

      if (sessionDocs.isEmpty) {
        print('[BUZZ] No session found with id: $sessionId, recreating...');
        await _initializeSession();
        return;
      }

      final sessionData = sessionDocs.first;
      print('[BUZZ] Session data: $sessionData');

      final joined = List<String>.from(sessionData['joined'] ?? []);
      print('[BUZZ] Joined users: $joined');

      // ✅ SIMPLIFIED: Only check if both users are joined (in waiting screen)
      if (joined.length == 2 && mounted && !_navigated) {
        print('[BUZZ] ✅ BOTH users are in waiting screen! Navigating to session...');
        _navigated = true;
        timer.cancel();

        // Update session status to active
        await _cosmosService.updateOne(
          'buzz_sessions',
          sessionData['id'],
          {
            r'$set': {
              'status': 'active',
              'lastUpdated': DateTime.now().toIso8601String(),
            },
          },
        );

        // Small delay to ensure UI updates
        await Future.delayed(const Duration(milliseconds: 100));

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => BuzzSessionScreen(sessionId: sessionId),
            ),
          );
        }
      } else {
        print('[BUZZ] Waiting for both users. Currently joined: ${joined.length}/2 users');
      }
    } catch (e) {
      print('[BUZZ][ERROR] Error checking session status: $e');
      if (e.toString().contains('not found') || e.toString().contains('404')) {
        print('[BUZZ] Session not found, attempting to reinitialize...');
        await _initializeSession();
      }
    }
  });
}



  Future<void> _fetchMatchedUserName() async {
    try {
      final userDocs = await _cosmosService.find('users', {'uid': widget.matchedUserId});
      if (userDocs.isNotEmpty) {
        setState(() {
          matchedUserName = userDocs.first['username'] ?? 'Unknown User';
        });
      }
    } catch (e) {
      print('Error fetching matched user name: $e');
      setState(() {
        matchedUserName = 'Unknown User';
      });
    }
  }

  @override
  void dispose() {
    _sessionCheckTimer?.cancel();
    _setActiveStatus(false);
    _setReadyForChat(false);
    super.dispose();
  }


Future<void> _setActiveStatus(bool isActive) async {
  try {
    print('[BUZZ] Setting active status to $isActive for user: $currentUserId');

    final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
    if (sessionDocs.isEmpty) {
      print('[BUZZ][WARNING] No session found to update active status');
      await _createOrFindSession(); // ✅ Use new method instead of _joinSession
      return;
    }
    final sessionDoc = sessionDocs.first;
    final updateKey = 'active.$currentUserId';
    print('[BUZZ] Updating session ${sessionDoc['id']} with $updateKey=$isActive');

    await _cosmosService.updateOne(
      'buzz_sessions',
      sessionDoc['id'],
      {r'$set': {updateKey: isActive}},
    );

    print('[BUZZ] Successfully updated active status');
  } catch (e) {
    print('[BUZZ][ERROR] Error updating active status: $e');
    
    if (e.toString().contains('not found') || e.toString().contains('404')) {
      print('[BUZZ] Session not found, attempting to recreate...');
      await _createOrFindSession(); // ✅ Use new method instead of _joinSession
      await Future.delayed(const Duration(seconds: 1));
      await _setActiveStatus(isActive);
    }
  }
}


Future<void> _setReadyForChat(bool isReady) async {
  try {
    print('[BUZZ] Setting readyForChat=$isReady for user: $currentUserId');

    final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
    if (sessionDocs.isEmpty) {
      print('[BUZZ][WARNING] No session found to update ready status');
      await _createOrFindSession(); // ✅ Use new method instead of _joinSession
      return;
    }
    final sessionDoc = sessionDocs.first;
    final updateKey = 'readyForChat.$currentUserId';
    print('[BUZZ] Updating session ${sessionDoc['id']} with $updateKey=$isReady');

    await _cosmosService.updateOne(
      'buzz_sessions',
      sessionDoc['id'],
      {r'$set': {updateKey: isReady}},
    );

    print('[BUZZ] Successfully updated ready status');
  } catch (e) {
    print('[BUZZ][ERROR] Error setting ready status: $e');

    if (e.toString().contains('not found') || e.toString().contains('404')) {
      print('[BUZZ] Session not found, attempting to recreate...');
      await _createOrFindSession(); // ✅ Use new method instead of _joinSession
      await Future.delayed(const Duration(seconds: 1));
      await _setReadyForChat(isReady);
    }
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AnimatedRingsLoader(),
            const SizedBox(height: 24),
            Text(
              'Waiting for ${matchedUserName.isNotEmpty ? matchedUserName : 'user'} to join...',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              'Waiting for the other player to join buzz, this may take a moment',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

class AnimatedRingsLoader extends StatefulWidget {
  const AnimatedRingsLoader({Key? key}) : super(key: key);

  @override
  State<AnimatedRingsLoader> createState() => _AnimatedRingsLoaderState();
}

class _AnimatedRingsLoaderState extends State<AnimatedRingsLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return SizedBox(
          width: 180,
          height: 180,
          child: CustomPaint(
            painter: _RingsPainter(scale: _animation.value),
          ),
        );
      },
    );
  }
}

class _RingsPainter extends CustomPainter {
  final double scale;
  _RingsPainter({required this.scale});

  @override
  void paint(Canvas canvas, Size size) {
    final List<Color> ringColors = [
      const Color(0xFF1976D2), // Deep blue
      const Color(0xFF42A5F5), // Lighter blue
      const Color(0xFF90CAF9), // Lightest blue
    ];
    final double baseRadius = size.width / 2 * 0.85;
    final double ringWidth = size.width * 0.10;
    for (int i = 2; i >= 0; i--) {
      final paint = Paint()
        ..color = ringColors[i].withOpacity(0.7 - i * 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth;
      final radius = baseRadius * (1 - i * 0.22) * scale;
      canvas.drawCircle(size.center(Offset.zero), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingsPainter oldDelegate) {
    return oldDelegate.scale != scale;
  }
}
