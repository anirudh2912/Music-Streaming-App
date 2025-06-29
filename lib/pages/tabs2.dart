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
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:websonix/pages/buzz3.dart';
import 'package:websonix/pages/buzz1.dart';

final List<_BuzzCardData> _buzzCardQueue = [];
bool _isBuzzCardShowing = false;

class TabsScreen extends StatefulWidget {
  final int selectedIndex;

  const TabsScreen({super.key, this.selectedIndex = 0}); // default is 0

  @override
  State<TabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends State<TabsScreen> {
  late int _selectedIndex;
  Set<String> _buzzedUserIds = {};

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
    _startBuzzListener();
  }

  void _startBuzzListener() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;

    FirebaseFirestore.instance.collection('preferences').snapshots().listen((snapshot) async {
      final userDocs = snapshot.docs.where((doc) => doc.id == userId).toList();
      if (userDocs.isEmpty) return;
      final userData = userDocs.first.data() ?? {};
      final List<dynamic> myArtists = userData['selectedArtists'] ?? [];
      final List<dynamic> myGenres = userData['selectedGenres'] ?? [];
      if (myArtists.length < 3 || myGenres.length < 3) return;

      for (final doc in snapshot.docs) {
        if (doc.id == userId || _buzzedUserIds.contains(doc.id)) continue;
        final data = doc.data();
        final List<dynamic> otherArtists = data['selectedArtists'] ?? [];
        final List<dynamic> otherGenres = data['selectedGenres'] ?? [];
        if (otherArtists.length < 3 || otherGenres.length < 3) continue;
        final artistMatches = myArtists.toSet().intersection(otherArtists.toSet()).length;
        final genreMatches = myGenres.toSet().intersection(otherGenres.toSet()).length;
        if (artistMatches >= 3 && genreMatches >= 3) {
          // Fetch name
          String otherName = 'Another user';
          try {
            final userDoc = await FirebaseFirestore.instance.collection('users').doc(doc.id).get();
            if (userDoc.exists) {
              final userData = userDoc.data() as Map<String, dynamic>;
              otherName = userData['username'] ?? userData['email'] ?? 'Another user';
            }
          } catch (e) {}
          if (mounted) {
            Future.delayed(Duration.zero, () {
              showSlidingBuzzCard(context, otherName, doc.id);
            });
          }
          _buzzedUserIds.add(doc.id); // Mark as buzzed
        }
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
                      Navigator.pop(context); // Close the modal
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
        appBar: AppBar(
          leadingWidth: 150,
          toolbarHeight: 70,
          backgroundColor: Color(0xFF140A20),
          leading: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
            child: Row(
              children: [
                Image.asset(
                  'lib/assets/logo.png',
                  fit: BoxFit.fitHeight, // Replace with your actual logo path
                  // height: 30,
                ),
                Image.asset(
                  'lib/assets/websonix.png',
                  fit: BoxFit.contain, // Replace with your actual logo path
                  height: 14,
                ),
              ],
            ),
          ),
          actions: [
            // Text('Premium', style: TextStyle(color: Colors.white, fontSize: 18),),
            PremiumButton(),
            SizedBox(
              width: 10,
            ),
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
        endDrawer: Customdrawer(),
        // body: MusicApp(),
        body: Screens[_selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          backgroundColor: Color(0xff140A20),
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
              backgroundColor: Color(0xFF140A20),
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
              backgroundColor: Color(0xFF140A20),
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
              backgroundColor: Color(0xFF140A20),
              label: 'Library',
            ),
          ],
        ));
  }
}

class _BuzzCardData {
  final BuildContext context;
  final String otherName;
  final String matchedUserId;
  _BuzzCardData(this.context, this.otherName, this.matchedUserId);
}

void showSlidingBuzzCard(BuildContext context, String otherName, String matchedUserId) {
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
  final VoidCallback onConnect;
  final VoidCallback onDismiss;
  const _SlidingBuzzCard({required this.otherName, required this.onConnect, required this.onDismiss});

  @override
  State<_SlidingBuzzCard> createState() => _SlidingBuzzCardState();
}

class _SlidingBuzzCardState extends State<_SlidingBuzzCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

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
                    padding: const EdgeInsets.only(bottom: 40, left: 16, right: 16),
                    child: Material(
                      elevation: 12,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 320,
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // BUZZ title
                            Text(
                              'BUZZ',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2),
                            ),
                            SizedBox(height: 8),
                            // Time
                            Text(
                              '10:00',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'The session will be missed after 10 min',
                              style: TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                            SizedBox(height: 12),
                            // You've Been Buzzed!
                            Text(
                              "You've Been Buzzed!",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 8),
                            // Profile image
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: Colors.grey[300],
                              child: Icon(Icons.person, size: 24, color: Colors.grey[600]),
                            ),
                            SizedBox(height: 8),
                            // Name (make prominent)
                            Text(
                              widget.otherName,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'is recommended based on your interests.',
                              style: TextStyle(fontSize: 12, color: Colors.black54),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 12),
                            // Tags
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFE3E3E3),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '#bollywood',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                                SizedBox(width: 6),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFE3E3E3),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '#Romantic',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16),
                            // Connect and Dismiss buttons
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: widget.onConnect,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Color(0xFF1976D2),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    child: Text(
                                      'Connect',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: widget.onDismiss,
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(color: Color(0xFFBDBDBD)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    child: Text(
                                      'Dismiss',
                                      style: TextStyle(fontSize: 14, color: Colors.black87),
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