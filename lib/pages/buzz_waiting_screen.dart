import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'buzz_session_screen.dart';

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
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.matchedUserId)
          .get();
      
      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>? ?? {};
        setState(() {
          matchedUserName = userData['username'] ?? 'Unknown User';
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
    final sessionRef = FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId);
    await sessionRef.set({
      'users': [currentUserId, widget.matchedUserId],
      'joined': FieldValue.arrayUnion([currentUserId]),
      'ended': FieldValue.delete(),
    }, SetOptions(merge: true));

    // After joining, check if both users have joined and set canStart
    final doc = await sessionRef.get();
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final joined = List<String>.from(data['joined'] ?? []);
    if (joined.contains(currentUserId) && joined.contains(widget.matchedUserId)) {
      await sessionRef.set({'canStart': true}, SetOptions(merge: true));
    }
  }

  Future<void> _setActiveStatus(bool isActive) async {
    final sessionRef = FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId);
    await sessionRef.set({
      'active': {currentUserId: isActive}
    }, SetOptions(merge: true));
  }

  Future<void> _setReadyForChat(bool isReady) async {
    final sessionRef = FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId);
    await sessionRef.set({
      'readyForChat': {currentUserId: isReady}
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    final sessionRef = FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId);

    return StreamBuilder<DocumentSnapshot>(
      stream: sessionRef.snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        final joined = List<String>.from(data['joined'] ?? []);
        final active = Map<String, dynamic>.from(data['active'] ?? {});
        final bothActive = (active[currentUserId] == true) && (active[widget.matchedUserId] == true);
        final readyForChat = Map<String, dynamic>.from(data['readyForChat'] ?? {});
        final bothReady = (readyForChat[currentUserId] == true) && (readyForChat[widget.matchedUserId] == true);
        final canNavigate = joined.contains(currentUserId) && joined.contains(widget.matchedUserId) && bothActive && bothReady;

        if (canNavigate && !_navigated) {
                        _navigated = true;
                        final minDelay = Duration(milliseconds: 1500);
                        final elapsed = DateTime.now().difference(_screenOpenedAt!);
                        final wait = elapsed < minDelay ? minDelay - elapsed : Duration.zero;
                        Future.delayed(wait, () {
                          if (mounted) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BuzzSessionScreen(sessionId: sessionId),
                            ),
                          );
                          }
                        });
                      }

        return Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: canNavigate
                ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 64),
                          SizedBox(height: 16),
                          Text('Connected! You and $matchedUserName are both here.', style: TextStyle(fontSize: 20)),
                        ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedRingsLoader(),
                      SizedBox(height: 24),
                      Text('Waiting to Connect', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Waiting for $matchedUserName to join...', style: TextStyle(fontSize: 16, color: Colors.black54)),
                    ],
                  ),
          ),
        );
      },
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