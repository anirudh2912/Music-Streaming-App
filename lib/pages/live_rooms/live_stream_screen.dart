import 'package:flutter/material.dart';

// Chat message model
class ChatMessage {
  final String username;
  final String message;
  final List<String> emojis;
  final bool isSuperchat;
  final double? superchatAmount;

  ChatMessage({
    required this.username,
    required this.message,
    this.emojis = const [],
    this.isSuperchat = false,
    this.superchatAmount,
  });
}

// Superchat model
class Superchat {
  final String username;
  final String message;
  final double amount;
  final String avatarText;
  final Color avatarColor;

  Superchat({
    required this.username,
    required this.message,
    required this.amount,
    required this.avatarText,
    required this.avatarColor,
  });
}

// Gift model
class Gift {
  final String icon;
  final int coins;

  Gift({required this.icon, required this.coins});
}

class LiveStreamScreen extends StatefulWidget {
  const LiveStreamScreen({super.key});

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen> {
  // Current view - main, chat, or gift
  String _currentView = 'main';
  
  // Text controller for chat
  final TextEditingController _chatController = TextEditingController();
  
  // List of chat messages
  final List<ChatMessage> _chatMessages = [];

  final List<Superchat> _activeSuperchats = [];

  // List of available gifts
  final List<Gift> _gifts = [
    Gift(icon: '😍', coins: 5),
    Gift(icon: '🤘', coins: 5),
    Gift(icon: '❤️', coins: 5),
    Gift(icon: '🎤', coins: 5),
    Gift(icon: '👑', coins: 5),
    Gift(icon: '🏆', coins: 5),
    Gift(icon: '🎁', coins: 10),
    Gift(icon: '💎', coins: 20),
    Gift(icon: '🚀', coins: 50),
    Gift(icon: '🌟', coins: 100),
    Gift(icon: '🔥', coins: 200),
    Gift(icon: '💰', coins: 500),
  ];

  // Superchat controller
  final TextEditingController _superchatController = TextEditingController();
  final TextEditingController _superchatAmountController = TextEditingController();

  @override
  void dispose() {
    _chatController.dispose();
    _superchatController.dispose();
    _superchatAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get screen width to calculate desired video height
    final screenWidth = MediaQuery.of(context).size.width;
    // Set video height to be slightly less than width for rectangular aspect ratio
    final videoHeight = screenWidth * 0.75; // 3:4 aspect ratio

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            // Fixed size video container
            Container(
              width: screenWidth,
              height: videoHeight,
              color: Colors.black,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Video Player Section with Placeholder Image
                  Image.asset(
                    'lib/assets/arijit.png',
                    fit: BoxFit.cover,
                  ),
                  
                  // Overlay elements on top of video
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.pink,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Live',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  
                  // Play button overlay
                  Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.pink.withOpacity(0.7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                  
                  // Video controls at bottom-right
                  const Positioned(
                    right: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        Icon(Icons.volume_up, color: Colors.white, size: 20),
                        SizedBox(width: 12),
                        Icon(Icons.fullscreen, color: Colors.white, size: 20),
                      ],
                    ),
                  ),

                  // Stream info overlay (views)
                  const Positioned(
                    bottom: 12,
                    left: 12,
                    child: Row(
                      children: [
                        Icon(Icons.visibility, color: Colors.white, size: 16),
                        SizedBox(width: 4),
                        Text('14k view', style: TextStyle(color: Colors.white, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Chat overlay or gift overlay shown below video
            if (_currentView == 'chat')
              Expanded(child: _buildChatOverlay()),
              
            // Show gift overlay if in gift view
            if (_currentView == 'gift')
              Expanded(child: _buildGiftOverlay()),
              
            // Show stream info only in main view or when enough space is available
            if (_currentView == 'main')
              _buildStreamInfoSection(),
          ],
        ),
      ),
    );
  }
  
  // Stream info section with chat input
  Widget _buildStreamInfoSection() {
  return Expanded(
    child: Column(
      children: [
        // Stream info container with stream details
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Arijit Singh',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      side: const BorderSide(color: Colors.white),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: const Text('Share', style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Join Arijit Singh for an unforgettable live session filled with soulful melodies, personal stories ...',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              
              const SizedBox(height: 12),
              
              // Interaction buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildInteractionButton(
                    image: 'lib/assets/super_chat.png',
                    text: 'Superchat',
                    onTap: () => _showSuperchatDialog(),
                  ),
                  _buildInteractionButton(
                    image: 'lib/assets/chat.png',
                    text: 'Chat',
                    onTap: () {
                      setState(() {
                        _currentView = _currentView == 'chat' ? 'main' : 'chat';
                      });
                    },
                  ),
                  _buildInteractionButton(
                    image: 'lib/assets/gift.png',
                    text: 'Gift',
                    onTap: () {
                      setState(() {
                        _currentView = _currentView == 'gift' ? 'main' : 'gift';
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        
        const Spacer(),
        
        // Chat input field - fixed at the bottom
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.black,
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  height: 45,
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chatController,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Chat here',
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.arrow_upward, color: Colors.grey),
                        onPressed: _sendChatMessage,
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                           
                          },
                        child: Image.asset(
                          'lib/assets/smiley_sc.png',
                          width: 24,
                          height: 24,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                            setState(() {
                              _currentView = _currentView == 'gift' ? 'main' : 'gift';
                            });
                          },
                        child: Image.asset(
                          'lib/assets/gift.png',
                          width: 24,
                          height: 24,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}


  // Build Chat Overlay
  Widget _buildChatOverlay() {
  return Container(
    color: Colors.white,
    child: Column(
      children: [
        // Chat header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Live Chat',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.black),
                onPressed: () {
                  setState(() {
                    _currentView = 'main';
                  });
                },
              ),
            ],
          ),
        ),
        
        // Dynamic Superchat banner
        Container(
          height: _activeSuperchats.isEmpty ? 0 : 60, // Hide if empty
          color: Colors.white,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start, 
              children: [
                // Map through active superchats - start from left
                ..._activeSuperchats.map((superchat) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _buildSuperchatBubble(
                    CircleAvatar(
                      backgroundColor: superchat.avatarColor,
                      child: Text(superchat.avatarText),
                    ),
                    superchat.amount.toStringAsFixed(2),
                  ),
                )),
                
                // Add superchat button
                GestureDetector(
                  onTap: _showSuperchatDialog,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey),
                    ),
                    child: const Icon(Icons.add, color: Colors.grey, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),

        Divider(color: Colors.grey[300]),
        
        // Chat messages
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: _chatMessages.length,
            reverse: true, // Show newest at the bottom
            itemBuilder: (context, index) {
              final reversedIndex = _chatMessages.length - 1 - index;
              final message = _chatMessages[reversedIndex];
              
              if (message.isSuperchat) {
                return _buildSuperchatMessage(message);
              } else {
                return _buildChatMessage(message);
              }
            },
          ),
        ),
        
        // Fixed chat input at bottom - Updated to match stream info section
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.black,
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  height: 45,
                  decoration: BoxDecoration(
                    color: Colors.grey[900],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chatController,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Chat here',
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.arrow_upward, color: Colors.grey),
                        onPressed: _sendChatMessage,
                      ),
                      const SizedBox(width: 4),
                      CircleAvatar(
                        backgroundColor: Colors.amber,
                        radius: 16,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.emoji_emotions, color: Colors.black, size: 16),
                          onPressed: () {}, // Add emoji selector
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        backgroundColor: Colors.purple,
                        radius: 16,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.card_giftcard, color: Colors.white, size: 16),
                          onPressed: () {
                            setState(() {
                              _currentView = _currentView == 'gift' ? 'main' : 'gift';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

  // Build Gift Overlay
  Widget _buildGiftOverlay() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Gift header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Send a Virtual Gift',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                  ),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.currency_exchange, size: 16),
                      label: const Text('Buy More'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      ),
                    ),
                    
                  ],
                ),
              ],
            ),
          ),
        
          
          // Gift grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.0,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _gifts.length,
              itemBuilder: (context, index) {
                final gift = _gifts[index];
                return _buildGiftItem(gift);
              },
            ),
          ),
          
          // Exit button at the bottom
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pink,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 45),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              onPressed: () {
                setState(() {
                  _currentView = 'main';
                });
              },
              child: const Text('CLOSE', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  // Superchat dialog
  void _showSuperchatDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Send a Superchat'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _superchatController,
                decoration: const InputDecoration(
                  hintText: 'Your special message',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _superchatAmountController,
                decoration: const InputDecoration(
                  hintText: 'Amount (\$)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                _sendSuperchat();
                Navigator.pop(context);
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
  }

  // Send normal chat message
  void _sendChatMessage() {
    if (_chatController.text.trim().isEmpty) return;
    
    setState(() {
      _chatMessages.add(
        ChatMessage(
          username: 'You',
          message: _chatController.text.trim(),
          emojis: [],
        ),
      );
      _chatController.clear();
    });
  }

  // Send superchat
  void _sendSuperchat() {
    if (_superchatController.text.trim().isEmpty || _superchatAmountController.text.trim().isEmpty) return;
    
    double? amount = double.tryParse(_superchatAmountController.text.trim());
    if (amount == null) return;
    
    // Generate a random color for the avatar
    final List<Color> avatarColors = [
      Colors.blue, Colors.red, Colors.green, Colors.purple, 
      Colors.orange, Colors.teal, Colors.pink, Colors.indigo
    ];
    final avatarColor = avatarColors[DateTime.now().millisecond % avatarColors.length];
    
    setState(() {
      // Add to chat messages
      _chatMessages.add(
        ChatMessage(
          username: 'You',
          message: _superchatController.text.trim(),
          isSuperchat: true,
          superchatAmount: amount,
        ),
      );
      
      // Add to superchat banner list
      _activeSuperchats.add(
        Superchat(
          username: 'You',
          message: _superchatController.text.trim(),
          amount: amount,
          avatarText: 'Y', // First letter of 'You'
          avatarColor: avatarColor,
        ),
      );
      
      // If list gets too long, remove oldest
      if (_activeSuperchats.length > 10) {
        _activeSuperchats.removeAt(0);
      }
      
      _superchatController.clear();
      _superchatAmountController.clear();
      
      // Also show chat view to see the superchat
      _currentView = 'chat';
    });
  }

  // Build interaction button
  Widget _buildInteractionButton({
    required String image,
    required VoidCallback onTap,
    required String text
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(image),
                fit: BoxFit.cover,
              ),
              
            ),
          
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // Build chat message
  Widget _buildChatMessage(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.blue,
            child: Text(message.username[0].toUpperCase()),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      message.username,
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (message.emojis.isNotEmpty) const SizedBox(width: 4),
                    ...message.emojis.map((emoji) => Text(emoji, style: const TextStyle(fontSize: 16, color: Colors.black))).toList(),
                  ],
                ),
                Text(
                  message.message,
                  style: const TextStyle(color: Colors.black),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Build superchat message
  Widget _buildSuperchatMessage(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[300],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.red,
                child: Text(message.username[0].toUpperCase()),
              ),
              const SizedBox(width: 8),
              Text(
                message.username,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '\$${message.superchatAmount!.toStringAsFixed(2)}', // Add $ prefix
                style:  const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message.message,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  // Build superchat bubble for top banner
   Widget _buildSuperchatBubble(Widget avatar, String amount) {
    return Tooltip(
      message: 'Click to view details', 
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.blue,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              spreadRadius: 1,
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            avatar,
            const SizedBox(width: 4),
            Text(
              amount,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildGiftItem(Gift gift) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gift sent: ${gift.icon}'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            gift.icon,
            style: const TextStyle(fontSize: 40),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${gift.coins} coins',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 4),
               Image.asset(
                'lib/assets/coin.png',
                width: 16,
                height: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }
}