import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BuzzFeedbackScreen extends StatefulWidget {
  final String sessionId;
  const BuzzFeedbackScreen({Key? key, required this.sessionId}) : super(key: key);

  @override
  _BuzzFeedbackScreenState createState() => _BuzzFeedbackScreenState();
}

class _BuzzFeedbackScreenState extends State<BuzzFeedbackScreen> {
  int? _selectedVibeIndex;
  bool? _recommendation;
  String? userLastMessage;
  String? otherLastMessage;
  bool _loading = true;

  final List<String> _vibeEmojis = ['🥳', '❤️', '🤝', '🎉', '🎊', '✨'];
  late String currentUserId;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
    _fetchLastMessages();
  }

  Future<void> _fetchLastMessages() async {
    try {
      // Fetch session document
      final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
      if (sessionDocs.isEmpty) {
        setState(() {
          _loading = false;
          userLastMessage = null;
          otherLastMessage = null;
        });
        return;
      }
      final sessionDoc = sessionDocs.first;

      // Fetch latest messages for this session - limited
      final messages = await _cosmosService.find('buzz_messages', {'sessionId': widget.sessionId});
      messages.sort((a, b) {
        final at = a['timestamp'];
        final bt = b['timestamp'];
        if (at is String && bt is String) {
          return DateTime.parse(bt).compareTo(DateTime.parse(at));
        }
        return 0;
      });

      String? userMsg;
      String? otherMsg;
      for (var msg in messages.take(20)) {
        if (userMsg == null && msg['senderId'] == currentUserId) {
          userMsg = msg['text']?.toString();
        }
        if (otherMsg == null && msg['senderId'] != currentUserId) {
          otherMsg = msg['text']?.toString();
        }
        if (userMsg != null && otherMsg != null) {
          break;
        }
      }

      setState(() {
        userLastMessage = userMsg;
        otherLastMessage = otherMsg;
        _loading = false;
      });
    } catch (e) {
      print('Error fetching last messages: $e');
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _onDonePressed() async {
    if (_selectedVibeIndex == null) {
      _showValidationPopup('Please select a session vibe.');
      return;
    }
    if (_recommendation == null) {
      _showValidationPopup('Please provide a recommendation.');
      return;
    }

    try {
      // Save feedback entry with vibe & recommendation
      await _cosmosService.insertOne('buzz_session_feedback', {
        'sessionId': widget.sessionId,
        'userId': currentUserId,
        'emoji': _vibeEmojis[_selectedVibeIndex!],
        'recommend': _recommendation,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Update last message in session document and user's record
      final sessionDocs = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
      if (sessionDocs.isNotEmpty) {
        final sessionDoc = sessionDocs.first;
        final users = List<String>.from(sessionDoc['joined'] ?? []);
        final otherUserId = users.firstWhere((id) => id != currentUserId, orElse: () => '');

        // Update last message in the session doc (for UI next time)
        await _cosmosService.updateOne(
          'buzz_sessions',
          widget.sessionId,
          {
            'last_message': {
              'text': userLastMessage ?? '',
              'from': currentUserId,
              'timestamp': DateTime.now().toIso8601String(),
            }
          },
          extraHeaders: {'x-ms-partitionkey': '["${widget.sessionId}"]'},
        );

        // Optionally, save feedback about the other user, including the last message text
        if (otherUserId.isNotEmpty && userLastMessage != null && userLastMessage!.isNotEmpty) {
          await _cosmosService.insertOne('buzz_user_feedback', {
            'userId': otherUserId,
            'fromUserId': currentUserId,
            'text': userLastMessage,
            'timestamp': DateTime.now().toIso8601String(),
          });
        }
      }
    } catch (e) {
      print('Error saving feedback: $e');
    }

    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _showValidationPopup(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Incomplete'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  Widget _buildMessageBox(String title, String? message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(message ?? (_loading ? 'Loading...' : 'No message available'), style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildVibeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_vibeEmojis.length, (index) {
          return GestureDetector(
            onTap: () => setState(() => _selectedVibeIndex = index),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _selectedVibeIndex == index ? Colors.grey[300] : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text(_vibeEmojis[index], style: const TextStyle(fontSize: 28)),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildRecommendationBox() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Would you recommend this user for future Buzz?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => setState(() => _recommendation = true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _recommendation == true ? Colors.blue : Colors.white,
              foregroundColor: _recommendation == true ? Colors.white : Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 0,
            ),
            child: const Text('Recommend'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => setState(() => _recommendation = false),
            style: OutlinedButton.styleFrom(
              backgroundColor: _recommendation == false ? Colors.grey[300] : Colors.white,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              side: BorderSide(color: Colors.grey[400]!),
            ),
            child: const Text("Don't Recommend"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMessageBox('Your message', userLastMessage),
                    const SizedBox(height: 16),
                    _buildMessageBox('Their message', otherLastMessage),
                    const SizedBox(height: 32),
                    const Text('Session Vibe', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildVibeSelector(),
                    const SizedBox(height: 32),
                    _buildRecommendationBox(),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (userLastMessage != null && otherLastMessage != null) ? _onDonePressed : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (userLastMessage != null && otherLastMessage != null)
                              ? const Color(0xFFFF3DDC)
                              : Colors.grey,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                        child: const Text('Done', style: TextStyle(fontSize: 18, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
