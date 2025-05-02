import 'package:flutter/material.dart';
import 'package:websonix/pages/live_rooms/live_stream_screen.dart';

class SuperchatScreen extends StatelessWidget {
  final List<Superchat> superchats;
  final VoidCallback onAddSuperchat;

  const SuperchatScreen({
    super.key, 
    required this.superchats,
    required this.onAddSuperchat,
  });

  @override
  Widget build(BuildContext context) {
    // Sort superchats by amount in descending order
    final sortedSuperchats = List<Superchat>.from(superchats)
      ..sort((a, b) => b.amount.compareTo(a.amount));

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
              'lib/assets/super_chat.png',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 8),
            const Text(
              'Superchat',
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
              decoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 20),
            ),
            onPressed: onAddSuperchat,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView.builder(
        itemCount: sortedSuperchats.length,
        itemBuilder: (context, index) {
          final superchat = sortedSuperchats[index];
          return _buildSuperchatCard(superchat, index);
        },
      ),
    );
  }

  Widget _buildSuperchatCard(Superchat superchat, int index) {
    // List of colors for superchats
    final List<Color> cardColors = [
      Colors.redAccent,
      Colors.green,
      Colors.blue,
      Colors.amber.shade700,
      Colors.pink,
      Colors.purple,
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
                      backgroundColor: superchat.avatarColor,
                      child: Text(
                        superchat.avatarText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Artist Name',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Text(
                  '\$${superchat.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          
          // Message
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              superchat.message.isEmpty ? 
                'Write your Message to your artist and it will be shown to everyone' : 
                superchat.message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}