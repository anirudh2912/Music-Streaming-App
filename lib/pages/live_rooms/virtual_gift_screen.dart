import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'live_stream_screen.dart'; // For the Gift class
import 'floating_gift_picker.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:uuid/uuid.dart';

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
    final cosmos = CosmosRestService();
    
    // First, deduct coins from user's account in Cosmos DB
    try {
      await cosmos.updateOne(
        'users',
        user.uid,
        {r'$inc': {'exclusive_coins': -gift.coins}},
      );
      debugPrint('Successfully deducted ${gift.coins} coins from user ${user.uid}');
    } catch (e) {
      debugPrint('Failed to deduct coins: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to deduct coins: $e')),
      );
      return;
    }
    
    final messageId = const Uuid().v4();
    await cosmos.insertOne(
      'messages',
      {
        'id': messageId,
        'type': 'gift',
        'senderId': user.uid,
        'senderName': username,
        'message': '',
        'giftId': gift.id,
        'giftName': gift.name,
        'giftValue': gift.value,
        'giftIcon': gift.icon,
        'coins': gift.coins,
        'timestamp': DateTime.now().toIso8601String(),
        'roomId': widget.roomId,
      },
      extraHeaders: {'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'},
    );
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
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchGifts(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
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
                    final gifts = snapshot.data!;
                    return ListView.builder(
                      padding: const EdgeInsets.all(8.0),
                      itemCount: gifts.length,
                      itemBuilder: (context, index) {
                        final data = gifts[index];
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
    final timestamp = data['timestamp'];
    final giftName = icon.split('/').last.split('.').first.replaceAll('_', ' ');
    final capitalizedGiftName = giftName.isEmpty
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
              errorBuilder: (context, error, stackTrace) => const Icon(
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
                _formatGiftTime(timestamp),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _fetchGifts() async {
    final cosmos = CosmosRestService();
    final gifts = await cosmos.queryCosmos(
      url: '/gifts?roomId=${widget.roomId}',
      method: 'GET',
    );
    final List<Map<String, dynamic>> giftList = List<Map<String, dynamic>>.from(gifts);
    giftList.sort((a, b) {
      final at = a['timestamp'];
      final bt = b['timestamp'];
      if (at is DateTime && bt is DateTime) {
        return bt.compareTo(at);
      }
      return 0;
    });
    return giftList;
  }

  String _formatGiftTime(dynamic ts) {
    if (ts == null) return '';
    DateTime dt;
    if (ts is DateTime) {
      dt = ts;
    } else if (ts is String) {
      dt = DateTime.tryParse(ts) ?? DateTime.now();
    } else {
      return '';
    }
    return DateFormat('h:mm a').format(dt);
  }

  List<Map<String, dynamic>> _getDummyGifts() {
    final now = DateTime.now();
    return [
      {
        'senderName': 'Alice',
        'icon': 'assets/giftpack/heart.png',
        'timestamp': now,
      },
      {
        'senderName': 'Bob',
        'icon': 'assets/giftpack/piano.png',
        'timestamp': now,
      },
      {
        'senderName': 'Charlie',
        'icon': 'assets/giftpack/shark.png',
        'timestamp': now,
      },
      {
        'senderName': 'Diana',
        'icon': 'assets/giftpack/mic.png',
        'timestamp': now,
      },
      {
        'senderName': 'Eve',
        'icon': 'assets/giftpack/sloth.png',
        'timestamp': now,
      },
      {
        'senderName': 'Frank',
        'icon': 'assets/giftpack/yo.png',
        'timestamp': now,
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
            icon: Image.asset('lib/assets/Gift box.png', width: 32, height: 32),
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
