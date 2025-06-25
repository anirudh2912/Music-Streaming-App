import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LiveChatFeature extends StatefulWidget {
  final String roomId;
  final String hostEmail;

  LiveChatFeature({super.key, required this.roomId, required this.hostEmail}); // Removed 'const'

  @override
  State<LiveChatFeature> createState() => _LiveChatFeatureState();
}

class _LiveChatFeatureState extends State<LiveChatFeature> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _coinController = TextEditingController();
  String coinImg = "lib/assets/coin.png";
  // Define sticker assets (replace with your actual sticker image paths later)
  final List<Map<String, String>> stickers = [
    {'id': 'sticker1', 'path': 'lib/assets/sticker1.png'},
    {'id': 'sticker2', 'path': 'lib/assets/sticker2.png'},
    {'id': 'sticker3', 'path': 'lib/assets/sticker3.png'},
  ];

  bool isSending = false;
  bool showSuccess = false;

  Future<void> _sendCoins(int amount) async {
    final senderEmail = FirebaseAuth.instance.currentUser?.email;
    final hostEmail = widget.hostEmail;

    if (senderEmail == null || amount <= 0) return;

    setState(() {
      isSending = true;
      showSuccess = false;
    });

    final firestore = FirebaseFirestore.instance;

    try {
      await firestore.runTransaction((transaction) async {
        final senderRef = firestore.collection("users").doc(senderEmail);
        final receiverRef = firestore.collection("users").doc(hostEmail);

        final senderSnap = await transaction.get(senderRef);
        final receiverSnap = await transaction.get(receiverRef);

        int senderCoins = senderSnap['coins'] ?? 0;
        int receiverCoins = receiverSnap.exists ? receiverSnap['coins'] ?? 0 : 0;

        if (senderCoins < amount) {
          setState(() => isSending = false);
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text("Not enough coins"),
              content: const Text("You don’t have enough coins. Please buy more."),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("OK"),
                )
              ],
            ),
          );
          return;
        }

        // Update sender and receiver coin balance
        transaction.update(senderRef, {'coins': senderCoins - amount});
        if (receiverSnap.exists) {
          transaction.update(receiverRef, {'coins': receiverCoins + amount});
        } else {
          transaction.set(receiverRef, {'coins': amount});
        }

        // Save/update transaction in 'coins' collection
        final coinDocRef = firestore.collection('coins').doc("${senderEmail}_to_$hostEmail");
        final coinDocSnap = await transaction.get(coinDocRef);
        if (coinDocSnap.exists) {
          int existingAmount = coinDocSnap['amount'];
          transaction.update(coinDocRef, {
            'amount': existingAmount + amount,
            'lastSent': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.set(coinDocRef, {
            'from': senderEmail,
            'to': hostEmail,
            'amount': amount,
            'lastSent': FieldValue.serverTimestamp(),
          });
        }
      });

      setState(() {
        showSuccess = true;
      });

      await Future.delayed(const Duration(seconds: 2));
      Navigator.pop(context); // Close dialog
    } catch (e) {
      print("Transaction failed: $e");
    }

    _coinController.clear();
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

  void _sendSticker(String stickerId) async {
    String username = FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous";

    await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.roomId)
        .collection('stickers')
        .add({
      'username': username,
      'stickerId': stickerId,
      'timestamp': FieldValue.serverTimestamp(),
    });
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

  Widget _buildStickerPopup() {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Select a Sticker", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: stickers.map((sticker) {
                return GestureDetector(
                  onTap: () {
                    _sendSticker(sticker['id']!);
                    Navigator.pop(context); // Close the sticker popup
                  },
                  child: Image.asset(
                    sticker['path']!,
                    width: 60,
                    height: 60,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.emoji_emotions, color: Colors.blueAccent), // Changed from Icons.sticker
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => _buildStickerPopup(),
              );
            },
          ),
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
                builder: (_) => StatefulBuilder(
                  builder: (context, setState) => Dialog(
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
                          if (isSending)
                            const CircularProgressIndicator()
                          else if (showSuccess)
                            const Text("🎉 Coins Sent!", style: TextStyle(color: Colors.green, fontSize: 18))
                          else
                            ElevatedButton(
                              onPressed: () {
                                final int amount = int.tryParse(_coinController.text) ?? 0;
                                _sendCoins(amount);
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
                              child: const Text("Send"),
                            ),
                        ],
                      ),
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

  Widget _buildCoinBalance() {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return const SizedBox();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection("users").doc(email).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) return const SizedBox();
        int coins = snapshot.data!['coins'] ?? 0;

        return Align(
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
                  "$coins",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F2F),
      appBar: AppBar(
        title: const Text('Live Chat'),
        actions: [_buildCoinBalance()],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessageList()),
          _buildMessageInput(),
        ],
      ),
    );
  }
}