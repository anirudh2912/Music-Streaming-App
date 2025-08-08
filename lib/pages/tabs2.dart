import 'package:flutter/material.dart';
import 'package:websonix/components/customdrawer.dart';
import 'package:websonix/components/vibe_components.dart';
import 'package:websonix/pages/Aidj/ai_dj.dart';
import 'package:websonix/pages/album.dart';
import 'package:websonix/pages/blend/blend_screen.dart';
import 'package:websonix/pages/explorePage.dart';
import 'package:websonix/pages/homepage.dart';
import 'package:websonix/pages/create_playlist.dart';
import 'package:websonix/pages/jam/jam_screen.dart';
import 'package:websonix/pages/library/my_library.dart';
import 'package:websonix/pages/prompttp/prompt_to_playlist.dart';
import 'package:websonix/pages/reward/reward.dart';
import 'package:websonix/pages/tabbed_homepage.dart';
import '../components/premium_button_appbar.dart';
import 'superListenerScreen.dart';
import 'package:websonix/pages/blend/Handbump.dart';
import 'package:websonix/pages/blend/blend_intro_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/buzz3.dart';
import 'package:websonix/pages/buzz1.dart';
import 'dart:async';
import 'dart:math';
import '../components/music_player_bar.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

final List<_BuzzCardData> _buzzCardQueue = [];
bool _isBuzzCardShowing = false;

class TabsScreen extends StatefulWidget {
  final int selectedIndex;

  const TabsScreen({super.key, this.selectedIndex = 0});

  @override
  State<TabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends State<TabsScreen> {
  late int _selectedIndex;
  Set<String> _buzzedUserIds = {}; // Track buzzed users
  bool _alreadyBuzzedToday = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
    _startBuzzListener();
    buzzCardManager.setBuzzedCallback(_onBuzzedStatusChanged);
    buzzCardManager.start(context);
  }

  void _onBuzzedStatusChanged(bool buzzed) {
    if (mounted) {
      setState(() {
        _alreadyBuzzedToday = buzzed;
      });
    }
  }

  @override
  void dispose() {
    buzzCardManager.stop();
    super.dispose();
  }

  /// Returns true if the user is not currently in or waiting for a Buzz session.
  Future<bool> _isUserFreeForBuzz(String userId) async {
    try {
      // Active sessions where this user participates and chat not ended
      final sessions = await _cosmosService.find('buzz_sessions', {
        'users': userId,
        'ended': false,
      });
      if (sessions.isNotEmpty) return false;

      // Optional waiting flag on user document
      final users = await _cosmosService.find('users', {'uid': userId});
      if (users.isNotEmpty && (users.first['waitingForBuzz'] as bool?) == true) {
        return false;
      }
      return true;
    } catch (e) {
      // On error, be conservative – treat as busy
      print('[BUZZ][ERROR] _isUserFreeForBuzz failed: $e');
      return false;
    }
  }

  void _startBuzzListener() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;

    print('[BUZZ][DEBUG] Starting buzz listener for user: $userId');

