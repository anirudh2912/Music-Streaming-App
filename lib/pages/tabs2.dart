import 'package:flutter/material.dart';
import 'package:websonix/components/vibe_components.dart';
import 'package:websonix/pages/ai_dj.dart';
import 'package:websonix/pages/album.dart';
import 'package:websonix/pages/blend/blend_screen.dart';
import 'package:websonix/pages/explorePage.dart';
import 'package:websonix/pages/homepage.dart';
import 'package:websonix/pages/prompttp/prompt_to_playlist.dart';
import 'superListenerScreen.dart';

class TabsScreen extends StatefulWidget {
  const TabsScreen({super.key});

  @override
  State<TabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends State<TabsScreen> {
  int _selectedIndex = 0;

  final List<Widget> Screens = [
    const Homepage(),
    ExplorePage(),
    Homepage(),
    const MusicPlayerScreen(),
    const SuperlistenerScreen(),
  ];

  void _onItemTapped(int index) {
    if (index == 2) {
      showModalBottomSheet(
        isScrollControlled: true,
        context: context,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Color(0xFF362551),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        barrierColor: Colors.black54,
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.5,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white54,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              VibeComponents(
                title: 'Playlist',
                onTap: () {},
              ),
              VibeComponents(
                title: 'Blend',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BlendScreen(),
                    ),
                  );
                },
              ),
              VibeComponents(
                title: 'Jam',
                onTap: () {},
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
                  Navigator.push(context,
                      MaterialPageRoute(builder: (context) => AiDjScreen()));
                },
              ),
            ],
          ),
        ),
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
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(
                Icons.person,
                color: Colors.white,
                size: 32,
              ),
            ),
          ],
        ),
        drawer: Drawer(),
        // body: MusicApp(),
        body: Screens[_selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          backgroundColor: Color(0xff140A20),
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          items: [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              backgroundColor: Color(0xFF140A20),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search),
              backgroundColor: Color(0xFF140A20),
              label: 'Search',
            ),
            BottomNavigationBarItem(
              icon: Image.asset(
                'lib/assets/icons/vibe.png',
                height: 24,
                width: 24,
              ),
              backgroundColor: Color(0xFF362551),
              label: 'Vibe',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.star_purple500),
              backgroundColor: Color(0xFF140A20),
              label: 'Vibe',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.library_add),
              backgroundColor: Color(0xFF140A20),
              label: 'Library',
            ),
          ],
        ));
  }
}

class PremiumButton extends StatelessWidget {
  const PremiumButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {}, // Define your action
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white, // Button color
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30), // Oval shape
        ),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Padding
      ),
      child: Text(
        'Premium',
        style: TextStyle(color: Colors.black, fontSize: 12),
      ),
    );
  }
}
