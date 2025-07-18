import 'dart:async';
import 'package:flutter/material.dart';
import 'buzz_feedback_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/tabbed_homepage.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:websonix/pages/tabs2.dart';

class BuzzCuratedPage extends StatelessWidget {
  final String sessionId;
  final String? controllerId;
  final String currentUserId;
  final int initialTimeLeft;
  const BuzzCuratedPage(
      {super.key,
      required this.sessionId,
      this.controllerId,
      required this.currentUserId,
      required this.initialTimeLeft});
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('BuzzCuratedPage Placeholder')));
}

class BuzzSessionScreen extends StatefulWidget {
  final String sessionId;
  const BuzzSessionScreen({Key? key, required this.sessionId})
      : super(key: key);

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
  Map<String, dynamic>? currentSong;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isAdvancingSong = false;
  String? controllerId;
  Map<String, dynamic>? controlRequest;
  final CosmosRestService _cosmosService = CosmosRestService();

  // 1. Polling for document changes instead of listenToDocument
  late Timer _currentSongTimer;
  late Timer _playlistTimer;
  late Timer _controlFieldsTimer;
  late Timer _isPlayingTimer;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    startTimer();
    _listenToEndChat();

    // Wait for playlist logic to complete before setting up listeners
    _setupPlaylistLogic().then((_) {
      // Poll for current song every 2 seconds
      _currentSongTimer =
          Timer.periodic(const Duration(seconds: 2), (_) => _pollCurrentSong());
      // Poll for control fields every 2 seconds
      _controlFieldsTimer = Timer.periodic(
          const Duration(seconds: 2), (_) => _pollControlFields());
      // Poll for isPlaying every 2 seconds
      _isPlayingTimer =
          Timer.periodic(const Duration(seconds: 2), (_) => _pollIsPlaying());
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
    await _cosmosService.insertOne('buzz_messages', {
      'sessionId': widget.sessionId,
      'text': text,
      'senderId': currentUserId,
      'timestamp': DateTime.now().toIso8601String(),
    });
    if (customText != null) {
      final sessionDocs =
          await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
      if (sessionDocs.isNotEmpty) {
        final sessionDoc = sessionDocs.first;
        await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
          r'$set': {
            'lastMessage': {
              'text': text,
              'senderId': currentUserId,
              'timestamp': DateTime.now().toIso8601String(),
            }
          }
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${sessionDoc['id']}"]'
        });
        final users = List<String>.from(sessionDoc['users'] ?? []);
        final matchedUserId =
            users.firstWhere((id) => id != currentUserId, orElse: () => '');
        if (matchedUserId.isNotEmpty) {
          final userDocs =
              await _cosmosService.find('users', {'uid': matchedUserId});
          if (userDocs.isNotEmpty) {
            final userDoc = userDocs.first;
            await _cosmosService.updateOne('users', userDoc['id'], {
              r'$set': {
                'lastBuzzMessage': {
                  'text': text,
                  'from': currentUserId,
                  'timestamp': DateTime.now().toIso8601String(),
                }
              }
            }, extraHeaders: {
              'x-ms-documentdb-partitionkey': '["${userDoc['id']}"]'
            });
          }
        }
      }
    }
    if (customText == null) {
      _controller.clear();
    }
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.hourglass_top, size: 40, color: Colors.black),
                const SizedBox(height: 8),
                const Text('Time out',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 16),
                const Text(
                  'Send your Last Message',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: Colors.black),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: popupInputController,
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: 'Type your Last message',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 15),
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
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                    child: const Text('Send',
                        style: TextStyle(fontSize: 16, color: Colors.white)),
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
    } else {
      return '';
    }
    final hour = dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'pm' : 'am';
    return '$hour:$minute $ampm';
  }

  void _listenToEndChat() {
    // TODO: Implement polling or a custom stream for session end detection with CosmosDbService if needed.
  }

  void _endChatForBoth() async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {'ended': true}
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${sessionDoc['id']}"]'
      });
    }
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
    _audioPlayer.dispose();
    _currentSongTimer.cancel();
    _controlFieldsTimer.cancel();
    _isPlayingTimer.cancel();
    super.dispose();
  }

  Future<void> _cleanupSession() async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      final updateKey = 'active.$currentUserId';
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {updateKey: false},
        r'$pull': {'joined': currentUserId},
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${sessionDoc['id']}"]'
      });
    }
  }

  // Remove the second _navigateToFeedback and _sendMessage methods (lines 351-361 and 362-381)

  String _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('ipfs://')) {
      return 'https://ipfs.io/ipfs/' + url.substring(7);
    }
    return url;
  }

  // --- 3. Fix playlist mapping ---
  Future<void> _setupPlaylistLogic() async {
    // Determine if this user is the host (first in users array)
    final sessionDoc =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    final data = sessionDoc.first['users'] as List<dynamic>?;
    _isHost = data?.isNotEmpty ?? false && data![0] == currentUserId;

    // On session start, set controllerId: null so no one has control
    if (sessionDoc.first['controllerId'] != null) {
      await _cosmosService.updateOne('buzz_sessions', sessionDoc.first['id'], {
        'controllerId': null,
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${sessionDoc.first['id']}"]'
      });
    }

    // Always reset playlist and song state when entering chat (everyone)
    await _cosmosService.updateOne('buzz_sessions', sessionDoc.first['id'], {
      'playlist': [],
      'currentSong': null,
      'currentSongIndex': 0,
      'isPlaying': false,
    }, extraHeaders: {
      'x-ms-documentdb-partitionkey': '["${sessionDoc.first['id']}"]'
    });

    // Host sets new playlist and first song
    if (_isHost) {
      final snap = await _cosmosService.find('nfts', {});
      final songs = snap.cast<Map<String, dynamic>>().toList();
      if (songs.isNotEmpty) {
        await _cosmosService
            .updateOne('buzz_sessions', sessionDoc.first['id'], {
          'playlist': songs,
          'currentSongIndex': 0,
          'currentSong': {
            'title': songs[0]['metadata']['name'],
            'artist':
                songs[0]['metadata']['artist'] ?? songs[0]['artist'] ?? '',
            'coverUrl': songs[0]['metadata']['coverUrl'] ??
                songs[0]['coverUrl'] ??
                songs[0]['metadata']['image'] ??
                '',
            'audioUrl': songs[0]['musicFileUrl'],
            'startedAt': null,
          },
          'isPlaying': true,
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${sessionDoc.first['id']}"]'
        });
        // Now set startedAt to now to trigger playback
        await _cosmosService
            .updateOne('buzz_sessions', sessionDoc.first['id'], {
          'currentSong.startedAt': DateTime.now().toUtc().toIso8601String(),
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${sessionDoc.first['id']}"]'
        });
      }
    }

    // Always keep local playlist in sync (polling)
    _playlistTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      final doc =
          await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
      final data = doc.first;
      final pl = data['playlist'] as List<dynamic>?;
      _playlist = pl?.map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
      _currentSongIndex = data['currentSongIndex'] ?? 0;
    });
  }

  // --- 4. Fix TextButton.icon usage ---
  // In AppBar actions, replace:
  // TextButton.icon(
  //   icon: Icon(Icons.stop_circle, color: Colors.black),
  //   label: Text('End', ...),
  //   ...
  //   child: Text('End Chat', ...),
  // )
  // with:
  // TextButton.icon(
  //   icon: Icon(Icons.stop_circle, color: Colors.black),
  //   label: Text('End Chat', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
  //   onPressed: () async {
  //     final confirm = await showDialog<bool>(
  //       context: context,
  //       builder: (context) => AlertDialog(
  //         title: Text('End Chat?'),
  //         content: Text('Are you sure you want to end this chat for both users?'),
  //         actions: [
  //           TextButton(
  //             onPressed: () => Navigator.of(context).pop(false),
  //             child: Text('Cancel'),
  //           ),
  //           TextButton(
  //             onPressed: () => Navigator.of(context).pop(true),
  //             child: Text('End'),
  //           ),
  //         ],
  //       ),
  //     );
  //     if (confirm == true) {
  //       _endChatForBoth();
  //     }
  //   },
  // ),

  Future<void> _togglePlayPause() async {
    final isPlaying = _audioPlayer.state == PlayerState.playing;
    await _cosmosService.updateOne('buzz_sessions', widget.sessionId, {
      'isPlaying': !isPlaying,
      'paused': isPlaying,
    }, extraHeaders: {
      'x-ms-documentdb-partitionkey': '["${widget.sessionId}"]'
    });
  }

  Future<void> _playNextSong() async {
    if (_currentSongIndex + 1 < _playlist.length) {
      final nextSong = _playlist[_currentSongIndex + 1];
      await _cosmosService.updateOne('buzz_sessions', widget.sessionId, {
        'currentSong': {
          'title': nextSong['metadata']['name'],
          'artist': nextSong['metadata']['artist'] ?? nextSong['artist'] ?? '',
          'coverUrl': nextSong['metadata']['coverUrl'] ??
              nextSong['coverUrl'] ??
              nextSong['metadata']['image'] ??
              '',
          'audioUrl': nextSong['musicFileUrl'],
          'startedAt': DateTime.now().toUtc().toIso8601String(),
        },
        'currentSongIndex': _currentSongIndex + 1,
        'isPlaying': true,
        'paused': false,
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.sessionId}"]'
      });
    }
  }

  Future<void> _playPreviousSong() async {
    if (_currentSongIndex > 0) {
      final prevSong = _playlist[_currentSongIndex - 1];
      await _cosmosService.updateOne('buzz_sessions', widget.sessionId, {
        'currentSong': {
          'title': prevSong['metadata']['name'],
          'artist': prevSong['metadata']['artist'] ?? prevSong['artist'] ?? '',
          'coverUrl': prevSong['metadata']['coverUrl'] ??
              prevSong['coverUrl'] ??
              prevSong['metadata']['image'] ??
              '',
          'audioUrl': prevSong['musicFileUrl'],
          'startedAt': DateTime.now().toUtc().toIso8601String(),
        },
        'currentSongIndex': _currentSongIndex - 1,
        'isPlaying': true,
        'paused': false,
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.sessionId}"]'
      });
    }
  }

  Future<void> _forcePlaybackIfNeeded() async {
    final doc =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    final data = doc.first['currentSong'] as Map<String, dynamic>?;
    final paused = doc.first['paused'] == true;
    final audioUrl = data?['audioUrl'];
    final startedAt = data?['startedAt'];
    if (audioUrl != null && startedAt != null && !paused) {
      final startedAtDate = (startedAt is DateTime)
          ? startedAt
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

  // Add polling methods to resolve linter errors
  void _pollCurrentSong() async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    if (sessionDocs.isNotEmpty) {
      final data = sessionDocs.first;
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
              final startedAtDate = (startedAt is DateTime)
                  ? startedAt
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
        setState(() {
          currentSong = null;
        });
        await _audioPlayer.stop();
      }
    }
  }

  void _pollControlFields() async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    if (sessionDocs.isNotEmpty) {
      final data = sessionDocs.first;
      controllerId = data['controllerId'] as String?;
      controlRequest = data['controlRequest'] as Map<String, dynamic>?;
      setState(() {});
    }
  }

  void _pollIsPlaying() async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    if (sessionDocs.isNotEmpty) {
      final data = sessionDocs.first;
      final isPlaying = data['isPlaying'];
      if (isPlaying == null) return;
      if (isPlaying && _audioPlayer.state != PlayerState.playing) {
        await _audioPlayer.resume();
      } else if (!isPlaying && _audioPlayer.state == PlayerState.playing) {
        await _audioPlayer.pause();
      }
    }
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
        title: const Text('Buzz Session',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          TextButton.icon(
            icon: Icon(Icons.stop_circle, color: Colors.black),
            label: Text('End Chat',
                style: TextStyle(
                    color: Colors.black, fontWeight: FontWeight.bold)),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('End Chat?'),
                  content: Text(
                      'Are you sure you want to end this chat for both users?'),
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
            if (controlRequest != null &&
                controlRequest!['status'] == 'pending')
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        controlRequest!['from'] == currentUserId
                            ? 'You have requested control. Waiting for approval...'
                            : 'User sent you request to access the Buzz.',
                        style: const TextStyle(
                            color: Colors.black, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      if (((controllerId == null ||
                              controllerId == currentUserId)) &&
                          controlRequest!['from'] != currentUserId)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: () async {
                                await _cosmosService.updateOne(
                                    'buzz_sessions', widget.sessionId, {
                                  'controlRequest': null,
                                  'controllerId': controlRequest!['from'],
                                },
                                    extraHeaders: {
                                      'x-ms-documentdb-partitionkey':
                                          '["${widget.sessionId}"]'
                                    });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 10),
                              ),
                              child: const Text('Accept',
                                  style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 16),
                            ElevatedButton(
                              onPressed: () async {
                                await _cosmosService.updateOne(
                                    'buzz_sessions', widget.sessionId, {
                                  'controlRequest': null,
                                },
                                    extraHeaders: {
                                      'x-ms-documentdb-partitionkey':
                                          '["${widget.sessionId}"]'
                                    });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 10),
                              ),
                              child: const Text('Reject',
                                  style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      if ((controllerId != null &&
                              controllerId != currentUserId) &&
                          controlRequest!['from'] == currentUserId)
                        const Text('Pending approval...',
                            style: TextStyle(color: Colors.black)),
                    ],
                  ),
                ),
              ),
            if (currentSong != null) ...[
              Container(
                margin: const EdgeInsets.only(
                    top: 12, left: 12, right: 12, bottom: 4),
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
                          if ((url == null || url.isEmpty) &&
                              currentSong?['metadata'] != null) {
                            url = currentSong?['metadata']['image'] as String?;
                          }
                          url = _resolveImageUrl(url);
                          if (url.isNotEmpty) {
                            return Image.network(
                              url,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                color: Colors.blue[100],
                                child: const Icon(Icons.music_note,
                                    size: 32, color: Colors.blue),
                              ),
                            );
                          } else {
                            return Container(
                              color: Colors.blue[100],
                              child: const Icon(Icons.music_note,
                                  size: 32, color: Colors.blue),
                            );
                          }
                        })(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Song Name',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(height: 2),
                          Text('Artist name',
                              style: TextStyle(
                                  fontSize: 13, color: Colors.black54)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00CFFF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.hourglass_top,
                              size: 16, color: Colors.black),
                          const SizedBox(width: 4),
                          Text('$minutes:$seconds',
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                itemCount:
                    0, // Placeholder, will be updated with actual message fetching
                itemBuilder: (context, index) {
                  return Center(
                      child:
                          CircularProgressIndicator()); // Placeholder for message loading
                },
              ),
            ),
            if (isController)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: Icon(Icons.skip_previous, color: Colors.black),
                    onPressed: _playlist.isNotEmpty && _currentSongIndex > 0
                        ? _playPreviousSong
                        : null,
                  ),
                  IconButton(
                    icon: Icon(
                        _audioPlayer.state == PlayerState.playing
                            ? Icons.pause
                            : Icons.play_arrow,
                        color: Colors.black),
                    onPressed: _togglePlayPause,
                  ),
                  IconButton(
                    icon: Icon(Icons.skip_next, color: Colors.black),
                    onPressed: _playlist.isNotEmpty &&
                            _currentSongIndex < _playlist.length - 1
                        ? _playNextSong
                        : null,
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
                      icon: const Icon(Icons.arrow_upward_rounded,
                          color: Colors.black),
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
}
