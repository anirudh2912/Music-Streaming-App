import 'package:flutter/material.dart';
import 'package:websonix/pages/live_events/event_detail_screen.dart';

class LiveEventScreen extends StatelessWidget {
  const LiveEventScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.pink[50],
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search bar
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: screenSize.width * 0.05,
                vertical: screenSize.height * 0.02,
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search any event',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey[200],
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),

            // Event categories
            Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: screenSize.width * 0.05),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildCategoryChip('Concerts'),
                    SizedBox(width: screenSize.width * 0.03),
                    _buildCategoryChip('Virtual Events'),
                    SizedBox(width: screenSize.width * 0.03),
                    _buildCategoryChip('Fan Meets'),
                  ],
                ),
              ),
            ),

            // Featured event image
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: screenSize.width * 0.05,
                vertical: screenSize.height * 0.02,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'lib/assets/featured_image.png', // Ensure path is correct in pubspec.yaml
                  width: double.infinity,
                  height: screenSize.height * 0.2,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            // Event cards list
            Expanded(
              child: ListView(
                padding:
                    EdgeInsets.symmetric(horizontal: screenSize.width * 0.05),
                children: [
                  _buildEventCard(
                    context,
                    title: 'Music Festival 2025',
                    description:
                        'Join us for an electrifying music experience!',
                    location: 'New York City, NY',
                    imagePath: 'lib/assets/event1.png',
                  ),
                  SizedBox(height: screenSize.height * 0.02),
                  _buildEventCard(
                    context,
                    title: 'Tech Conference',
                    description: 'Explore the latest in AI and Robotics!',
                    location: 'San Francisco, CA',
                    imagePath: 'lib/assets/event2.png',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Category Chip Widget
  Widget _buildCategoryChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black)),
    );
  }

  // Event Card Widget
  Widget _buildEventCard(
    BuildContext context, {
    required String title,
    required String description,
    required String location,
    required String imagePath,
  }) {
    final Size screenSize = MediaQuery.of(context).size;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventDetailScreen(image: imagePath),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event image
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              child: Image.asset(
                imagePath,
                width: double.infinity,
                height: screenSize.height * 0.15,
                fit: BoxFit.cover,
              ),
            ),

            Padding(
              padding: EdgeInsets.all(screenSize.width * 0.04),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: screenSize.width * 0.045,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: screenSize.height * 0.005),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: screenSize.width * 0.035,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: screenSize.height * 0.005),
                  Text(
                    location,
                    style: TextStyle(
                      fontSize: screenSize.width * 0.035,
                      color: Colors.grey[800],
                    ),
                  ),
                ],
              ),
            ),

            // Bottom section
            Padding(
              padding: EdgeInsets.only(
                left: screenSize.width * 0.04,
                right: screenSize.width * 0.04,
                bottom: screenSize.height * 0.015,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: EdgeInsets.symmetric(
                        vertical: screenSize.height * 0.015,
                        horizontal: screenSize.width * 0.05,
                      ),
                    ),
                    child: const Text('Explore Now'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
