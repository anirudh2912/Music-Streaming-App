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

  String coin = "lib/assets/coin.png";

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
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              decoration: BoxDecoration(
                color: Color(0xFF1A0A33), // Dark purple
                borderRadius: BorderRadius.circular(10),
              ),
              padding: EdgeInsets.all(8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(coin), // image of coin
                  SizedBox(width: 4),
                  Text(
                    "200",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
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

  // Message input field
  Widget _buildMessageInput() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.attach_file,
                color: Color.fromRGBO(122, 122, 255, 1)),
            onPressed: () {},
          ),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Color(0xFF2E2E5B), // Purple background
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: "Message...",
                        hintStyle: TextStyle(color: Colors.white70),
                        border: InputBorder.none,
                      ),
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  // Send Button
                  CircleAvatar(
                    backgroundColor: Colors.pink,
                    child: IconButton(
                        onPressed: _sendMessage,
                        icon: Icon(Icons.arrow_upward, color: Colors.white,)),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 5,
          ),
          GestureDetector(
            onTap: () {
              showDialog(

                  context: context,
                  builder: (context) {
                    return Dialog(
                     shape: Border(),
                      backgroundColor: Colors.white,
                      child: Container(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Send Coins ",
                                  style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600),
                                ),
                                Image.asset(coin) // image of coin
                              ],
                            ),
                            SizedBox(height: 5),
                            Text(
                              "Send coins to your favorite Artist",
                              style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400),
                            ),
                            SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    decoration: InputDecoration(
                                      hintText: "Enter amount",
                                      border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(19)),
                                    ),
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                SizedBox(
                                  width: 5,
                                ),
                                Icon(Icons.monetization_on,
                                    color: Colors.amber),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  });
            },
            child: Container(
              decoration: BoxDecoration(
                color: Color(0xFF2E2E5B), // Dark purple
                borderRadius: BorderRadius.circular(20),
              ),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Text(
                    "Send Coins",
                    style: TextStyle(color: Colors.white),
                  ),
                  SizedBox(width: 4),
                  Image.asset(coin) // image of coin
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