    // Poll every 30 seconds instead of 5 seconds for better performance
    Stream.periodic(Duration(seconds: 30)).asyncMap((_) async {
      try {
        print('[BUZZ][DEBUG] Polling for potential buzz matches...');
        
        // Get all users from the users collection using proper CosmosRestService
        final allUsers = await _cosmosService.find('users');
        print('[BUZZ][DEBUG] Found ${allUsers.length} total users');
        
        return allUsers;
      } catch (e) {
        print('[BUZZ][ERROR] Error fetching users: $e');
        return <Map<String, dynamic>>[];
      }
    }).listen((allUsers) async {
      try {
        // Filter out invalid/offline users, current user, and already buzzed users
        final potentialMatches = allUsers.where((userDoc) {
          try {
            final otherUserId = userDoc['id'] ?? userDoc['uid'];
            if (otherUserId == userId || _buzzedUserIds.contains(otherUserId)) {
              return false;
            }
            
            // Check if user has a valid name (not empty or whitespace)
            final name = (userDoc['name'] ?? userDoc['username'] ?? '').toString().trim();
            if (name.isEmpty) {
              print('[BUZZ][DEBUG] Skipping user ${userDoc['id']} - no valid name');
              return false;
            }
            
            // Check if user is online (matches main.dart implementation)
            final lastActiveStr = userDoc['lastActive']?.toString();
            final lastActive = lastActiveStr != null ? DateTime.tryParse(lastActiveStr) : null;
            final isOnline = userDoc['online'] == true && 
                           lastActive != null &&
                           lastActive.isAfter(DateTime.now().subtract(Duration(seconds: 30)));
                 
            if (!isOnline) {
              final lastSeen = lastActive != null 
                  ? 'last active ${DateTime.now().difference(lastActive).inSeconds}s ago'
                  : 'never active';
              print('[BUZZ][DEBUG] Skipping user ${userDoc['id']} - offline ($lastSeen)');
              return false;
            }
            
            return true;
          } catch (e) {
            print('[BUZZ][ERROR] Error processing user: $e');
            return false;
          }
        }).toList();

        print('[BUZZ][DEBUG] Found ${potentialMatches.length} valid online matches');

        // Process valid matches
        for (final userDoc in potentialMatches) {
          final otherUserId = userDoc['id'] ?? userDoc['uid'];
          
          // Double-check availability
          final meFree = await _isUserFreeForBuzz(userId);
          final otherFree = await _isUserFreeForBuzz(otherUserId);
          if (!meFree || !otherFree) {
            print('[BUZZ][DEBUG] Skipping match - one or both users busy');
            continue;
          }
          // otherUserId already determined above; proceed to create card

          // Build a friendly display name for the OTHER user (from Cosmos)
          String otherName = userDoc['name'] ??
                             userDoc['username'] ??
                             userDoc['displayName'] ??
                             userDoc['email']?.split('@')[0] ??
                             'User-${otherUserId.toString().substring(0, 5)}';

          print('[BUZZ][DEBUG] Creating buzz card for: $otherName (ID: $otherUserId)');

          if (mounted) {
            Future.delayed(Duration.zero, () {
              showSlidingBuzzCard(context, otherName, otherUserId.toString());
            });
          }
          
          _buzzedUserIds.add(otherUserId.toString()); // Mark as buzzed and stop further checks
          
          // Only show one buzz card per polling cycle
          break;
        }
      } catch (e) {
        print('[BUZZ][ERROR] Error processing potential matches: $e');
      }
    });
  }

  final List<Widget> Screens = [
    const TabbedHomepage(),
    ExplorePage(),
    const MyLibrary(),
    const MyLibrary(),
    const MyLibrary()
  ];

  void _onItemTapped(int index) {
    if (index == 2) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Color(0xFF362551),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        barrierColor: Colors.black54,
        useRootNavigator: true,
        builder: (BuildContext context) {
          return SafeArea(
            child: Container(
              height: MediaQuery.of(context).size.height * 0.5,
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white54,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  VibeComponents(
                    title: 'Playlist',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreatePlaylist(),
                        ),
                      );
                    },
                  ),
                  VibeComponents(
                    title: 'Blend',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BlendIntroScreen(),
                        ),
                      );
                    },
                  ),
                  VibeComponents(
                    title: 'Jam',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const JamScreen(),
                        ),
                      );
                    },
                  ),
                  VibeComponents(
                    title: 'Prompt - to - Playlist',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PromptToPlaylist(),
                        ),
                      );
                    },
                  ),
                  VibeComponents(
                    title: 'AI DJ',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => AiDjScreen()));
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(70),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF3A1100),
                Color(0xFF000000),
              ],
            ),
          ),
          child: AppBar(
            leadingWidth: 150,
            toolbarHeight: 70,
            backgroundColor: Colors.transparent,
            elevation: 0,
                          leading: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
                child: Row(
                  children: [
                    Image.asset(
                      'lib/assets/logo_without bg.png',
                      fit: BoxFit.fitHeight,
                    ),
                  ],
                ),
              ),
            actions: [
              PremiumButton(),
              SizedBox(width: 10),
              IconButton(
                  onPressed: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (context) => RewardPage()));
                  },
                  icon: Icon(Icons.card_giftcard_outlined)),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Builder(builder: (context) {
                  return IconButton(
                    onPressed: () {
                      Scaffold.of(context).openEndDrawer();
                      print("prs");
                    },
                    icon: Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 32,
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
      endDrawer: Customdrawer(),
      body: Column(
        children: [
          if (_alreadyBuzzedToday)
            Container(
              width: double.infinity,
              color: Colors.orange.shade100,
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(
                children: [
                  Icon(Icons.info, color: Colors.orange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You have already buzzed today. Come back tomorrow!',
                      style: TextStyle(
                          color: Colors.orange[900],
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: Screens[_selectedIndex]),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100),
              Color(0xFF000000),
            ],
          ),
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          items: [
            BottomNavigationBarItem(
              icon: Image.asset(
                'lib/assets/icons/home.png',
                height: 24,
                width: 24,
              ),
              activeIcon: Image.asset(
                'lib/assets/icons/home_active.png',
                height: 24,
                width: 24,
              ),
              backgroundColor: Colors.transparent,
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.search,
                color: const Color(0xFF786F8C),
              ),
              activeIcon: Icon(
                Icons.search,
              ),
              backgroundColor: Colors.transparent,
              label: 'Search',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                'lib/assets/icons/vibe.png',
                height: 24,
                width: 24,
              ),
              activeIcon: Image.asset(
                'lib/assets/icons/vibe_active.png',
                height: 24,
                width: 24,
              ),
              backgroundColor: Color(0xFF362551),
              label: 'Vibe',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.library_add,
                color: const Color(0xFF786F8C),
              ),
              activeIcon: Icon(
                Icons.library_add,
              ),
              backgroundColor: Colors.transparent,
              label: 'Library',
            ),
          ],
        ),
      ),
    );
  }
}

