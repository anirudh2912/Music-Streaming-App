import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LiveChatFeature extends StatefulWidget {
  final String roomId;
  final String hostEmail;

  const LiveChatFeature({super.key, required this.roomId, required this.hostEmail});

  @override
  State<LiveChatFeature> createState() => _LiveChatFeatureState();
}

class _LiveChatFeatureState extends State<LiveChatFeature> with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _coinController = TextEditingController();
  String coinImg = "lib/assets/coin.png";

  int myCoins = 0;
  bool isSending = false;

  @override
  void initState() {
    super.initState();
    _getMyCoins();
  }

  void _getMyCoins() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email != null) {
      var doc = await FirebaseFirestore.instance.collection("users").doc(email).get();
      if (doc.exists && doc.data()!.containsKey('coins')) {
        setState(() {
          myCoins = doc['coins'];
        });
      }
    }
  }

  Future<void> _sendCoins(int amount) async {
    final senderEmail = FirebaseAuth.instance.currentUser?.email;
    final hostEmail = widget.hostEmail;

    if (senderEmail == null || amount <= 0 || amount > myCoins) return;

    setState(() => isSending = true);

    // Update Firestore in a transaction
    final firestore = FirebaseFirestore.instance;
    await firestore.runTransaction((transaction) async {
      final senderRef = firestore.collection("users").doc(senderEmail);
      final receiverRef = firestore.collection("users").doc(hostEmail);

      final senderSnap = await transaction.get(senderRef);
      final receiverSnap = await transaction.get(receiverRef);

      int senderCoins = senderSnap['coins'];
      int receiverCoins = receiverSnap['coins'];

      if (senderCoins >= amount) {
        transaction.update(senderRef, {'coins': senderCoins - amount});
        transaction.update(receiverRef, {'coins': receiverCoins + amount});
      }
    });

    _getMyCoins(); // refresh balance
    _coinController.clear();

    await Future.delayed(Duration(milliseconds: 800)); // simulate animation
    setState(() => isSending = false);
  }

  void _sendMessage() async {
    if (_messageController.text.isEmpty) return;
    String username = FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous";

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.roomId)
        .collection('messages')
        .add({
      'username': username,
      'message': _messageController.text,
      'timestamp': FieldValue.serverTimestamp(),
    });

    _messageController.clear();
  }

  Widget _buildMessageList() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.roomId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, AsyncSnapshot snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return ListView.builder(
          reverse: true,
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var message = snapshot.data.docs[index];
            return _buildMessageItem(message);
          },
        );
      },
    );
  }

  Widget _buildMessageItem(dynamic message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      child: Row(
        children: [
          const CircleAvatar(),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: "${message['username']}: ",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: message['message'],
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.attach_file, color: Colors.blueAccent), onPressed: () {}),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: const Color(0xFF2E2E5B),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: "Message...",
                        border: InputBorder.none,
                        hintStyle: TextStyle(color: Colors.white54),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  CircleAvatar(
                    backgroundColor: Colors.pink,
                    child: IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(Icons.arrow_upward, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                builder: (_) => Dialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Text("Send Coins", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 6),
                            Image.asset(coinImg, width: 24),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text("Support your favorite artist!", style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _coinController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: "Enter coins",
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 15),
                        isSending
                            ? const CircularProgressIndicator()
                            : ElevatedButton(
                                onPressed: () {
                                  final int amount = int.tryParse(_coinController.text) ?? 0;
                                  Navigator.pop(context);
                                  _sendCoins(amount);
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
                                child: const Text("Send"),
                              ),
                      ],
                    ),
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2E2E5B),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Text("Send Coins", style: TextStyle(color: Colors.white)),
                  const SizedBox(width: 4),
                  Image.asset(coinImg, width: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F2F),
      appBar: AppBar(title: const Text('Live Chat')),
      body: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1A0A33),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(coinImg, width: 20),
                  const SizedBox(width: 4),
                  Text(
                    "$myCoins",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _buildMessageList()),
          _buildMessageInput(),
        ],
      ),
    );
  }
}
