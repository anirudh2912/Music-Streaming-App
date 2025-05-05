import 'package:flutter/material.dart';
import 'package:websonix/components/pollwidget.dart';
import 'package:websonix/pages/live_rooms/gifts_screen.dart';
import 'package:websonix/pages/live_rooms/superchat_screen.dart';
import 'package:flutter/services.dart';

// Gift model
class SentGift {
  final String senderName;
  final String icon;
  final int coins;
  final String avatarText;
  final Color avatarColor;

  SentGift({
    required this.senderName,
    required this.icon,
    required this.coins,
    required this.avatarText,
    required this.avatarColor,
  });
}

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
  bool _fullscreen = false;
  // Text controller for chat
  final TextEditingController _chatController = TextEditingController();

  // List of chat messages
  final List<ChatMessage> _chatMessages = [];

  final List<SentGift> _activeSentGifts = [];

  final List<Superchat> _activeSuperchats = [];

  // User's coin balance
  int _coinBalance = 200;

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
  final TextEditingController _superchatAmountController =
      TextEditingController();

  @override
  void dispose() {
    _chatController.dispose();
    _superchatController.dispose();
    _superchatAmountController.dispose();
    super.dispose();
  }

  void _openSuperchatList() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SuperchatScreen(
          superchats: _activeSuperchats,
          onAddSuperchat: _showSuperchatDialog,
        ),
      ),
    );
  }

  void _openGiftsList() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GiftsScreen(
          gifts: _activeSentGifts,
          onSendGift: () {
            Navigator.pop(context);
            setState(() {
              _currentView = 'gift';
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get screen width to calculate desired video height
    final screenWidth = MediaQuery.of(context).size.width;
    final videoHeight = screenWidth * 0.75;

//     @override
// Widget build(BuildContext context) {
  final screenSize = MediaQuery.of(context).size;
//   final screenWidth = screenSize.width;
  // final videoHeight = screenWidth * (9 / 16); // Example aspect ratio

  if (_fullscreen) {
    final videoWidth = screenSize.width * 0.6;
    final sidePanelWidth = screenSize.width * 0.4;

  return WillPopScope(
    onWillPop: () async {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      setState(() {
        _fullscreen = false;
        _currentView = 'main';
      });
      return false;
    },
    child: Scaffold(
      backgroundColor: Colors.black,
      body: _currentView == 'fullscreen_only' || _fullscreen
          ? _buildFullscreenLayout(screenSize)
          : _buildSplitLayout(screenSize),
    ),
  );
  } else {
    // PORTRAIT MODE LAYOUT
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            Container(
              width: screenWidth,
              height: videoHeight,
              color: Colors.black,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('lib/assets/arijit.png', fit: BoxFit.cover),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.pink,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('Live',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.pink.withOpacity(0.7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.play_arrow,
                          color: Colors.white, size: 40),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        const Icon(Icons.volume_up,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () async {
                            await SystemChrome.setPreferredOrientations([
                              DeviceOrientation.landscapeLeft,
                              DeviceOrientation.landscapeRight,
                            ]);
                            await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

                            setState(() {
                              _fullscreen = true;
                              _currentView = 'chat';
                            });
                          },
                          child: const Icon(Icons.fullscreen,
                              color: Colors.white, size: 20),
                        ),
                      ],
                    ),
                  ),
                  const Positioned(
                    bottom: 12,
                    left: 12,
                    child: Row(
                      children: [
                        Icon(Icons.visibility,
                            color: Colors.white, size: 16),
                        SizedBox(width: 4),
                        Text('14k view',
                            style:
                                TextStyle(color: Colors.white, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_currentView == 'chat') Expanded(child: _buildChatOverlay()),
            if (_currentView == 'gift') Expanded(child: _buildGiftOverlay()),
            if (_currentView == 'main')
              _buildStreamInfoSection(false),
            if (_currentView == 'payment')
              Expanded(child: _buildPaymentScreen()),

              
          ],
        ),
      ),
    );
  }
}




Widget _buildFullscreenLayout(Size screenSize) {
  final bool isMainView = _currentView == 'main';
  final videoWidth = isMainView ? screenSize.width : screenSize.width * 0.7;
  final chatWidth = screenSize.width * 0.3;

  return Stack(
    children: [
      Row(
        children: [
          // LEFT: Video (expand if no chat/gift)
          Container(
            width: videoWidth,
            height: screenSize.height,
            color: Colors.black,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('lib/assets/arijit.png', fit: BoxFit.cover),
                Positioned(
                  top: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.pink,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('Live',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: Row(
                    children: [
                      const Icon(Icons.volume_up, color: Colors.white, size: 20),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.fullscreen_exit,
                            color: Colors.white, size: 20),
                        onPressed: () async {
                          await SystemChrome.setPreferredOrientations([
                            DeviceOrientation.portraitUp,
                          ]);
                          await SystemChrome.setEnabledSystemUIMode(
                              SystemUiMode.edgeToEdge);
                          setState(() {
                            _fullscreen = false;
                            _currentView = 'main';
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  bottom: 16,
                  left: 16,
                  child: Row(
                    children: [
                      Icon(Icons.visibility, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text('14k view',
                          style: TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // RIGHT: Chat or Gift
          if (_currentView == 'chat' || _currentView == 'gift')
            Container(
              width: chatWidth,
              height: screenSize.height,
              color: Colors.grey[900],
              child: _currentView == 'chat'
                  ? _buildChatOverlay(isFullscreen: true)
                  : _buildGiftOverlay(isFullscreen: true),
            ),
        ],
      ),

      // Floating Chat Button (only when main view is showing)
      if (_currentView == 'main')
        Positioned(
          top: 16,
          right: 16,
          child: IconButton(
            icon: const Icon(Icons.chat_bubble, color: Colors.white, size: 28),
            onPressed: () {
              setState(() {
                _currentView = 'chat';
              });
            },
          ),
        ),
    ],
  );
}


Widget _buildSplitLayout(Size screenSize) {
  final videoWidth = screenSize.width * 0.6;
  final sidePanelWidth = screenSize.width * 0.4;

  return Row(
    children: [
      // LEFT: Video
      Container(
        width: videoWidth,
        height: double.infinity,
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('lib/assets/arijit.png', fit: BoxFit.cover),
            Positioned(
              top: 16,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.pink,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('Live',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
              ),
            ),
            Positioned(
              bottom: 16,
              right: 16,
              child: Row(
                children: [
                  const Icon(Icons.volume_up, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.fullscreen_exit,
                        color: Colors.white, size: 20),
                    onPressed: () async {
                      await SystemChrome.setPreferredOrientations([
                        DeviceOrientation.portraitUp,
                      ]);
                      await SystemChrome.setEnabledSystemUIMode(
                          SystemUiMode.edgeToEdge);
                      setState(() {
                        _fullscreen = false;
                        _currentView = 'main';
                      });
                    },
                  ),
                ],
              ),
            ),
            const Positioned(
              bottom: 16,
              left: 16,
              child: Row(
                children: [
                  Icon(Icons.visibility, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text('14k view',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
      // RIGHT: Features panel
      Container(
        width: sidePanelWidth,
        height: double.infinity,
        color: Colors.grey[900],
        child: Column(
          children: [
            const Divider(color: Colors.white24),
            Expanded(
              child: Builder(
                builder: (context) {
                  // switch (_currentView) {
                  //   case 'chat':
                  //     return _buildChatOverlay(isFullscreen: false);
                  //   case 'gift':
                  //     return _buildGiftOverlay();
                  //   case 'payment':
                  //     return _buildPaymentScreen();
                  //   default:
                  //     return _buildStreamInfoSection(true);
                  // }

                  switch (_currentView) {
  case 'chat':
    return _buildChatOverlay(isFullscreen: _fullscreen);
  case 'gift':
    return _buildGiftOverlay(isFullscreen: _fullscreen); // if needed
  case 'payment':
    // return _buildPaymentScreen(isFullscreen: _fullscreen); // if needed
  default:
    return _buildStreamInfoSection(_fullscreen);
}
                },
              ),
            ),
          ],
        ),
      ),
    ],
  );
}


  // Stream info section with chat input
  Widget _buildStreamInfoSection(bool full) {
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                      child: const Text(
                        'Share',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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
                      onTap: () => _openSuperchatList(),
                    ),
                    _buildInteractionButton(
                      image: 'lib/assets/chat.png',
                      text: 'Chat',
                      onTap: () {
                        setState(() {
                          _currentView =
                              _currentView == 'chat' ? 'main' : 'chat';
                        });
                      },
                    ),
                    _buildInteractionButton(
                      image: 'lib/assets/gift.png',
                      text: 'Gift',
                      onTap: () => _openGiftsList(),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 10,
                ),

                Container(
                  // height: 250,
                  height: full ? 150 : 250,
                  child: SingleChildScrollView(
                    child: PollWidget(
                        question: "Which song you like the most?",
                        options: [
                          PollOption(
                              label: "Option 1",
                              percentage: 0.47,
                              color: Colors.green),
                          PollOption(
                              label: "Option 2",
                              percentage: 0.63,
                              color: Colors.cyan),
                          PollOption(
                              label: "Option 3",
                              percentage: 0.48,
                              color: Colors.blue),
                          PollOption(
                              label: "Option 4",
                              percentage: 0.68,
                              color: Colors.purple),
                        ]),
                  ),
                )
              ],
            ),
          ),

          // const Spacer(),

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
                          icon: const Icon(Icons.arrow_upward,
                              color: Colors.grey),
                          onPressed: _sendChatMessage,
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {},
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
                              _currentView =
                                  _currentView == 'gift' ? 'main' : 'gift';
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
  Widget _buildChatOverlay({bool isFullscreen = false}) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Chat header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                  icon: const Icon(Icons.close, color: Colors.black, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    // setState(() {
                    //   _currentView = 'main';
                    // });

setState(() {
                    _currentView = 'main';
                  });
                  },
                ),
              ],
            ),
          ),

          // Compact Superchats section
          // Compact Superchats section
          Container(
            height: 32,
            color: Colors.white,
            child: Row(
              children: [
                // Label
                Container(
                  padding: const EdgeInsets.only(left: 8),
                  child: const Text(
                    '💰',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
                // Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        ..._activeSuperchats.map((superchat) => Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: _buildCompactSuperchatBubble(
                                CircleAvatar(
                                  backgroundColor: superchat.avatarColor,
                                  radius: 10,
                                  child: Text(
                                    superchat.avatarText,
                                    style: const TextStyle(fontSize: 8),
                                  ),
                                ),
                                superchat.amount.toStringAsFixed(2),
                              ),
                            )),
                      ],
                    ),
                  ),
                ),
                // Add superchat button
                GestureDetector(
                  onTap: _showSuperchatDialog,
                  child: Container(
                    margin: const EdgeInsets.only(left: 2),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.amber),
                    ),
                    child: const Icon(Icons.add, color: Colors.amber, size: 14),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          // Compact Gifts section
          if (_activeSentGifts.isNotEmpty)
            Container(
              // Increased height from 32 to 48 to give more room for gift content
              height: 48,
              color: Colors.white,
              child: Row(
                children: [
                  // Label
                  Container(
                    padding: const EdgeInsets.only(left: 8),
                    child: const Text(
                      '🎁',
                      style: TextStyle(fontSize: 16), // Slightly larger emoji
                    ),
                  ),
                  // Scrollable content
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      // Added more horizontal padding for better visibility
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: () {
                          final gifts = _activeSentGifts.toList();
                          gifts.sort((a, b) => a.coins.compareTo(b.coins));
                          return gifts
                              .map<Widget>((gift) => Padding(
                                    // Increased right padding between gift bubbles
                                    padding: const EdgeInsets.only(right: 8),
                                    child: _buildCompactGiftBubble(
                                      CircleAvatar(
                                        backgroundColor: gift.avatarColor,
                                        // Increased radius for better visibility
                                        radius: 12,
                                        child: Text(
                                          gift.avatarText,
                                          style: const TextStyle(fontSize: 9),
                                        ),
                                      ),
                                      gift.icon,
                                      gift.coins.toString(),
                                    ),
                                  ))
                              .toList();
                        }(),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Only show divider if we have either section visible
          if (_activeSuperchats.isNotEmpty || _activeSentGifts.isNotEmpty)
            const Divider(height: 1, thickness: 1),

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

          // Fixed chat input at bottom
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.black,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(20),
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
                              contentPadding: EdgeInsets.symmetric(vertical: 4),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_upward,
                              color: Colors.grey, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: _sendChatMessage,
                        ),
                        const SizedBox(width: 4),
                        CircleAvatar(
                          backgroundColor: Colors.amber,
                          radius: 14,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.emoji_emotions,
                                color: Colors.black, size: 14),
                            onPressed: () {}, // Add emoji selector
                          ),
                        ),
                        const SizedBox(width: 6),
                        CircleAvatar(
                          backgroundColor: Colors.purple,
                          radius: 14,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.card_giftcard,
                                color: Colors.white, size: 14),
                            onPressed: () {
                              setState(() {
                                _currentView =
                                    'gift';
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

// Compact bubble builders
  Widget _buildCompactSuperchatBubble(Widget avatar, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          avatar,
          const SizedBox(width: 2),
          Text(
            '\$$amount',
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactGiftBubble(Widget avatar, String icon, String coins) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.purple.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          avatar,
          const SizedBox(width: 2),
          Text(
            icon,
            style: const TextStyle(
              fontSize: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGiftOverlay({bool isFullscreen = false}) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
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
                    // Show coin balance
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '$_coinBalance',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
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
                    ),
                    const SizedBox(width: 8),
                    // Only show "Buy More" button when balance is 0
                    if (_coinBalance == 0)
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            //   _coinBalance = 200;
                            _currentView = 'payment';
                          });
                        },
                        icon: const Icon(Icons.currency_exchange, size: 16),
                        label: const Text('Buy More'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[200],
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.85,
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
                  _currentView = 'chat';
                });
              },
              child: const Text('CLOSE',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }


// Widget _buildGiftOverlay({bool isFullscreen = false}) {
//   return Container(
//     color: isFullscreen ? Colors.blueGrey : Colors.white,
//     child: Center(
//       child: Text(
//         'Gift Overlay (${isFullscreen ? "Fullscreen" : "Normal"})',
//         style: TextStyle(
//           color: isFullscreen ? Colors.white : Colors.white,
//           fontSize: 24,
//         ),
//       ),
//     ),
//   );
// }

  void _showSuperchatDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return SingleChildScrollView(
          child: AlertDialog(
            title:
                const Text('Send a Superchat', style: TextStyle(fontSize: 16)),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            content: SizedBox(
              width: double.minPositive,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _superchatController,
                    decoration: const InputDecoration(
                      hintText: 'Your special message',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _superchatAmountController,
                    decoration: const InputDecoration(
                      hintText: 'Amount (\$)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.attach_money),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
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
          ),
        );
      },
    );
  }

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

  void _sendSuperchat() {
    if (_superchatController.text.trim().isEmpty ||
        _superchatAmountController.text.trim().isEmpty) return;

    double? amount = double.tryParse(_superchatAmountController.text.trim());
    if (amount == null) return;

    final List<Color> avatarColors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.purple,
      Colors.orange,
      Colors.teal,
      Colors.pink,
      Colors.indigo
    ];
    final avatarColor =
        avatarColors[DateTime.now().millisecond % avatarColors.length];

    setState(() {
      _chatMessages.add(
        ChatMessage(
          username: 'You',
          message: _superchatController.text.trim(),
          isSuperchat: true,
          superchatAmount: amount,
        ),
      );

      _activeSuperchats.add(
        Superchat(
          username: 'You',
          message: _superchatController.text.trim(),
          amount: amount,
          avatarText: 'Y',
          avatarColor: avatarColor,
        ),
      );

      if (_activeSuperchats.length > 10) {
        _activeSuperchats.removeAt(0);
      }

      _superchatController.clear();
      _superchatAmountController.clear();

      _currentView = 'chat';
    });
  }

  Widget _buildInteractionButton(
      {required String image,
      required VoidCallback onTap,
      required String text}) {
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
                    ...message.emojis
                        .map((emoji) => Text(emoji,
                            style: const TextStyle(
                                fontSize: 16, color: Colors.black)))
                        .toList(),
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
                '\$${message.superchatAmount!.toStringAsFixed(2)}',
                style: const TextStyle(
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

  Widget _buildGiftItem(Gift gift) {
    return InkWell(
      onTap: () {
        // Check if user has enough coins
        if (_coinBalance < gift.coins) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Not enough coins! Buy more to continue.'),
              duration: Duration(seconds: 2),
            ),
          );
          return;
        }
        showDialog(
          context: context,
          builder: (context) {
            return AlertDialog(
              contentPadding: const EdgeInsets.all(16),
              backgroundColor: Colors.black,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    gift.icon,
                    style: const TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${gift.coins} coins 🪙',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Send to your Artist',
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(120, 36),
                    ),
                    onPressed: () {
                      // Create avatar color
                      final List<Color> avatarColors = [
                        Colors.blue,
                        Colors.red,
                        Colors.green,
                        Colors.purple,
                        Colors.orange,
                        Colors.teal,
                        Colors.pink,
                        Colors.indigo
                      ];
                      final avatarColor = avatarColors[
                          DateTime.now().millisecond % avatarColors.length];

                      // Send gift and deduct coins
                      setState(() {
                        _coinBalance -= gift.coins;

                        _activeSentGifts.add(
                          SentGift(
                            senderName: 'You',
                            icon: gift.icon,
                            coins: gift.coins,
                            avatarText: 'Y',
                            avatarColor: avatarColor,
                          ),
                        );

                        if (_activeSentGifts.length > 10) {
                          _activeSentGifts.removeAt(0);
                        }

                        // Switch to chat view
                        _currentView = 'chat';
                      });

                      Navigator.of(context).pop();
                    },
                    child: const Text('Send'),
                  ),
                ],
              ),
            );
          },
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

  Widget _buildPaymentScreen() {
    return Container(
      decoration: BoxDecoration(color: Colors.white),
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Your Coins Are Not Sufficient To Buy Sticker!",
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            const Text(
              "Buy Coins",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black),
            ),
            const SizedBox(height: 16),
            _buildCoinOfferCard(),
            const SizedBox(height: 10),
            const Text(
              "\$4 Saved",
              style: TextStyle(
                color: Colors.pink,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            _buildUPIOption(),
            const SizedBox(height: 10),
            const Text("UPI ID", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextFormField(
              style: TextStyle(color: Colors.black),
              decoration: InputDecoration(
                hintText: "user@upihandle",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "A UPI ID consists of your user ID and bank handle in the following format: user@upihandle",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _currentView = 'gift';
                    _coinBalance = 200;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "Complete Purchase",
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildCoinOfferCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // const Icon(Icons.monetization_on, color: Colors.amber, size: 32),
          Image.asset(
            "lib/assets/coin_logo.png",
            height: 32,
          ),
          const SizedBox(width: 8),
          const Text("15",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          const Spacer(),
          const Text("\$4",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text(
                "\$8",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              SizedBox(height: 4),
              Chip(
                label: Text("50%off", style: TextStyle(color: Colors.white)),
                backgroundColor: Colors.red,
                visualDensity: VisualDensity.compact,
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildUPIOption() {
    return Container(
      // width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.redAccent),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Image.asset(
            "lib/assets/upi.png",
            height: 32,
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("UPI app",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              Text("Pay securely using UPI app",
                  style: TextStyle(color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}
