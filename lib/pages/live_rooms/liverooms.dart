import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:websonix/pages/live_rooms/highlights.dart';
import 'package:websonix/pages/live_rooms/live_stream_screen.dart';

class InteractiveRoomsScreen extends StatefulWidget {
  const InteractiveRoomsScreen({super.key});

  @override
  State<InteractiveRoomsScreen> createState() => _InteractiveRoomsScreenState();
}

class _InteractiveRoomsScreenState extends State<InteractiveRoomsScreen> {
  bool isUpcomingSelected = true;

  final List<String> roomList = List.generate(6, (index) => 'Aniruth Ravi');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E102A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Interactive Rooms",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  )
                ],
              ),
      
              const SizedBox(height: 16),
      
              // Tabs
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isUpcomingSelected = true;
                      });
                    },
                    child: _buildTabButton("Upcoming", isUpcomingSelected),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isUpcomingSelected = false;
                      });
                    },
                    child: _buildTabButton("Ongoing", !isUpcomingSelected),
                  ),
                ],
              ),
      
              const SizedBox(height: 24),
              
              // Content in Expanded to make it scrollable and sized properly
              Expanded(
                child: ListView(
                  children: [
                    // Artists
                    _buildSection("Artists", roomList),
                    
                    const SizedBox(height: 24),
                    
                    // SuperFans
                    _buildSection("SuperFans", roomList),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(String title, bool selected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? Colors.pinkAccent : Colors.transparent,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white),
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<String> items) {
    final bool live = true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const Text(
              "View all",
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Responsive Grid layout
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.6,
          ),
          itemBuilder: (context, index) {
            // return _buildRoomCard(items[index], );
            if(title == "SuperFans"){
            return _buildRoomCard(items[index], false);
            }else{
            return _buildRoomCard(items[index], true);
            }
          },
        ),
      ],
    );
  }

  Widget _buildRoomCard(String name, bool livee) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF30164F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.asset(
                    'lib/assets/interact/rooms.jpeg',
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const Positioned(
                  top: 8,
                  right: 8,
                  child: Text(
                    "35min ago",
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7A45E5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                minimumSize: const Size(80, 30),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => livee ? const LiveStreamScreen() : HighlightsScreen(),
                  ),
                );
              },
              child: livee ? const Text("Join") : Text('Highlights'),
            ),
          ),
        ],
      ),
    );
  }
}