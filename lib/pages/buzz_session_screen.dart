import 'dart:async';

import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:audioplayers/audioplayers.dart';

import 'buzz_feedback_screen.dart';
import 'FullPlayerScreen_buzz.dart';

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
  int _remainingTime = 900;
  bool _isPopupShown = false;

  List<Map<String, dynamic>> _playlist = [];
  int _currentSongIndex = 0;
  Map<String, dynamic>? currentSong;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isAdvancing = false;
  String? controllerId;
  Map<String, dynamic>? controlRequest;
  String? _currentPlayingUrl;

  final CosmosRestService _cosmosService = CosmosRestService();

  late Timer _playlistTimer, _songTimer, _chatTimer, _controlTimer;

  List<Map<String, dynamic>> _messages = [];
  bool _isMessagesLoading = false;
  String? _pendingRequest;

  List<String> _joinedUsers = [];
  String? _initialHostId;

  bool get isHost => _initialHostId == currentUserId;
  bool get isController => controllerId == currentUserId || isHost || _isAdvancing;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;

    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {});
    });

    _startTimer();
    _initializeSession();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) return;

      if (_remainingTime > 0) {
        setState(() => _remainingTime--);
        if (_remainingTime <= 10 && !_isPopupShown) {
          _isPopupShown = true;
          _showTimeoutPopup();
        }
      } else {
        timer.cancel();
        _showTimeoutPopup();
      }

      if (_remainingTime % 5 == 0) {
        await _checkSessionStatus();
      }
    });
  }

  Future<void> _checkSessionStatus() async {
    try {
      final sessions = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
      if (sessions.isEmpty) {
        if (mounted) _showSessionEndedDialog();
        return;
      }
      final session = sessions.first;

      if (session['status'] == 'ended') {
        if (mounted) _showSessionEndedDialog();
        return;
      }

      _joinedUsers = List<String>.from(session['joined'] ?? []);
      
      if (_initialHostId == null && _joinedUsers.isNotEmpty) {
        _initialHostId = _joinedUsers.first;
        print('[BUZZ] Initial host set to: $_initialHostId');
      }

      final otherUser = _joinedUsers.firstWhere(
        (u) => u != currentUserId,
        orElse: () => '',
      );

      if (otherUser.isEmpty && mounted) {
        _showOtherUserLeftDialog();
      }
    } catch (e) {
      print('Error checking session: $e');
    }
  }

  void _showSessionEndedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Session Ended'),
        content: const Text('This Buzz session has ended.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showOtherUserLeftDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('User Left'),
        content: const Text('The other user has left the session.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _handleUserLeave();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _initializeSession() async {
    await _initializePlaylist();

    _playlistTimer = Timer.periodic(const Duration(seconds: 2), (_) => _fetchPlaylist());
    _songTimer = Timer.periodic(const Duration(seconds: 2), (_) => _syncSongState());
    _chatTimer = Timer.periodic(const Duration(seconds: 2), (_) => _fetchMessages());
    _controlTimer = Timer.periodic(const Duration(seconds: 2), (_) => _fetchControlStatus());

    // Initial data fetch
    await _fetchMessages();
    await _fetchPlaylist();
    await _fetchControlStatus();
  }

  Future<void> _initializePlaylist() async {
    final sessions = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
    if (sessions.isEmpty) return;
    final session = sessions.first;
    _joinedUsers = List<String>.from(session['joined'] ?? []);

    if (_initialHostId == null && _joinedUsers.isNotEmpty) {
      _initialHostId = _joinedUsers.first;
    }

    final isUserHost = _initialHostId == currentUserId;
    setState(() {
      controllerId = session['controllerId'];
      _pendingRequest = null;
    });

    print('[BUZZ] Initialize - isUserHost: $isUserHost, currentUserId: $currentUserId, initialHost: $_initialHostId');

    if (isUserHost) {
      if (session['playlist'] == null || (session['playlist'] as List).isEmpty) {
        print('[BUZZ] Host initializing playlist...');
        final nfts = await _cosmosService.find('nfts');
        if (nfts.isNotEmpty) {
          final firstSongData = buzzMetaFromNft(nfts[0]);
          await _cosmosService.updateOne(
            'buzz_sessions',
            session['id'],
            {
              'playlist': nfts,
              'currentSong': firstSongData,
              'currentSongIndex': 0,
              'isPlaying': true,
              'currentSong.startedAt': DateTime.now().toUtc().toIso8601String(),
            },
            extraHeaders: {
              'x-ms-partitionkey': '["${session['id']}"]',
            },
          );

          setState(() {
            currentSong = firstSongData;
            _currentSongIndex = 0;
            _playlist = nfts.cast<Map<String, dynamic>>();
          });

          await _audioPlayer.play(UrlSource(firstSongData['audioUrl']));
          _currentPlayingUrl = firstSongData['audioUrl'];
          print('[BUZZ] Started playing first song: ${firstSongData['title']}');
        }
      }
    }

    setState(() {
      _isAdvancing = false;
      _currentSongIndex = session['currentSongIndex'] ?? 0;
      currentSong = session['currentSong'];
      _playlist = (session['playlist'] ?? []).cast<Map<String, dynamic>>();
    });
  }

  Future<void> _fetchPlaylist() async {
    final sessions = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
    if (sessions.isEmpty) return;
    final session = sessions.first;
    setState(() {
      _playlist = (session['playlist'] ?? []).cast<Map<String, dynamic>>();
      _currentSongIndex = session['currentSongIndex'] ?? 0;
      currentSong = session['currentSong'];
    });
  }

  Future<void> _syncSongState() async {
    final sessions = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
    if (sessions.isEmpty) return;
    final session = sessions.first;

    final song = session['currentSong'] as Map<String, dynamic>?;
    final startedAtRaw = song?['startedAt'];
    final isPlaying = session['isPlaying'] ?? false;
    final url = song?['audioUrl'] ?? "";

    if (song == null || url.isEmpty) return;

    final startedAt = DateTime.tryParse(startedAtRaw ?? '');
    if (startedAt == null) return;
    final now = DateTime.now().toUtc();

    final diffSeconds = now.difference(startedAt).inSeconds;
    final joined = List<String>.from(session['joined'] ?? []);
    bool isHostUser = _initialHostId == currentUserId;
    bool isControllerUser = controllerId == currentUserId || isHostUser;

    if (isControllerUser) {
      if (_currentPlayingUrl != url) {
        await _audioPlayer.play(UrlSource(url));
        _currentPlayingUrl = url;
      }
    } else {
      final position = await _audioPlayer.getCurrentPosition();
      final localSeconds = position?.inSeconds ?? 0;

      if (_currentPlayingUrl != url) {
        await _audioPlayer.play(UrlSource(url));
        await _audioPlayer.seek(Duration(seconds: diffSeconds));
        _currentPlayingUrl = url;
      } else if ((localSeconds - diffSeconds).abs() > 5) {
        await _audioPlayer.seek(Duration(seconds: diffSeconds));
      }

      if (isPlaying && !(_audioPlayer.state == PlayerState.playing)) {
        await _audioPlayer.resume();
      } else if (!isPlaying && (_audioPlayer.state == PlayerState.playing)) {
        await _audioPlayer.pause();
      }
    }

    setState(() {
      _isAdvancing = false;
    });
  }

  // FIXED: Message fetching with proper error handling
  Future<void> _fetchMessages() async {
    if (_isMessagesLoading) return;
    setState(() => _isMessagesLoading = true);
    
    try {
      print('[BUZZ] Fetching messages for sessionId: ${widget.sessionId}');
      
      // Try different query methods to find messages
      List<dynamic> messages = [];
      
      try {
        // Method 1: Query by sessionId
        messages = await _cosmosService.find('buzz_messages', {'sessionId': widget.sessionId});
        print('[BUZZ] Found ${messages.length} messages with sessionId query');
      } catch (e) {
        print('[BUZZ] SessionId query failed: $e');
        
        try {
          // Method 2: Get all messages and filter
          final allMessages = await _cosmosService.find('buzz_messages');
          messages = allMessages.where((msg) => msg['sessionId'] == widget.sessionId).toList();
          print('[BUZZ] Found ${messages.length} messages by filtering all');
        } catch (e2) {
          print('[BUZZ] All fetch methods failed: $e2');
          messages = [];
        }
      }
      
      if (messages.isNotEmpty) {
        messages.sort((a, b) => (a['timestamp'] as String).compareTo(b['timestamp'] as String));
      }
      
      setState(() {
        _messages = messages.cast<Map<String, dynamic>>();
        _isMessagesLoading = false;
      });
      
      if (_scrollController.hasClients && messages.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        });
      }
      
    } catch (e) {
      print('[BUZZ] Failed to fetch messages: $e');
      setState(() => _isMessagesLoading = false);
    }
  }

  // FIXED: Message sending with proper id field and partition key
  Future<void> _sendMessage({String? customText}) async {
    final text = (customText ?? _controller.text.trim());
    if (text.isEmpty) return;
    
    try {
      print('[BUZZ] Sending message: "$text"');
      
      // Generate unique ID for the message document
      final messageId = '${widget.sessionId}_${currentUserId}_${DateTime.now().millisecondsSinceEpoch}';
      
      final messageData = {
        'id': messageId,  // ✅ REQUIRED: Unique document ID
        'sessionId': widget.sessionId,  // For querying messages by session
        'text': text,
        'senderId': currentUserId,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      print('[BUZZ] Message data: $messageData');
      
      // Insert with proper partition key headers
      await _cosmosService.insertOne('buzz_messages', messageData);
      
      print('[BUZZ] Message inserted successfully');
      
      if (customText == null && mounted) {
        _controller.clear();
      }
      
      // Show success feedback
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message sent!'),
            duration: Duration(seconds: 1),
            backgroundColor: Colors.green,
          ),
        );
      }
      
      // Wait a moment then fetch messages
      await Future.delayed(const Duration(milliseconds: 500));
      await _fetchMessages();
      
    } catch (e) {
      print('[BUZZ] Failed to send message: $e');
      print('[BUZZ] Error details: ${e.toString()}');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _fetchControlStatus() async {
    final sessions = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
    if (sessions.isEmpty) return;
    final session = sessions.first;
    setState(() {
      controllerId = session['controllerId'];
      controlRequest = session['controlRequest'];
    });
  }

  Future<void> _requestControl() async {
    if (isController || _pendingRequest != null) return;
    await _cosmosService.updateOne(
      'buzz_sessions',
      widget.sessionId,
      {
        'controlRequest': {
          'from': currentUserId,
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        }
      },
      extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
    );
    setState(() {
      _pendingRequest = currentUserId;
    });
  }

  Future<void> _togglePlay() async {
    if (!isController) return;
    final playing = _audioPlayer.state == PlayerState.playing;
    await _cosmosService.updateOne(
      'buzz_sessions',
      widget.sessionId,
      {
        'isPlaying': !playing,
        'paused': playing,
      },
      extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
    );
    setState(() {});
    if (playing) {
      await _audioPlayer.pause();
    } else {
      if (_currentPlayingUrl != (currentSong?['audioUrl'] ?? '')) {
        await _audioPlayer.play(UrlSource(currentSong?['audioUrl'] ?? ''));
        _currentPlayingUrl = currentSong?['audioUrl'];
      } else {
        await _audioPlayer.resume();
      }
    }
  }

  Future<void> _playNext() async {
    if (!isController) return;
    if (_currentSongIndex + 1 < _playlist.length) {
      await _selectSong(_currentSongIndex + 1);
    }
  }

  Future<void> _playPrevious() async {
    if (!isController) return;
    if (_currentSongIndex - 1 >= 0) {
      await _selectSong(_currentSongIndex - 1);
    }
  }

  Future<void> _selectSong(int index) async {
    if (!isController) return;
    final song = _playlist[index];
    final data = buzzMetaFromNft(song);
    await _cosmosService.updateOne(
      'buzz_sessions',
      widget.sessionId,
      {
        'currentSong': data,
        'currentSongIndex': index,
        'isPlaying': true,
        'paused': false,
        'currentSong.startedAt': DateTime.now().toUtc().toIso8601String(),
      },
      extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
    );
    setState(() {
      currentSong = data;
      _currentSongIndex = index;
    });
    await _audioPlayer.play(UrlSource(data['audioUrl']));
    _currentPlayingUrl = data['audioUrl'];
  }

  void _showSongSelectionModal() {
    if (!isHost || _playlist.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Select a Song',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _playlist.length,
                itemBuilder: (context, index) {
                  final song = _playlist[index];
                  final isSelected = index == _currentSongIndex;
                  
                  final songTitle = song['metadata']?['name'] ?? song['name'] ?? song['title'] ?? 'Unknown Title';
                  final songArtist = song['metadata']?['artist'] ?? song['artist'] ?? 'Unknown Artist';
                  final coverUrl = song['metadata']?['image'] ?? song['coverUrl'] ?? song['image'] ?? '';
                  
                  return ListTile(
                    leading: coverUrl.isNotEmpty
                        ? Image.network(
                            coverUrl,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.music_note),
                          )
                        : const Icon(Icons.music_note),
                    title: Text(
                      songTitle,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(songArtist),
                    trailing: isSelected ? const Icon(Icons.play_arrow, color: Colors.green) : null,
                    selected: isSelected,
                    onTap: () async {
                      Navigator.pop(context);
                      if (index != _currentSongIndex) {
                        await _selectSong(index);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTimeoutPopup() {
    final popupController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          title: const Text('Time\'s Up!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Send your final message:'),
              const SizedBox(height: 10),
              TextField(controller: popupController),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _sendMessage(customText: popupController.text);
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => BuzzFeedbackScreen(sessionId: widget.sessionId),
                  ),
                );
              },
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleUserLeave() async {
    try {
      await _cosmosService.updateOne(
        'buzz_sessions',
        widget.sessionId,
        {
          r'$set': {
            'status': 'ended',
            'endedBy': currentUserId,
            'endedAt': DateTime.now().toUtc().toIso8601String(),
            'isPlaying': false,
          }
        },
        extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
      );
      await _audioPlayer.stop();

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      print('Error ending session: $e');
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour;
    final h = hour > 12 ? hour - 12 : hour == 0 ? 12 : hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final ap = hour >= 12 ? "PM" : "AM";
    return "$h:$m $ap";
  }

  Map<String, dynamic> buzzMetaFromNft(Map<String, dynamic> nft) {
    return {
      'title': nft['metadata']?['name'] ?? nft['name'] ?? '',
      'artist': nft['metadata']?['artist'] ?? nft['artist'] ?? '',
      'coverUrl': nft['metadata']?['image'] ?? nft['coverUrl'] ?? '',
      'audioUrl': nft['musicFile'] ?? nft['musicFileUrl'] ?? '',
      'startedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  @override
  void dispose() {
    _timer.cancel();
    _playlistTimer.cancel();
    _songTimer.cancel();
    _chatTimer.cancel();
    _controlTimer.cancel();

    _audioPlayer.stop();
    _audioPlayer.dispose();

    _controller.dispose();
    _scrollController.dispose();

    _markSessionInactive();

    super.dispose();
  }

  Future<void> _markSessionInactive() async {
    try {
      await _cosmosService.updateOne(
        'buzz_sessions',
        widget.sessionId,
        {
          r'$set': {
            'isActive': false,
            'lastActive': DateTime.now().toUtc().toIso8601String(),
          }
        },
        extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
      );
    } catch (e) {
      print('Error marking session as inactive: $e');
    }
  }

  Future<bool> _showLeaveConfirmation() async {
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Leave session?'),
        content: const Text(
          'Are you sure you want to leave this Buzz session? This will end the session for both users.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          )
        ],
      ),
    );
    return res ?? false;
  }

  Future<bool> _onWillPop() async {
    final leave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Leave session?'),
        content: const Text('Leaving will end the session for both users.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          )
        ],
      ),
    );
    if (leave == true) {
      await _handleUserLeave();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final minStr = (_remainingTime ~/ 60).toString().padLeft(2, '0');
    final secStr = (_remainingTime % 60).toString().padLeft(2, '0');

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Buzz Session - $minStr:$secStr'),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.stop_circle, color: Colors.black),
              label: const Text('End'),
              onPressed: () async {
                final leave = await _showLeaveConfirmation();
                if (leave && mounted) await _handleUserLeave();
              },
            )
          ],
        ),
        body: Column(
          children: [
            if (controlRequest != null && controllerId != currentUserId)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        await _cosmosService.updateOne(
                          'buzz_sessions',
                          widget.sessionId,
                          {
                            'controlRequest': null,
                            'controllerId': controlRequest!['from']
                          },
                          extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
                        );
                        setState(() {
                          controllerId = controlRequest!['from'];
                          controlRequest = null;
                        });
                      },
                      child: const Text('Approve'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () async {
                        await _cosmosService.updateOne(
                          'buzz_sessions',
                          widget.sessionId,
                          {'controlRequest': null},
                          extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
                        );
                        setState(() {
                          controlRequest = null;
                        });
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Reject'),
                    ),
                  ],
                ),
              ),

            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if ((currentSong?['coverUrl'] ?? '').isNotEmpty)
                    Image.network(
                      currentSong!['coverUrl'],
                      width: 250,
                      height: 250,
                      fit: BoxFit.cover,
                      errorBuilder: (context, _, __) => const Icon(Icons.music_note, size: 150),
                    )
                  else
                    const Icon(Icons.music_note, size: 150),
                  const SizedBox(height: 16),
                  Text(
                    currentSong?['title'] ?? "Unknown Title",
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    currentSong?['artist'] ?? "Unknown Artist",
                    style: const TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _audioPlayer.state == PlayerState.playing ? "Playing" : "Paused",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _audioPlayer.state == PlayerState.playing ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isController)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.skip_previous),
                          iconSize: 40,
                          onPressed: _currentSongIndex > 0 ? _playPrevious : null,
                        ),
                        IconButton(
                          icon: Icon(_audioPlayer.state == PlayerState.playing ? Icons.pause : Icons.play_arrow),
                          iconSize: 50,
                          onPressed: _togglePlay,
                        ),
                        IconButton(
                          icon: const Icon(Icons.skip_next),
                          iconSize: 40,
                          onPressed: _currentSongIndex < _playlist.length - 1 ? _playNext : null,
                        ),
                      ],
                    ),
                ],
              ),
            ),

            const Divider(height: 1),

            Expanded(
              child: _messages.isEmpty
                  ? const Center(child: Text("No messages yet. Send the first message!"))
                  : ListView.builder(
                      controller: _scrollController,
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        final isMe = msg['senderId'] == currentUserId;
                        final dt = DateTime.tryParse(msg['timestamp'] ?? '') ?? DateTime.now();
                        return Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isMe ? Colors.lightBlue[100] : Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                Text(msg['text'] ?? ''),
                                Text(
                                  _formatTime(dt),
                                  style: const TextStyle(fontSize: 10, color: Colors.black54),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Chat input with star button for host
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Type your message',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) {
                        print('[BUZZ] TextField onSubmitted called');
                        _sendMessage();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Star button for host to select songs
                  if (isHost && _playlist.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.star, color: Colors.amber),
                      onPressed: () {
                        print('[BUZZ] Star button pressed');
                        _showSongSelectionModal();
                      },
                      tooltip: 'Select Song',
                    ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: () {
                      print('[BUZZ] Send button pressed');
                      _sendMessage();
                    },
                    tooltip: 'Send Message',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
