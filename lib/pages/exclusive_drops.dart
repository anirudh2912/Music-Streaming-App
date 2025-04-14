import 'package:flutter/material.dart';
import 'package:websonix/pages/exclusive_drops/your_exclusive_streams_screen.dart';

class ExclusiveDrops extends StatelessWidget {
  const ExclusiveDrops({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Original ExclusiveDrops content
        Container(
          color: const Color(0xFF14082B),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Featured Drops Section
                  Container(
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 58, 29, 104),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: const Text(
                            'Featured Drops',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildFeaturedCard('lib/assets/chaleya.png'),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildFeaturedCard('lib/assets/chaleya.png'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Trending Exclusive Drop Section
                  const Text(
                    'Trending Exclusive Drop',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Grid for trending drops
                  GridView.count(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                      _buildTrendingCard('lib/assets/chaleya.png'),
                    ],
                  ),

                  // Bottom spacing
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
        
        // Translucent lock overlay
        Container(
          color: Colors.black.withOpacity(0.7), // Translucent background
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Lock icon
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.purple.withOpacity(0.5),
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 60,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                
                // Unlock button
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8A2BE2), Color(0xFF4B0082)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.5),
                        spreadRadius: 1,
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      // Navigation logic
                      Navigator.push(context, MaterialPageRoute(builder: (context) => YourExclusiveStreamsScreen(),)); // Replace with your navigation route
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text(
                      'Unlock Exclusive Content',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 20),
                // Additional text explanation
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Get premium access to view exclusive drops and limited editions',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedCard(String imagePath) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 1.2,
        child: Image.asset(
          imagePath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildTrendingCard(String imagePath) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        imagePath,
        fit: BoxFit.cover,
      ),
    );
  }
}