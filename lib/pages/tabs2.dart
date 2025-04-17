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

class TabsScreen extends StatefulWidget {
  final int selectedIndex;

  const TabsScreen({super.key, this.selectedIndex = 0}); // default is 0

  @override
  State<TabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends State<TabsScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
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
