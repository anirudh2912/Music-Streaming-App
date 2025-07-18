import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class LiveChatFeature extends StatefulWidget {
  final String roomId;
  final String hostEmail;

  LiveChatFeature(
      {super.key,
      required this.roomId,
      required this.hostEmail}); // Removed 'const'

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
  final CosmosRestService _cosmosService = CosmosRestService();

  Future<void> _sendCoins(int amount) async {
    final senderEmail = FirebaseAuth.instance.currentUser?.email;
    final hostEmail = widget.hostEmail;

    if (senderEmail == null || amount <= 0) return;

    setState(() {
      isSending = true;
      showSuccess = false;
    });

    // Get sender and receiver docs
    final senderDocs =
        await _cosmosService.find('users', {'email': senderEmail});
    final receiverDocs =
        await _cosmosService.find('users', {'email': hostEmail});
    final senderDoc = senderDocs.isNotEmpty ? senderDocs.first : null;
    final receiverDoc = receiverDocs.isNotEmpty ? receiverDocs.first : null;
    int senderCoins = senderDoc?['coins'] ?? 0;
    int receiverCoins = receiverDoc?['coins'] ?? 0;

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

    // Update sender coins
    if (senderDoc != null && senderDoc['id'] != null) {
      await _cosmosService.updateOne('users', senderDoc['id'], {
        r'$inc': {'coins': -amount},
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${senderDoc['id']}"]'
      });
    }
    // Update receiver coins
    if (receiverDoc != null && receiverDoc['id'] != null) {
      await _cosmosService.updateOne('users', receiverDoc['id'], {
        r'$inc': {'coins': amount},
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${receiverDoc['id']}"]'
      });
    }

    // Update or insert coin transaction
    final coinDocs = await _cosmosService
        .find('coins', {'from': senderEmail, 'to': hostEmail});
    if (coinDocs.isNotEmpty) {
      final coinDoc = coinDocs.first;
      await _cosmosService.updateOne('coins', coinDoc['id'], {
        r'$inc': {'amount': amount},
        r'$set': {'lastSent': DateTime.now().toIso8601String()},
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${coinDoc['id']}"]'
      });
    } else {
      await _cosmosService.insertOne('coins', {
        'from': senderEmail,
        'to': hostEmail,
        'amount': amount,
        'lastSent': DateTime.now().toIso8601String(),
      });
    }

    setState(() {
      showSuccess = true;
    });

    await Future.delayed(const Duration(seconds: 2));
    Navigator.pop(context); // Close dialog

    _coinController.clear();
    setState(() => isSending = false);
  }

  void _sendMessage() async {
    if (_messageController.text.isEmpty) return;
    String username =
        FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous";

    await _cosmosService.insertOne('chats', {
      'roomId': widget.roomId,
      'username': username,
      'message': _messageController.text,
      'timestamp': DateTime.now().toIso8601String(),
    });

    _messageController.clear();
  }

  void _sendSticker(String stickerId) async {
    String username =
        FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous";

    await _cosmosService.insertOne('live_stickers', {
      'roomId': widget.roomId,
      'username': username,
      'stickerId': stickerId,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Widget _buildMessageList() {
    // TODO: Replace with FutureBuilder or polling for messages from CosmosDbService.
    return const Center(
        child: Text(
            'Message list goes here (implement with FutureBuilder/polling)'));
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
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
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
            const Text("Select a Sticker",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
            icon: const Icon(Icons.emoji_emotions,
                color: Colors.blueAccent), // Changed from Icons.sticker
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => _buildStickerPopup(),
              );
            },
          ),
          IconButton(
              icon: const Icon(Icons.attach_file, color: Colors.blueAccent),
              onPressed: () {}),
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
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              const Text("Send Coins",
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(width: 6),
                              Image.asset(coinImg, width: 24),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text("Support your favorite artist!",
                              style: TextStyle(color: Colors.grey)),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _coinController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: "Enter coins",
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 15),
                          if (isSending)
                            const CircularProgressIndicator()
                          else if (showSuccess)
                            const Text("🎉 Coins Sent!",
                                style: TextStyle(
                                    color: Colors.green, fontSize: 18))
                          else
                            ElevatedButton(
                              onPressed: () {
                                final int amount =
                                    int.tryParse(_coinController.text) ?? 0;
                                _sendCoins(amount);
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.purple),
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
                  const Text("Send Coins",
                      style: TextStyle(color: Colors.white)),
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

    // TODO: Replace with FutureBuilder or polling for coin balance from CosmosDbService.
    return const SizedBox();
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
