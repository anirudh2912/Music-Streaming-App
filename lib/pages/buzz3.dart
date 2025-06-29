import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'buzz_waiting_screen.dart';
import 'dart:async';

class BuzzScreen3 extends StatefulWidget {
  final String userName;
  final String matchedUserId;
  const BuzzScreen3({Key? key, required this.userName, required this.matchedUserId}) : super(key: key);

  @override
  State<BuzzScreen3> createState() => _BuzzScreen3State();
}

class _BuzzScreen3State extends State<BuzzScreen3> {
  late String currentUserId;
  late String sessionId;
  Map<String, dynamic> activeStatus = {};
  Timer? _heartbeatTimer;
  Map<String, dynamic>? lastMessage;
  bool chatEnded = false;
  StreamSubscription<DocumentSnapshot>? _sessionSub;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final ids = [currentUserId, widget.matchedUserId]..sort();
    sessionId = 'session_${ids[0]}_${ids[1]}';
    _startHeartbeat();
    _listenToBuzzScreenStatus();
    _fetchLastMessage();
    _listenToEndChat();
  }

  Future<void> _fetchLastMessage() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.matchedUserId)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>? ?? {};
        final lastMsg = data['lastBuzzMessage'];
        if (lastMsg != null) {
          setState(() {
            lastMessage = Map<String, dynamic>.from(lastMsg);
          });
        } else {
          setState(() {
            lastMessage = null;
          });
        }
      }
    } catch (e) {
      print('Error fetching last message: $e');
    }
  }

  void _listenToEndChat() {
    _sessionSub = FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId).snapshots().listen((doc) {
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        if (data['ended'] == true && !chatEnded) {
          setState(() { chatEnded = true; });
          _showChatEndedDialog();
        }
      }
    });
  }

  void _endChatForBoth() async {
    await FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId).set({'ended': true}, SetOptions(merge: true));
  }

  void _showChatEndedDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Chat Ended'),
        content: Text('This chat has been ended by one of the users.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _stopHeartbeat();
    _sessionSub?.cancel();
    super.dispose();
  }

  void _startHeartbeat() {
    _sendHeartbeat();
    _heartbeatTimer = Timer.periodic(Duration(seconds: 10), (_) => _sendHeartbeat());
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    final sessionRef = FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId);
    sessionRef.set({
      'onJoinBuzzScreen': {currentUserId: null}
    }, SetOptions(merge: true));
  }

  void _sendHeartbeat() async {
    final sessionRef = FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId);
    await sessionRef.set({
      'onJoinBuzzScreen': {currentUserId: FieldValue.serverTimestamp()}
    }, SetOptions(merge: true));
  }

  void _listenToBuzzScreenStatus() {
    FirebaseFirestore.instance.collection('buzz_sessions').doc(sessionId).snapshots().listen((doc) {
      if (!doc.exists) return;
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final onJoinBuzzScreen = Map<String, dynamic>.from(data['onJoinBuzzScreen'] ?? {});
      setState(() {
        activeStatus = onJoinBuzzScreen;
      });
    });
  }

  Widget buildUserStatus(String userId, String label) {
    final dynamic ts = activeStatus[userId];
    bool isActive = false;
    
    if (ts == null) {
      isActive = false;
    } else {
      DateTime? lastActive;
      if (ts is Timestamp) {
        lastActive = ts.toDate();
      } else if (ts is DateTime) {
        lastActive = ts;
      }
      if (lastActive != null) {
        isActive = DateTime.now().difference(lastActive).inSeconds < 20;
      }
    }
    
    return Row(
      children: [
        Icon(Icons.circle, color: isActive ? Colors.green : Colors.red, size: 14),
        SizedBox(width: 6),
        Text(
          '$label (${isActive ? 'Online' : 'Offline'})',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: isActive ? Colors.green : Colors.red,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Debug print for troubleshooting
    print('BuzzScreen3 userName: \'${widget.userName}\'');
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(Icons.stop_circle, color: Colors.red, size: 28),
            tooltip: 'End Chat',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('End Chat?'),
                  content: Text('Are you sure you want to end this chat for both users?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text('End'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                _endChatForBoth();
              }
            },
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: MediaQuery.of(context).size.width * 0.95,
            constraints: BoxConstraints(
              maxWidth: 400,
            ),
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // BUZZ title
                const Text(
                  'BUZZ',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 2),
                ),
                const SizedBox(height: 8),
                // Hourglass icon and 15:00 Min
                Column(
                  children: [
                    Icon(Icons.hourglass_bottom, size: 32, color: Colors.black54),
                    SizedBox(height: 4),
                    Text(
                      '15:00 Min',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black87),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Online/offline status row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    buildUserStatus(currentUserId, "You"),
                    SizedBox(width: 24),
                    buildUserStatus(widget.matchedUserId, widget.userName.isNotEmpty ? widget.userName : "Other"),
                  ],
                ),
                const SizedBox(height: 16),
                // You've Been Buzzed!
                const Text(
                  "You've Been Buzzed!",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                // Profile image
                CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: AssetImage('lib/assets/profile.png'),
                  onBackgroundImageError: (_, __) {},
                  child: Icon(Icons.person, size: 36, color: Colors.grey[600]), // fallback icon
                ),
                const SizedBox(height: 12),
                // Name
                Text(
                  (widget.userName.isNotEmpty ? widget.userName : 'Raj'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'is recommended based on your interests.',
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                // Tags
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Chip(
                      label: Text('#bollywood'),
                      backgroundColor: Color(0xFFE3E3E3),
                    ),
                    SizedBox(width: 8),
                    Chip(
                      label: Text('#Romantic'),
                      backgroundColor: Color(0xFFE3E3E3),
                    ),
                  ],
                ),
                // Last message from previous session
                if (lastMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Color(0xFFE0E0E0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.format_quote, color: Colors.grey[600], size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Last message from previous Buzz:',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          lastMessage!['text'] ?? '',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]
                else ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Color(0xFFE0E0E0)),
                    ),
                    child: Text(
                      'No feedback from previous users yet.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                // Join Buzz button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BuzzWaitingScreen(matchedUserId: widget.matchedUserId),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF1976D2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Join Buzz',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Pass this time button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Color(0xFFBDBDBD)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Pass this time',
                      style: TextStyle(fontSize: 16, color: Colors.black87),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}