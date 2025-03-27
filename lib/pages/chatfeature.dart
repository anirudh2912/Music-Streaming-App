import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LiveChatFeature extends StatefulWidget {
  final String roomId; // Dynamic room ID for unique chat rooms
  const LiveChatFeature({super.key, required this.roomId});

  @override
  State<LiveChatFeature> createState() => _LiveChatFeatureState();
}

class _LiveChatFeatureState extends State<LiveChatFeature> {
  final TextEditingController _messageController = TextEditingController();

  // Send message to Firestore
  void _sendMessage() async {
    if (_messageController.text.isEmpty) return;
    String username =
        FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous";

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.roomId) // Use dynamic roomId here
        .collection('messages')
        .add({
      'username': username,
      'message': _messageController.text,
      'timestamp': FieldValue.serverTimestamp(),
    });

    _messageController.clear();
  }

  // Display chat messages
  Widget _buildMessageList() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.roomId) // Use dynamic roomId here
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.builder(
          reverse: true,
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var message = snapshot.data!.docs[index];
            return _buildMessageItem(message);
          },
        );
      },
    );
  }

  // Build each message item
  Widget _buildMessageItem(QueryDocumentSnapshot message) {
    return Row(
      children: [
        const CircleAvatar(),
        const SizedBox(width: 8.0),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: message['username'] + ": ",
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: message['message'],
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500),
              )
            ],
          ),
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Chat')),
      body: Column(
        children: [
          Expanded(child: _buildMessageList()),
          _buildMessageInput(),
        ],
      ),
    );
  }

  // Message input field
  Widget _buildMessageInput() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: 'Type your message...',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_upward, color: Colors.blue),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}
