import 'dart:async';

import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'buzz_waiting_screen.dart';
import 'package:websonix/pages/tabs2.dart';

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
  List<String> _genres = [];
  bool _loadingGenres = true;
  bool chatEnded = false;
  StreamSubscription? _sessionSub; // No DocumentSnapshot in Mongo
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final ids = [currentUserId, widget.matchedUserId]..sort();
    sessionId = 'session_${ids[0]}_${ids[1]}';
    _startHeartbeat();
    _listenToBuzzScreenStatus();
    _fetchLastMessage();
    _fetchGenres();
  }

  Future<void> _fetchLastMessage() async {
    try {
      final userDocs = await _cosmosService.find('users', {'uid': widget.matchedUserId});
      if (userDocs.isNotEmpty) {
        final lastMsg = userDocs.first['lastBuzzMessage'];
        if (lastMsg != null) {
          setState(() {
            lastMessage = Map<String, dynamic>.from(lastMsg);
          });
        } else {
          setState(() {
            lastMessage = null;
          });
        }
      } else {
        setState(() {
          lastMessage = null;
        });
      }
    } catch (e) {
      print('Error fetching last message: $e');
      setState(() {
        lastMessage = null;
      });
    }
  }

  void _fetchGenres() async {
    setState(() => _loadingGenres = true);
    try {
      final userDocs = await _cosmosService.find('users', {'uid': widget.matchedUserId});
      if (userDocs.isNotEmpty) {
        final data = userDocs.first['preferences'] as Map<String, dynamic>? ?? {};
        final genres = (data['selectedGenres'] as List<dynamic>?)?.cast<String>() ?? [];
        setState(() {
          _genres = genres;
          _loadingGenres = false;
        });
      } else {
        setState(() {
          _genres = [];
          _loadingGenres = false;
        });
      }
    } catch (e) {
      setState(() {
        _genres = [];
        _loadingGenres = false;
      });
    }
  }

  void _endChatForBoth() async {
    final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {'ended': true}
      }, extraHeaders: {
        'x-ms-partitionkey': '["${sessionDoc['id']}"]'
      });
    }
  }

  void _showChatEndedDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Chat Ended'),
        content: const Text('This chat has been ended by one of the users.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _stopHeartbeat();
    super.dispose();
  }

  void _startHeartbeat() {
    _sendHeartbeat();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 10), (_) => _sendHeartbeat());
  }

  void _stopHeartbeat() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      final updateKey = 'onJoinBuzzScreen.$currentUserId';
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {updateKey: null},
      });
    }
  }

  void _sendHeartbeat() async {
    final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
    if (sessionDocs.isNotEmpty) {
      final sessionDoc = sessionDocs.first;
      final updateKey = 'onJoinBuzzScreen.$currentUserId';
      await _cosmosService.updateOne('buzz_sessions', sessionDoc['id'], {
        r'$set': {updateKey: DateTime.now().toIso8601String()},
      });
    }
  }

  void _listenToBuzzScreenStatus() {
    Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      try {
        final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': sessionId});
        if (sessionDocs.isEmpty) return;

        final sessionData = sessionDocs.first;
        final now = DateTime.now();
        final updatedStatus = <String, dynamic>{};

        for (final userId in [currentUserId, widget.matchedUserId]) {
          final statusKey = 'onJoinBuzzScreen.$userId';
          final lastActiveStr = sessionData[statusKey]?.toString();

          if (lastActiveStr != null) {
            final lastActive = DateTime.tryParse(lastActiveStr);
            if (lastActive != null) {
              final isActive = now.difference(lastActive).inSeconds < 25; // 5s grace period
              updatedStatus[userId] = isActive ? lastActive : null;
            }
          }
        }

        if (mounted) {
          setState(() {
            activeStatus = updatedStatus;
          });
        }
      } catch (e) {
        print('[BUZZ][ERROR] Error checking status: $e');
      }
    });
  }

  Widget buildUserStatus(String userId, String label) {
    final dynamic ts = activeStatus[userId];
    bool isActive = false;

    if (ts == null) {
      isActive = false;
    } else {
      DateTime? lastActive;
      if (ts is DateTime) {
        lastActive = ts;
      }
      if (lastActive != null) {
        isActive = DateTime.now().difference(lastActive).inSeconds < 20;
      }
    }

    return Row(
      children: [
        Icon(Icons.circle, color: isActive ? Colors.green : Colors.red, size: 14),
        const SizedBox(width: 6),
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
            icon: const Icon(Icons.stop_circle, color: Colors.red, size: 28),
            tooltip: 'End Chat',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('End Chat?'),
                  content: const Text('Are you sure you want to end this chat for both users?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('End'),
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
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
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
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 2),
                ),
                const SizedBox(height: 8),
                // Hourglass icon and 15:00 Min
                Column(
                  children: const [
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
                    const SizedBox(width: 24),
                    buildUserStatus(widget.matchedUserId,
                        widget.userName.isNotEmpty ? widget.userName : "Other"),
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
                  backgroundImage: const AssetImage('lib/assets/profile.png'),
                  onBackgroundImageError: (_, __) {},
                  child: Icon(Icons.person, size: 36, color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),
                // Name
                Text(
                  (widget.userName.isNotEmpty ? widget.userName : 'Raj'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                ),
                const SizedBox(height: 4),
                const Text(
                  'is recommended based on your interests.',
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                // Tags
                _loadingGenres
                    ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                    : _genres.isEmpty
                        ? const Text('No genres set', style: TextStyle(fontSize: 11, color: Colors.black54))
                        : Wrap(
                            spacing: 8,
                            children: _genres
                                .take(3)
                                .map((genre) => Chip(
                                      label: Text('#${genre.toLowerCase()}'),
                                      backgroundColor: const Color(0xFFE3E3E3),
                                    ))
                                .toList(),
                          ),
                // Last message from previous session
                if (lastMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE0E0E0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.format_quote, color: Colors.grey[600], size: 20),
                            const SizedBox(width: 8),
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
                        const SizedBox(height: 8),
                        Text(
                          lastMessage!['text'] ?? '',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE0E0E0)),
                    ),
                    child: const Text(
                      'No feedback from previous users yet.',
                      style: TextStyle(fontSize: 14, color: Colors.black, fontStyle: FontStyle.italic),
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
                      backgroundColor: const Color(0xFF1976D2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFBDBDBD)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
