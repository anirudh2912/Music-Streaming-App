import 'package:flutter/material.dart';
import 'package:websonix/pages/album.dart';
import 'package:websonix/pages/explorePage.dart';
import 'package:websonix/pages/homepage.dart';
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
    const MusicPlayerScreen(),
    const SuperlistenerScreen(),

  ];


  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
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
              'lib/assets/logo.png',fit: BoxFit.fitHeight, // Replace with your actual logo path
              // height: 30,
            ),
              Image.asset(
              'lib/assets/websonix.png',fit: BoxFit.contain, // Replace with your actual logo path
              height: 14,
            ),
            
            ],
          ),
        ),
        actions: [
          Text('Premium', style: TextStyle(color: Colors.white),),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(Icons.person, color: Colors.white),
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
      items: const [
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
    )
    );
  }
}
