import 'package:flutter/material.dart';
import 'package:websonix/pages/live_rooms/live_stream_screen.dart';

class GiftsScreen extends StatelessWidget {
  final List<SentGift> gifts;
  final VoidCallback onSendGift;

  const GiftsScreen({
    super.key, 
    required this.gifts,
    required this.onSendGift,
  });

  @override
  Widget build(BuildContext context) {
    // Sort gifts by coins in descending order
    final sortedGifts = List<SentGift>.from(gifts)
      ..sort((a, b) => b.coins.compareTo(a.coins));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Image.asset(
              'lib/assets/gift.png',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 8),
            const Text(
              'Virtual Gifts',
              style: TextStyle(
                color: Colors.black,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.purple,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 20),
            ),
            onPressed: onSendGift,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView.builder(
        itemCount: sortedGifts.length,
        itemBuilder: (context, index) {
          final gift = sortedGifts[index];
          return _buildGiftCard(gift, index);
        },
      ),
    );
  }

  Widget _buildGiftCard(SentGift gift, int index) {
    // List of colors for gift cards
    final List<Color> cardColors = [
      Colors.purple.shade700,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue.shade700,
      Colors.teal.shade700,
      Colors.pink.shade700,
    ];
    
    // Use index to cycle through colors
    final cardColor = cardColors[index % cardColors.length];
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with sender and amount
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: gift.avatarColor,
                      child: Text(
                        gift.avatarText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      gift.senderName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      '${gift.coins}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Image.asset(
                      'lib/assets/coin.png',
                      width: 20,
                      height: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Gift display
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: gift.icon.endsWith('.png') && (gift.icon.startsWith('lib/assets/') || gift.icon.startsWith('assets/'))
                ? Image.asset(
                    gift.icon,
                    width: 48,
                    height: 48,
                    errorBuilder: (c, e, s) => const Icon(Icons.card_giftcard, size: 48),
                  )
                : Text(
                    gift.icon,
                    style: const TextStyle(
                      fontSize: 48,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}