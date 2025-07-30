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
    sessionId = 'session_${ids[0]}_${ids[1]}';
    _screenOpenedAt = DateTime.now();
    _fetchMatchedUserName();
    _initializeSession();
  }

  Future<void> _initializeSession() async {
    try {
      await _joinSession();
      await Future.wait([
        _setActiveStatus(true),
        _setReadyForChat(true),
      ]);
      _startSessionCheck();
    } catch (e) {
      print('[BUZZ][ERROR] Error initializing session: $e');
      // Retry after delay if mounted
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) _initializeSession();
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

      // ✅ FIXED: Only proceed if BOTH users are joined
      if (joined.length == 2) {
        final user1 = joined[0];
        final user2 = joined[1];

        final user1Ready = sessionData['readyForChat.$user1'] == true;
        final user2Ready = sessionData['readyForChat.$user2'] == true;
        final user1Active = sessionData['active.$user1'] == true;
        final user2Active = sessionData['active.$user2'] == true;

        print('[BUZZ] User1 ($user1): ready=$user1Ready, active=$user1Active');
        print('[BUZZ] User2 ($user2): ready=$user2Ready, active=$user2Active');

        // ✅ CRITICAL FIX: Check that BOTH users are active AND ready
        bool bothUsersReady = user1Ready && user2Ready;
        bool bothUsersActive = user1Active && user2Active;
        bool sessionReady = sessionData['status'] == 'ready';

        if (!bothUsersActive) {
          print('[BUZZ] Not both users are active yet. User1 active: $user1Active, User2 active: $user2Active');
          return; // ✅ Don't redirect until BOTH users are active
        }

        if (!bothUsersReady) {
          print('[BUZZ] Not both users are ready yet. User1 ready: $user1Ready, User2 ready: $user2Ready');
          return; // ✅ Don't redirect until BOTH users are ready
        }

        // Update session status if needed
        if (!sessionReady) {
          print('[BUZZ] Updating session status to ready...');
          await _cosmosService.updateOne(
            'buzz_sessions',
            sessionData['id'],
            {
              r'$set': {
                'status': 'ready',
                'lastUpdated': DateTime.now().toIso8601String(),
              },
            },
          );
          return; // Wait for next tick to verify status
        }

        // ✅ ONLY redirect when BOTH users are active, ready, AND session is ready
        if (bothUsersReady && bothUsersActive && sessionReady && mounted && !_navigated) {
          print('[BUZZ] ✅ BOTH users are active and ready! Navigating to session screen');
          _navigated = true;
          timer.cancel();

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
          print('[BUZZ] Conditions not met - bothReady: $bothUsersReady, bothActive: $bothUsersActive, sessionReady: $sessionReady');
        }
      } else {
        print('[BUZZ] Waiting for both users to join. Currently joined: ${joined.length}/2 users');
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

  Future<void> _joinSession() async {
    try {
      print('[BUZZ] Joining session: $sessionId');

      final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});

      if (sessionDocs.isNotEmpty) {
        final sessionDoc = sessionDocs.first;
        List<dynamic> users = List<dynamic>.from(sessionDoc['users'] ?? []);
        List<dynamic> joined = List<dynamic>.from(sessionDoc['joined'] ?? []);

        if (!users.contains(currentUserId)) {
          users.add(currentUserId);
          users = users.toSet().toList();
        }

        if (!joined.contains(currentUserId)) {
          joined.add(currentUserId);
          print('[BUZZ] Adding user $currentUserId to joined list');
          await _cosmosService.updateOne(
            'buzz_sessions',
            sessionDoc['id'],
            {
              r'$set': {
                'users': users,
                'joined': joined,
                'status': joined.length == 2 ? 'ready' : 'waiting',
                'lastUpdated': DateTime.now().toIso8601String(),
              }
            },
          );
          print('[BUZZ] Successfully updated session with joined user');
        } else {
          print('[BUZZ] User $currentUserId already in joined list');
        }
      } else {
        print('[BUZZ] Creating new session with id: $sessionId');
        await _cosmosService.insertOne('buzz_sessions', {
          'id': sessionId,
          'users': [currentUserId, widget.matchedUserId],
          'joined': [currentUserId],
          'createdAt': DateTime.now().toIso8601String(),
          'lastUpdated': DateTime.now().toIso8601String(),
          'status': 'waiting',
          'readyForChat.$currentUserId': false,
        });
        print('[BUZZ] Successfully created new session');
      }
    } catch (e) {
      print('[BUZZ][ERROR] Error in _joinSession: $e');
      print(e.toString());
      rethrow; // To be handled in caller
    }
  }

  Future<void> _setActiveStatus(bool isActive) async {
    try {
      print('[BUZZ] Setting active status to $isActive for user: $currentUserId');

      final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
      if (sessionDocs.isEmpty) {
        print('[BUZZ][WARNING] No session found to update active status');
        await _joinSession();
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
      print(e.toString());

      if (e.toString().contains('not found') || e.toString().contains('404')) {
        print('[BUZZ] Session not found, attempting to recreate...');
        await _joinSession();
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
        await _joinSession();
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
      print(e.toString());

      if (e.toString().contains('not found') || e.toString().contains('404')) {
        print('[BUZZ] Session not found, attempting to recreate...');
        await _joinSession();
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
