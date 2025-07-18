import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'buzz_session_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class BuzzWaitingScreen extends StatefulWidget {
  final String matchedUserId;
  const BuzzWaitingScreen({Key? key, required this.matchedUserId})
      : super(key: key);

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

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final ids = [currentUserId, widget.matchedUserId]..sort();
    sessionId = 'session_${ids[0]}_${ids[1]}';
    _joinSession();
    _setActiveStatus(true);
    _setReadyForChat(true);
    _screenOpenedAt = DateTime.now();
    _fetchMatchedUserName();
  }

  Future<void> _fetchMatchedUserName() async {
    try {
      final userDocs =
          await _cosmosService.find('users', {'uid': widget.matchedUserId});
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
    _setActiveStatus(false);
    super.dispose();
  }

  Future<void> _joinSession() async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      List<dynamic> joined = sessionDoc['joined'] ?? [];
      if (!joined.contains(currentUserId)) {
        joined.add(currentUserId);
      }
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {
          'users': [currentUserId, widget.matchedUserId],
          'joined': joined
        }
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${sessionDoc['id']}"]'
      });
    } else {
      await _cosmosService.insertOne('buzz_sessions', {
        '_id': sessionId,
        'users': [currentUserId, widget.matchedUserId],
        'joined': [currentUserId]
      });
    }
  }

  Future<void> _setActiveStatus(bool isActive) async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      final updateKey = 'active.$currentUserId';
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {updateKey: isActive},
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${sessionDoc['id']}"]'
      });
    }
  }

  Future<void> _setReadyForChat(bool isReady) async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      final updateKey = 'readyForChat.$currentUserId';
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {updateKey: isReady},
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${sessionDoc['id']}"]'
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // TODO: Replace with FutureBuilder or polling for session state from CosmosDbService.
    // For now, show a loading indicator.
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class AnimatedRingsLoader extends StatefulWidget {
  const AnimatedRingsLoader({Key? key}) : super(key: key);

  @override
  State<AnimatedRingsLoader> createState() => _AnimatedRingsLoaderState();
}

class _AnimatedRingsLoaderState extends State<AnimatedRingsLoader>
    with SingleTickerProviderStateMixin {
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
      Color(0xFF1976D2), // Deep blue
      Color(0xFF42A5F5), // Lighter blue
      Color(0xFF90CAF9), // Lightest blue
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