class _BuzzCardData {
  final BuildContext context;
  final String otherName;
  final String matchedUserId;
  _BuzzCardData(this.context, this.otherName, this.matchedUserId);
}

void showSlidingBuzzCard(
    BuildContext context, String otherName, String matchedUserId) {
  _buzzCardQueue.add(_BuzzCardData(context, otherName, matchedUserId));
  _showNextBuzzCard();
}

void _showNextBuzzCard() {
  if (_isBuzzCardShowing || _buzzCardQueue.isEmpty) return;
  _isBuzzCardShowing = true;
  final data = _buzzCardQueue.removeAt(0);
  final overlay = Overlay.of(data.context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) {
      return _SlidingBuzzCard(
        otherName: data.otherName,
        matchedUserId: data.matchedUserId,
        onConnect: () {
          entry.remove();
          _isBuzzCardShowing = false;
          Navigator.push(
            data.context,
            MaterialPageRoute(
              builder: (context) => BuzzScreen3(
                userName: data.otherName,
                matchedUserId: data.matchedUserId,
              ),
            ),
          );
          Future.delayed(Duration(milliseconds: 300), _showNextBuzzCard);
        },
        onDismiss: () {
          entry.remove();
          _isBuzzCardShowing = false;
          Future.delayed(Duration(milliseconds: 300), _showNextBuzzCard);
        },
      );
    },
  );
  overlay.insert(entry);
}

class _SlidingBuzzCard extends StatefulWidget {
  final String otherName;
  final String matchedUserId;
  final VoidCallback onConnect;
  final VoidCallback onDismiss;
  const _SlidingBuzzCard(
      {required this.otherName,
      required this.matchedUserId,
      required this.onConnect,
      required this.onDismiss});

  @override
  State<_SlidingBuzzCard> createState() => _SlidingBuzzCardState();
}

