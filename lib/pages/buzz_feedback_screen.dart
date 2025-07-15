import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
// import 'package:webs/pages/dashboard/dashboard_artist.dart';

class BuzzFeedbackScreen extends StatefulWidget {
  final String sessionId;
  const BuzzFeedbackScreen({Key? key, required this.sessionId})
      : super(key: key);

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

  void _fetchLastMessages() async {
    final sessionDocs =
        await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
    if (sessionDocs.isEmpty) return;
    final sessionDoc = sessionDocs.first;
    final messages = await _cosmosService
        .find('buzz_messages', {'sessionId': widget.sessionId});
    messages.sort((a, b) {
      final at = a['timestamp'];
      final bt = b['timestamp'];
      if (at is String && bt is String) {
        return DateTime.parse(bt).compareTo(DateTime.parse(at));
      }
      return 0;
    });
    final limitedMessages = messages.take(20).toList();
    String? userMsg;
    String? otherMsg;
    for (var data in limitedMessages) {
      if (userMsg == null && data['senderId'] == currentUserId) {
        userMsg = data['text'] ?? '';
      }
      if (otherMsg == null && data['senderId'] != currentUserId) {
        otherMsg = data['text'] ?? '';
      }
      if (userMsg != null && otherMsg != null) break;
    }
    setState(() {
      userLastMessage = userMsg;
      otherLastMessage = otherMsg;
      _loading = false;
    });
  }

  void _onDonePressed() async {
    if (_selectedVibeIndex == null) {
      _showValidationPopup('Please select a session vibe.');
      return;
    }
    if (_recommendation == null) {
      _showValidationPopup('Please provide a recommendation.');
      return;
    }
    // Store feedback about the other user for future sessions
    try {
      // Save emoji and recommendation to session feedback (CosmosDB)
      await _cosmosService.insertOne('buzz_session_feedback', {
        'sessionId': widget.sessionId,
        'userId': currentUserId,
        'emoji': _vibeEmojis[_selectedVibeIndex!],
        'recommend': _recommendation,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Fetch the matched userId (the other user in the session)
      final sessionDocs =
          await _cosmosService.find('buzz_sessions', {'_id': widget.sessionId});
      final sessionData = sessionDocs.isNotEmpty ? sessionDocs.first : {};
      final joined = List<String>.from(sessionData['joined'] ?? []);
      final matchedUserId =
          joined.firstWhere((id) => id != currentUserId, orElse: () => '');
      if (matchedUserId.isNotEmpty &&
          userLastMessage != null &&
          userLastMessage!.isNotEmpty) {
        await _cosmosService.insertOne('buzz_feedback_about_user', {
          'userId': matchedUserId,
          'fromUserId': currentUserId,
          'text': userLastMessage,
          'timestamp': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      print('Error saving feedback about user: $e');
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showValidationPopup(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Incomplete'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMessageBox('Your message', userLastMessage),
              const SizedBox(height: 16),
              _buildMessageBox(
                  'Their message',
                  otherLastMessage ??
                      (_loading
                          ? 'Loading...'
                          : 'Waiting for their message...')),
              const SizedBox(height: 32),
              const Text('Session Vibe',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              _buildVibeSelector(),
              const SizedBox(height: 32),
              _buildRecommendationBox(),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      (userLastMessage == null || otherLastMessage == null)
                          ? null
                          : _onDonePressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF3DDC),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('Done',
                      style: TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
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
          Text(title,
              style: TextStyle(
                  color: Colors.grey[600], fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            message ?? 'Loading...',
            style: const TextStyle(fontSize: 16, color: Colors.black),
          ),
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
                color: _selectedVibeIndex == index
                    ? Colors.grey[300]
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text(_vibeEmojis[index],
                  style: const TextStyle(fontSize: 28)),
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
              backgroundColor:
                  _recommendation == true ? Colors.blue : Colors.white,
              foregroundColor:
                  _recommendation == true ? Colors.white : Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Colors.blue),
              ),
              elevation: 0,
            ),
            child: const Text('Recommend'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => setState(() => _recommendation = false),
            style: OutlinedButton.styleFrom(
              backgroundColor:
                  _recommendation == false ? Colors.grey[300] : Colors.white,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              side: BorderSide(color: Colors.grey[400]!),
            ),
            child: const Text("Don't Recommend"),
          ),
        ],
      ),
    );
  }
}
