import 'dart:async';
import 'package:flutter/material.dart';
import 'buzz_feedback_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/tabbed_homepage.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:websonix/pages/buzzcurated.dart';
import 'package:websonix/pages/tabs2.dart';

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
  int _remainingTime = 120; // 2 minutes for chat session
  bool _isPopupShown = false;
  bool chatEnded = false;
  List<Map<String, dynamic>> _playlist = [];
  int _currentSongIndex = 0;
  bool _isHost = false;
  StreamSubscription<DocumentSnapshot>? _sessionSub;
  StreamSubscription<DocumentSnapshot>? _songSub;
  Map<String, dynamic>? currentSong;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isAdvancingSong = false;
  String? controllerId;
  Map<String, dynamic>? controlRequest;
  StreamSubscription<DocumentSnapshot>? _isPlayingSub;
  StreamSubscription<DocumentSnapshot>? _otherUserListener;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    startTimer();
    _listenToEndChat();

    // Wait for playlist logic to complete before setting up listeners
    _setupPlaylistLogic().then((_) {
      _listenToCurrentSong();
      _listenToControlFields();
      _listenToIsPlaying();

      // Late join checks
      Future.delayed(const Duration(milliseconds: 500), () async {
        await _forcePlaybackIfNeeded();
      });
      Future.delayed(const Duration(milliseconds: 1200), () async {
        await _forcePlaybackIfNeeded();
      });
    });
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

  void _showTimeoutPopup() {
    final popupInputController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hourglass_top, size: 40, color: Colors.black),
              const SizedBox(height: 8),
                const Text('Time out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black)),
              const SizedBox(height: 16),
              const Text(
                'Send your Last Message',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: popupInputController,
                style: const TextStyle(color: Colors.black),
                decoration: InputDecoration(
                  hintText: 'Type your Last message',
                    hintStyle: const TextStyle(color: Colors.black54),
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

  void _listenToCurrentSong() {
    _songSub = FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).snapshots().listen((doc) async {
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        if (data['currentSong'] != null) {
          setState(() {
            currentSong = Map<String, dynamic>.from(data['currentSong']);
          });
          final audioUrl = currentSong?['audioUrl'];
          final startedAt = currentSong?['startedAt'];
          final paused = data['paused'] == true;
          if (audioUrl != null) {
            try {
              await _audioPlayer.setSourceUrl(audioUrl);
              if (startedAt != null) {
                final startedAtDate = (startedAt is Timestamp)
                    ? startedAt.toDate()
                    : DateTime.tryParse(startedAt.toString()) ?? DateTime.now();
                final now = DateTime.now();
                final offset = now.difference(startedAtDate).inSeconds;
                if (offset > 0) {
                  await _audioPlayer.seek(Duration(seconds: offset));
                } else {
                  await _audioPlayer.seek(Duration.zero);
                }
                if (paused) {
                  await _audioPlayer.pause();
                } else {
                  await Future.delayed(const Duration(milliseconds: 100));
                  await _audioPlayer.resume();
                }
              }
            } catch (e) {
              print('Error playing song: $e');
            }
          }
        } else {
          setState(() { currentSong = null; });
          await _audioPlayer.stop();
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
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text(
          'Chat Ended',
          style: TextStyle(color: Colors.black),
        ),
        content: const Text(
          'This chat session has ended.',
          style: TextStyle(color: Colors.black),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showTimeoutPopup();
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
    _songSub?.cancel();
    _isPlayingSub?.cancel();
    _audioPlayer.dispose();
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
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;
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
        // Mark as buzzed only after last message is sent
        buzzCardManager.markUserAsBuzzedToday(matchedUserId);
      }
    }
    if (customText == null) {
      _controller.clear();
    }
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        final threshold = 100.0;
        final position = _scrollController.position;
        if (position.pixels >= position.maxScrollExtent - threshold) {
          _scrollController.animateTo(
            position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      }
    });
  }

  String _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('ipfs://')) {
      return 'https://ipfs.io/ipfs/' + url.substring(7);
    }
    return url;
  }

  Future<void> _setupPlaylistLogic() async {
    // Determine if this user is the host (first in users array)
    final sessionDoc = await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).get();
    final data = sessionDoc.data() as Map<String, dynamic>? ?? {};
    final users = List<String>.from(data['users'] ?? []);
    _isHost = users.isNotEmpty && users[0] == currentUserId;

    // On session start, set controllerId: null so no one has control
    if (data['controllerId'] != null) {
      await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
        'controllerId': null,
      }, SetOptions(merge: true));
    }

    // Always reset playlist and song state when entering chat (everyone)
    await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
      'playlist': [],
      'currentSong': null,
      'currentSongIndex': 0,
      'isPlaying': false,
    }, SetOptions(merge: true));

    // Host sets new playlist and first song
    if (_isHost) {
      final snap = await FirebaseFirestore.instance.collection('nfts').orderBy('metadata.name').get();
      final songs = snap.docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
      if (songs.isNotEmpty) {
        await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
          'playlist': songs,
          'currentSongIndex': 0,
          'currentSong': {
            'title': songs[0]['metadata']['name'],
            'artist': songs[0]['metadata']['artist'] ?? songs[0]['artist'] ?? '',
            'coverUrl': songs[0]['metadata']['coverUrl'] ?? songs[0]['coverUrl'] ?? songs[0]['metadata']['image'] ?? '',
            'audioUrl': songs[0]['musicFileUrl'],
            'startedAt': null,
          },
          'isPlaying': true,
        }, SetOptions(merge: true));
        // Now set startedAt to now to trigger playback
        await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
          'currentSong.startedAt': DateTime.now().toUtc().toIso8601String(),
        }, SetOptions(merge: true));
      }
    }

    // Always keep local playlist in sync
    FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).snapshots().listen((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final pl = data['playlist'] as List<dynamic>?;
      _playlist = pl?.map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
      _currentSongIndex = data['currentSongIndex'] ?? 0;
    });
  }

  void _listenToControlFields() {
    FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).snapshots().listen((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      controllerId = data['controllerId'] as String?;
      controlRequest = data['controlRequest'] as Map<String, dynamic>?;
      setState(() {}); // To update UI
    });
  }

  void _requestControl() async {
    await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
      'controlRequest': {
        'from': currentUserId,
        'status': 'pending',
      }
      }, SetOptions(merge: true));
    }

  void _listenToIsPlaying() {
    _isPlayingSub = FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).snapshots().listen((doc) async {
      if (!doc.exists) return;
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final isPlaying = data['isPlaying'];
      if (isPlaying == null) return;
      if (isPlaying && _audioPlayer.state != PlayerState.playing) {
        await _audioPlayer.resume();
      } else if (!isPlaying && _audioPlayer.state == PlayerState.playing) {
        await _audioPlayer.pause();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String minutes = (_remainingTime ~/ 60).toString().padLeft(2, '0');
    String seconds = (_remainingTime % 60).toString().padLeft(2, '0');
    bool isController = controllerId == currentUserId;

    // Defensive: if controllerId is null, treat as not controller
    if (controllerId == null) isController = false;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text('Buzz Session', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          // Request button beside End Chat
          if (!isController && (controlRequest == null || controlRequest!['from'] != currentUserId))
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton(
                onPressed: _requestControl,
                style: TextButton.styleFrom(
                  backgroundColor: Color(0xFFFF3DDC),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                ),
                child: const Text('Request', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          TextButton(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('End Chat?'),
                  content: Text('Are you sure you want to end this chat?'),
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
            child: Text('End Chat', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (controlRequest != null && controlRequest!['status'] == 'pending')
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
              child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        controlRequest!['from'] == currentUserId
                          ? 'You have requested control. Waiting for approval...'
                          : 'User sent you request to access the Buzz.',
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      if (((controllerId == null || controllerId == currentUserId)) && controlRequest!['from'] != currentUserId)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: () async {
                                await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
                                  'controlRequest': null,
                                  'controllerId': controlRequest!['from'],
                                }, SetOptions(merge: true));
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                              ),
                              child: const Text('Accept', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 16),
                            ElevatedButton(
                              onPressed: () async {
                                await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
                                  'controlRequest': null,
                                }, SetOptions(merge: true));
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                              ),
                              child: const Text('Reject', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      if ((controllerId != null && controllerId != currentUserId) && controlRequest!['from'] == currentUserId)
                        const Text('Pending approval...', style: TextStyle(color: Colors.black)),
                    ],
                  ),
                ),
              ),
            if (currentSong != null) ...[
              Container(
                margin: const EdgeInsets.only(top: 12, left: 12, right: 12, bottom: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFB2F0FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: (() {
                          String? url = (currentSong?['coverUrl'] as String?);
                          if ((url == null || url.isEmpty) && currentSong?['metadata'] != null) {
                            url = currentSong?['metadata']['image'] as String?;
                          }
                          url = _resolveImageUrl(url);
                          if (url.isNotEmpty) {
                            return Image.network(
                              url,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: Colors.blue[100],
                                child: const Icon(Icons.music_note, size: 32, color: Colors.blue),
                              ),
                            );
                          } else {
                            return Container(
                              color: Colors.blue[100],
                              child: const Icon(Icons.music_note, size: 32, color: Colors.blue),
                            );
                          }
                        })(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentSong?['title'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentSong?['artist'] ?? '',
                            style: const TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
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
              ),
            ],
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
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_scrollController.hasClients) {
                      final position = _scrollController.position;
                      final threshold = 100.0;
                      final isShortList = position.maxScrollExtent <= position.viewportDimension;
                      final isNearBottom = position.pixels >= position.maxScrollExtent - threshold;
                      if (isShortList || isNearBottom) {
                        _scrollController.animateTo(
                          position.maxScrollExtent,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                        );
                      }
                    }
                  });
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
            if (isController)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: Icon(Icons.skip_previous, color: Colors.black),
                    onPressed: _playlist.isNotEmpty && _currentSongIndex > 0 ? _playPreviousSong : null,
                  ),
                  IconButton(
                    icon: Icon(_audioPlayer.state == PlayerState.playing ? Icons.pause : Icons.play_arrow, color: Colors.black),
                    onPressed: _togglePlayPause,
                  ),
                  IconButton(
                    icon: Icon(Icons.skip_next, color: Colors.black),
                    onPressed: _playlist.isNotEmpty && _currentSongIndex < _playlist.length - 1 ? _playNextSong : null,
                  ),
                ],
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
                      icon: const Icon(Icons.star, color: Colors.black),
                      tooltip: 'Curated',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BuzzCuratedPage(
                              sessionId: widget.sessionId,
                              controllerId: controllerId,
                              currentUserId: currentUserId,
                              initialTimeLeft: _remainingTime,
                ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        )
      ],
    );
  }

  Future<void> _togglePlayPause() async {
    final isPlaying = _audioPlayer.state == PlayerState.playing;
    await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
      'isPlaying': !isPlaying,
      'paused': isPlaying,
    }, SetOptions(merge: true));
  }

  Future<void> _playNextSong() async {
    if (_currentSongIndex + 1 < _playlist.length) {
      final nextSong = _playlist[_currentSongIndex + 1];
      await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
        'currentSong': {
          'title': nextSong['metadata']['name'],
          'artist': nextSong['metadata']['artist'] ?? nextSong['artist'] ?? '',
          'coverUrl': nextSong['metadata']['coverUrl'] ?? nextSong['coverUrl'] ?? nextSong['metadata']['image'] ?? '',
          'audioUrl': nextSong['musicFileUrl'],
          'startedAt': DateTime.now().toUtc().toIso8601String(),
        },
        'currentSongIndex': _currentSongIndex + 1,
        'isPlaying': true,
        'paused': false,
      }, SetOptions(merge: true));
    }
  }

  Future<void> _playPreviousSong() async {
    if (_currentSongIndex > 0) {
      final prevSong = _playlist[_currentSongIndex - 1];
      await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).set({
        'currentSong': {
          'title': prevSong['metadata']['name'],
          'artist': prevSong['metadata']['artist'] ?? prevSong['artist'] ?? '',
          'coverUrl': prevSong['metadata']['coverUrl'] ?? prevSong['coverUrl'] ?? prevSong['metadata']['image'] ?? '',
          'audioUrl': prevSong['musicFileUrl'],
          'startedAt': DateTime.now().toUtc().toIso8601String(),
        },
        'currentSongIndex': _currentSongIndex - 1,
        'isPlaying': true,
        'paused': false,
      }, SetOptions(merge: true));
    }
  }

  Future<void> _forcePlaybackIfNeeded() async {
    final doc = await FirebaseFirestore.instance.collection('buzz_sessions').doc(widget.sessionId).get();
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final song = data['currentSong'] as Map<String, dynamic>?;
    final paused = data['paused'] == true;
    final audioUrl = song?['audioUrl'];
    final startedAt = song?['startedAt'];
    if (audioUrl != null && startedAt != null && !paused) {
      final startedAtDate = (startedAt is Timestamp)
          ? startedAt.toDate()
          : DateTime.tryParse(startedAt.toString()) ?? DateTime.now();
      final now = DateTime.now();
      final offset = now.difference(startedAtDate).inSeconds;
      await _audioPlayer.setSourceUrl(audioUrl);
      if (offset > 0) {
        await _audioPlayer.seek(Duration(seconds: offset));
      } else {
        await _audioPlayer.seek(Duration.zero);
      }
      await _audioPlayer.resume();
    }
  }
}