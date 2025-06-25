import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'live_stream_screen.dart'; // For the Gift class
import 'floating_gift_picker.dart';

class VirtualGiftScreen extends StatefulWidget {
  final String roomId;
  final List<Gift> availableGifts;

  const VirtualGiftScreen({
    Key? key,
    required this.roomId,
    required this.availableGifts,
  }) : super(key: key);

  @override
  State<VirtualGiftScreen> createState() => _VirtualGiftScreenState();
}

class _VirtualGiftScreenState extends State<VirtualGiftScreen> {
  bool _showGiftPicker = false;

  Future<void> _sendGift(Gift gift) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in to send a gift.')),
      );
      return;
    }
    final username = user.displayName ?? 'Anonymous';
    await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.roomId)
        .collection('gifts')
        .add({
          'senderName': username,
          'icon': gift.icon,
          'coins': gift.coins,
          'timestamp': FieldValue.serverTimestamp(),
        });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'You sent a ${gift.icon.split('/').last.split('.').first}!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('🎁', style: TextStyle(fontSize: 24)),
            SizedBox(width: 8),
            Text(
              'Virtual gifts',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream:
                      FirebaseFirestore.instance
                          .collection('live_rooms')
                          .doc(widget.roomId)
                          .collection('gifts')
                          .orderBy('timestamp', descending: true)
                          .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      // Show dummy data for UI preview if no real gifts are present
                      final dummyGifts = _getDummyGifts();
                      return ListView.builder(
                        padding: const EdgeInsets.all(8.0),
                        itemCount: dummyGifts.length,
                        itemBuilder: (context, index) {
                          final data = dummyGifts[index];
                          return _buildGiftCard(data);
                        },
                      );
                    }
                    final gifts = snapshot.data!.docs;
                    return ListView.builder(
                      padding: const EdgeInsets.all(8.0),
                      itemCount: gifts.length,
                      itemBuilder: (context, index) {
                        final data =
                            gifts[index].data() as Map<String, dynamic>;
                        return _buildGiftCard(data);
                      },
                    );
                  },
                ),
              ),
              _buildSendGiftBar(),
            ],
          ),
          if (_showGiftPicker)
            FloatingGiftPicker(
              gifts: widget.availableGifts,
              onGiftConfirmed: (gift) async {
                await _sendGift(gift);
                setState(() => _showGiftPicker = false);
              },
              onDismiss: () => setState(() => _showGiftPicker = false),
            ),
        ],
      ),
    );
  }

  Widget _buildGiftCard(Map<String, dynamic> data) {
    final sender = data['senderName'] ?? 'Anonymous';
    final icon = data['icon'] ?? '';
    final timestamp = data['timestamp'] as Timestamp?;

    final giftName = icon.split('/').last.split('.').first.replaceAll('_', ' ');
    final capitalizedGiftName =
        giftName.isEmpty
            ? ''
            : '${giftName[0].toUpperCase()}${giftName.substring(1)}';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Image.asset(
              icon,
              width: 48,
              height: 48,
              errorBuilder:
                  (context, error, stackTrace) => const Icon(
                    Icons.image_not_supported_outlined,
                    size: 48,
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sender,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'sent a $capitalizedGiftName',
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
            if (timestamp != null)
              Text(
                DateFormat('h:mm a').format(timestamp.toDate()),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getDummyGifts() {
    return [
      {
        'senderName': 'Alice',
        'icon': 'assets/giftpack/heart.png',
        'timestamp': Timestamp.now(),
      },
      {
        'senderName': 'Bob',
        'icon': 'assets/giftpack/piano.png',
        'timestamp': Timestamp.now(),
      },
      {
        'senderName': 'Charlie',
        'icon': 'assets/giftpack/shark.png',
        'timestamp': Timestamp.now(),
      },
      {
        'senderName': 'Diana',
        'icon': 'assets/giftpack/mic.png',
        'timestamp': Timestamp.now(),
      },
      {
        'senderName': 'Eve',
        'icon': 'assets/giftpack/sloth.png',
        'timestamp': Timestamp.now(),
      },
      {
        'senderName': 'Frank',
        'icon': 'assets/giftpack/yo.png',
        'timestamp': Timestamp.now(),
      },
    ];
  }

  Widget _buildSendGiftBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(24),
              ),
              child: const TextField(
                decoration: InputDecoration(
                  hintText: 'Send Gift',
                  border: InputBorder.none,
                ),
                readOnly: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: Image.asset('assets/Gift box.png', width: 32, height: 32),
            onPressed: () {
              setState(() => _showGiftPicker = true);
            },
          ),
        ],
      ),
    );
  }
}

extension StringExtension on String {
  String capitalizeFirst() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }
}