class _SlidingBuzzCardState extends State<_SlidingBuzzCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  String? lastMessageText;
  bool _loadingLastMessage = true;
  List<String> _genres = [];
  bool _loadingGenres = true;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 400),
    );
    _offsetAnimation = Tween<Offset>(
      begin: Offset(0, 1.2),
      end: Offset(0, 0),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
    _fetchLastMessage();
    _fetchGenres();
  }

  void _fetchGenres() async {
    setState(() => _loadingGenres = true);
    try {
      print('[BUZZ][DEBUG] Fetching genres for user: ${widget.matchedUserId}');
      
      // Try to get user preferences using proper CosmosRestService
      final preferences = await _cosmosService.find('preferences');
      final userPrefs = preferences.where((pref) => 
        pref['uid'] == widget.matchedUserId || pref['id'] == widget.matchedUserId
      ).toList();
      
      if (userPrefs.isNotEmpty) {
        final userPref = userPrefs.first;
        final genres = (userPref['selectedGenres'] as List<dynamic>?)?.cast<String>() ?? [];
        setState(() {
          _genres = genres;
          _loadingGenres = false;
        });
        print('[BUZZ][DEBUG] Found genres: $genres');
      } else {
        setState(() {
          _genres = [];
          _loadingGenres = false;
        });
        print('[BUZZ][DEBUG] No preferences found for user');
      }
    } catch (e) {
      print('[BUZZ][ERROR] Error fetching genres: $e');
      setState(() {
        _genres = [];
        _loadingGenres = false;
      });
    }
  }

  void _fetchLastMessage() async {
    setState(() => _loadingLastMessage = true);
    try {
      final currentUserId = FirebaseAuth.instance.currentUser!.uid;
      
      // Find all sessions between these two users
      final allSessions = await _cosmosService.find('buzz_sessions', {
        'users': {
          r'$all': [currentUserId, widget.matchedUserId]
        },
        'last_message': {'\$exists': true}  // Only look for sessions with a last message
      });

      if (allSessions.isEmpty) {
        print('[BUZZ][DEBUG] No sessions with feedback messages found');
        setState(() {
          lastMessageText = null;
          _loadingLastMessage = false;
        });
        return;
      }

      // Sort sessions by last message timestamp (newest first)
      allSessions.sort((a, b) {
        try {
          final aTime = DateTime.parse(a['last_message']?['timestamp'] ?? '').millisecondsSinceEpoch;
          final bTime = DateTime.parse(b['last_message']?['timestamp'] ?? '').millisecondsSinceEpoch;
          return bTime.compareTo(aTime);
        } catch (e) {
          print('[BUZZ][ERROR] Error parsing last message timestamps: $e');
          return 0;
        }
      });

      // Get the most recent feedback message
      final lastFeedback = allSessions.first['last_message'];
      final lastMsgText = lastFeedback?['text']?.toString();
      
      setState(() {
        lastMessageText = lastMsgText;
        _loadingLastMessage = false;
      });
      
      print('[BUZZ][DEBUG] Last feedback message: $lastMsgText');
    } catch (e) {
      print('[BUZZ][ERROR] Error fetching last message: $e');
      setState(() {
        lastMessageText = null;
        _loadingLastMessage = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: false,
        child: Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: SlideTransition(
                  position: _offsetAnimation,
                  child: Padding(
                    padding:
                        const EdgeInsets.only(bottom: 40, left: 16, right: 16),
                    child: Material(
                      elevation: 24,
                      borderRadius: BorderRadius.circular(28),
                      color: Colors.transparent,
                      child: Container(
                        width: 320,
                        padding:
                            EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: Colors.white24, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 32,
                              offset: Offset(0, 16),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // BUZZ title
                            Text(
                              'BUZZ',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2,
                                  color: Colors.white),
                            ),
                            SizedBox(height: 8),
                            // Time
                            Text(
                              '10:00',
                              style: TextStyle(
                                  fontSize: 18, 
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'The session will be missed after 10 min',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.white54),
                            ),
                            SizedBox(height: 12),
                            // You've Been Buzzed!
                            Text(
                              "You've Been Buzzed!",
                              style: TextStyle(
                                  fontSize: 16, 
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            SizedBox(height: 12),
                            // Profile image
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: Colors.grey[300],
                              child: Icon(Icons.person,
                                  size: 24, color: Colors.grey[600]),
                            ),
                            SizedBox(height: 8),
                            // Name (make prominent)
                            Text(
                              widget.otherName,
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'wants to connect with you.',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.white54),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 12),
                            // Tags - show actual genres if available
                            if (!_loadingGenres && _genres.isNotEmpty)
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 6,
                                children: _genres.take(2).map((genre) => Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFE3E3E3),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '#$genre',
                                    style: TextStyle(fontSize: 11, color: Colors.black),
                                  ),
                                )).toList(),
                              )
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Color(0xFFE3E3E3),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '#music',
                                      style: TextStyle(fontSize: 11, color: Colors.black),
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Color(0xFFE3E3E3),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '#connect',
                                      style: TextStyle(fontSize: 11, color: Colors.black),
                                    ),
                                  ),
                                ],
                              ),
                            SizedBox(height: 16),
                            // LAST MESSAGE FLASH CARD
                            if (_loadingLastMessage)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Center(
                                    child: CircularProgressIndicator(
                                        color: Colors.white)),
                              )
                            else if (lastMessageText != null &&
                                lastMessageText!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.format_quote,
                                              color: Colors.white70, size: 20),
                                          SizedBox(width: 8),
                                          Text(
                                            'Last message from previous Buzz:',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.white70,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        lastMessageText!,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white,
                                          fontStyle: FontStyle.italic,
                                        ),
                                        maxLines: 6,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: Text(
                                    'No previous conversations yet.',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.white,
                                        fontStyle: FontStyle.italic),
                                  ),
                                ),
                              ),
                            // Connect and Dismiss buttons
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: widget.onConnect,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding:
                                          EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    child: Text(
                                      'Connect',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: widget.onDismiss,
                                    style: OutlinedButton.styleFrom(
                                      side:
                                          BorderSide(color: Color(0xFFBDBDBD)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding:
                                          EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    child: Text(
                                      'Dismiss',
                                      style: TextStyle(
                                          fontSize: 14, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Time-window based flash card system
class TimeWindowBuzzCardManager {
  static final TimeWindowBuzzCardManager _instance =
      TimeWindowBuzzCardManager._internal();
  factory TimeWindowBuzzCardManager() => _instance;
  TimeWindowBuzzCardManager._internal();

  Timer? _timer;
  List<_BuzzCardData> _availableCards = [];
  Set<String> _dailyBuzzedUsers = {};
  bool _isCardShowing = false;
  bool _isActive = false;
  int _cardsShownInCurrentWindow = 0;
  DateTime? _lastCardTime;
  List<DateTime> _scheduledFlashTimes = [];
  int _flashesScheduled = 0;
  final CosmosRestService _cosmosService = CosmosRestService();

  // Callback for UI
  void Function(bool buzzed)? _buzzedCallback;
  void setBuzzedCallback(void Function(bool buzzed) callback) {
    _buzzedCallback = callback;
  }

  Timer? _delayedShowTimer;
  Timer? _repeatShowTimer;

  void start(BuildContext context) {
    if (_isActive) return;
    _isActive = true;
    _loadDailyBuzzedUsers();
    print('[BUZZ][DEBUG] TimeWindowBuzzCardManager: Starting');
    _delayedShowTimer?.cancel();
    _delayedShowTimer = Timer(const Duration(seconds: 30), () {
      _showRandomCard(context);
    });
  }

  void stop() {
    _isActive = false;
    _timer?.cancel();
    _timer = null;
    _delayedShowTimer?.cancel();
    _delayedShowTimer = null;
    _repeatShowTimer?.cancel();
    _repeatShowTimer = null;
    print('[BUZZ][DEBUG] TimeWindowBuzzCardManager: Stopped');
  }

  void addAvailableCard(_BuzzCardData card) {
    if (_dailyBuzzedUsers.contains(card.matchedUserId)) {
      print(
          '[BUZZ][DEBUG] TimeWindowBuzzCardManager: Skipping ${card.otherName} - already buzzed today');
      return;
    }
    _availableCards.add(card);
    print(
        '[BUZZ][DEBUG] TimeWindowBuzzCardManager: Added available card for ${card.otherName} (Total: ${_availableCards.length})');
  }

  void _loadDailyBuzzedUsers() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];
      
      print('[BUZZ][DEBUG] Loading daily buzzed users for date: $today');
      
      // Use proper CosmosRestService to get daily buzz history
      final dailyHistory = await _cosmosService.find('daily_buzz_history');
      final userHistory = dailyHistory.where((history) => 
        history['uid'] == user.uid && history['date'] == today
      ).toList();
      
      _dailyBuzzedUsers = userHistory.map((doc) => doc['userId'] as String).toSet();
      
      print(
          '[BUZZ][DEBUG] TimeWindowBuzzCardManager: Loaded ${_dailyBuzzedUsers.length} daily buzzed users');
      _buzzedCallback?.call(_dailyBuzzedUsers.isNotEmpty);
    } catch (e) {
      print('[BUZZ][ERROR] TimeWindowBuzzCardManager: Error loading daily history: $e');
      _buzzedCallback?.call(false);
    }
  }

  void _markUserAsBuzzedToday(String userId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    _dailyBuzzedUsers.add(userId);
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];
      
      // Create buzz history record using proper CosmosRestService
      final buzzHistoryData = {
        'id': '${currentUser.uid}_${userId}_$today',
        'uid': currentUser.uid,
        'userId': userId,
        'date': today,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      // Insert the history record
      await _cosmosService.insertOne('daily_buzz_history', buzzHistoryData);
      
      print('[BUZZ][DEBUG] TimeWindowBuzzCardManager: Marked $userId as buzzed today');
      _buzzedCallback?.call(true);
    } catch (e) {
      print('[BUZZ][ERROR] TimeWindowBuzzCardManager: Error marking user as buzzed: $e');
    }
  }

  void _showRandomCard(BuildContext context) {
    if (_isCardShowing) {
      print('[BUZZ][DEBUG] TimeWindowBuzzCardManager: Card already showing, skipping flash');
      return;
    }
    if (_availableCards.isEmpty) {
      print('[BUZZ][DEBUG] TimeWindowBuzzCardManager: No cards available');
      return;
    }
    if (_dailyBuzzedUsers.isNotEmpty) {
      print(
          '[BUZZ][DEBUG] TimeWindowBuzzCardManager: User already buzzed today, not showing more cards');
      return;
    }
    final random = Random();
    final selectedIndex = random.nextInt(_availableCards.length);
    final selectedCard = _availableCards[selectedIndex];
    _availableCards.removeAt(selectedIndex);
    _isCardShowing = true;
    _lastCardTime = DateTime.now();
    _cardsShownInCurrentWindow++;
    print(
        '[BUZZ][DEBUG] TimeWindowBuzzCardManager: Flashing card for ${selectedCard.otherName}');
    _showCard(selectedCard);
  }

  void _showCard(_BuzzCardData card) {
    final overlay = Overlay.of(card.context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) {
        return _SlidingBuzzCard(
          otherName: card.otherName,
          matchedUserId: card.matchedUserId,
          onConnect: () {
            entry.remove();
            _isCardShowing = false;
            Navigator.push(
              card.context,
              MaterialPageRoute(
                builder: (context) => BuzzScreen3(
                  userName: card.otherName,
                  matchedUserId: card.matchedUserId,
                ),
              ),
            );
          },
          onDismiss: () {
            entry.remove();
            _isCardShowing = false;
            print(
                '[BUZZ][DEBUG] TimeWindowBuzzCardManager: User dismissed ${card.otherName}');
            // Schedule next card after 30 minutes
            _repeatShowTimer?.cancel();
            _repeatShowTimer = Timer(const Duration(minutes: 30), () {
              if (_availableCards.isNotEmpty && _dailyBuzzedUsers.isEmpty) {
                _showRandomCard(card.context);
              }
            });
          },
        );
      },
    );
    overlay.insert(entry);
  }

  void clearCards() {
    _availableCards.clear();
    print('[BUZZ][DEBUG] TimeWindowBuzzCardManager: Cleared all cards');
  }

  void printStatus() {
    final now = DateTime.now();
    print('[BUZZ][DEBUG] TimeWindowBuzzCardManager Status:');
    print('  Active: $_isActive');
    print('  Card showing: $_isCardShowing');
    print('  Available cards: ${_availableCards.length}');
    print('  Cards shown in current window: $_cardsShownInCurrentWindow');
    print('  Daily buzzed users: ${_dailyBuzzedUsers.length}');
    print(
        '  Current time: ${now.hour}:${now.minute.toString().padLeft(2, '0')}');
    print('  Last card time: $_lastCardTime');
    print('  Timer active: ${_timer?.isActive}');
    print('  Scheduled flashes: $_scheduledFlashTimes');
    print('  Flashes scheduled: $_flashesScheduled');
  }

  // Public method to mark as buzzed from outside
  void markUserAsBuzzedToday(String userId) => _markUserAsBuzzedToday(userId);
}

class TimeWindow {
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final int maxCards;

  TimeWindow({
    required this.startTime,
    required this.endTime,
    required this.maxCards,
  });
}

final TimeWindowBuzzCardManager buzzCardManager = TimeWindowBuzzCardManager();
