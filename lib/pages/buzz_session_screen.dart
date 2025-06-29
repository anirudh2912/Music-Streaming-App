import 'dart:async';
import 'package:flutter/material.dart';
import 'buzz_feedback_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/tabbed_homepage.dart';

class BuzzSessionScreen extends StatefulWidget {
  final String sessionId;
  const BuzzSessionScreen({Key? key, required this.sessionId}) : super(key: key);

  @override
  State<BuzzSessionScreen> createState() => _BuzzSessionScreenState();
}

class _BuzzSessionScreenState extends State<BuzzSessionScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late String currentUserId;
  late Timer _timer;
  int _remainingTime = 30; // 30 seconds for quick testing
  bool _isPopupShown = false;
  bool chatEnded = false;
  StreamSubscription<DocumentSnapshot>? _sessionSub;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    startTimer();
    _listenToEndChat();
  }

  void startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime > 0) {
        setState(() {
          _remainingTime--;
        });
        if (_remainingTime <= 10 && !_isPopupShown) {
          _isPopupShown = true;
          _showTimeoutPopup();
        }
      } else {
        _timer.cancel();
        if (!_isPopupShown) {
          _isPopupShown = true;
          _showTimeoutPopup();
        }
      }
    });
  }

  void _navigateToFeedback() async {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => BuzzFeedbackScreen(
          sessionId: widget.sessionId,
        ),
      ),
    );
  }

  void _sendMessage({String? customText}) async {
    final text = customText ?? _controller.text.trim();
    if (text.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('buzz_sessions')
        .doc(widget.sessionId)
        .collection('messages')
        .add({
      'text': text,
      'senderId': currentUserId,
      'timestamp': FieldValue.serverTimestamp(),
    });
    if (customText != null) {
      await FirebaseFirestore.instance
          .collection('buzz_sessions')
          .doc(widget.sessionId)
          .set({
        'lastMessage': {
          'text': text,
          'senderId': currentUserId,
          'timestamp': FieldValue.serverTimestamp(),
        }
      }, SetOptions(merge: true));

      // Also update the matched user's lastBuzzMessage
      final sessionDoc = await FirebaseFirestore.instance
          .collection('buzz_sessions')
          .doc(widget.sessionId)
          .get();
      if (sessionDoc.exists) {
        final data = sessionDoc.data() as Map<String, dynamic>? ?? {};
        final users = List<String>.from(data['users'] ?? []);
        final matchedUserId = users.firstWhere((id) => id != currentUserId, orElse: () => '');
        if (matchedUserId.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(matchedUserId)
              .update({
            'lastBuzzMessage': {
              'text': text,
              'from': currentUserId,
              'timestamp': FieldValue.serverTimestamp(),
            }
          });
        }
      }
    }
    if (customText == null) {
      _controller.clear();
    }
    Future.delayed(const Duration(milliseconds: 100), () {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _showTimeoutPopup() {
    final popupInputController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hourglass_top, size: 40, color: Colors.black),
              const SizedBox(height: 8),
              const Text('Time out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              const Text(
                'Send your Last Message',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: popupInputController,
                style: const TextStyle(color: Colors.black),
                decoration: InputDecoration(
                  hintText: 'Type your Last message',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    _sendMessage(customText: popupInputController.text);
                    Navigator.of(context).pop();
                    _navigateToFeedback();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('Send', style: TextStyle(fontSize: 16, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'pm' : 'am';
    return '$hour:$minute $ampm';
  }

  String _formatFirestoreTime(dynamic timestamp) {
    if (timestamp == null) return '';
    DateTime dt;
    if (timestamp is DateTime) {
      dt = timestamp;
    } else if (timestamp is Timestamp) {
      dt = timestamp.toDate();
    } else {
      return '';
    }
    final hour = dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'pm' : 'am';
    return '$hour:$minute $ampm';
  }

  void _listenToEndChat() {
    _sessionSub = FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).snapshots().listen((doc) {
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
    await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({'ended': true}, SetOptions(merge: true));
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
    _timer.cancel();
    _controller.dispose();
    _scrollController.dispose();
    _cleanupSession();
    _sessionSub?.cancel();
    super.dispose();
  }

  Future<void> _cleanupSession() async {
    final sessionRef = FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId);
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId != null) {
      await sessionRef.set({
        'active': {currentUserId: false},
        'joined': FieldValue.arrayRemove([currentUserId]),
      }, SetOptions(merge: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    String minutes = (_remainingTime ~/ 60).toString().padLeft(2, '0');
    String seconds = (_remainingTime % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text('Buzz Session', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          TextButton.icon(
            icon: Icon(Icons.stop_circle, color: Colors.black),
            label: Text('End', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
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
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFB2F0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Song Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(height: 2),
                          Text('Artist name', style: TextStyle(fontSize: 13, color: Colors.black54)),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00CFFF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.hourglass_top, size: 16, color: Colors.black),
                              const SizedBox(width: 4),
                              Text('$minutes:$seconds', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('buzz_sessions')
                    .doc(widget.sessionId)
                    .collection('messages')
                    .orderBy('timestamp')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data!.docs;
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final msg = docs[index].data() as Map<String, dynamic>;
                      final isMe = msg['senderId'] == currentUserId;
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                          decoration: BoxDecoration(
                            color: isMe ? const Color(0xFFFF3DDC) : Colors.grey[200],
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isMe ? 16 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 16),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg['text'] ?? '',
                                style: TextStyle(
                                  color: isMe ? Colors.white : Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatFirestoreTime(msg['timestamp']),
                                style: TextStyle(
                                  color: isMe ? Colors.white70 : Colors.black38,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      persistentFooterButtons: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _controller,
                        style: const TextStyle(color: Colors.black),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Type the message here......',
                          hintStyle: TextStyle(color: Colors.grey),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_upward_rounded, color: Colors.black),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  'Buzz ends in 12:34',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
}