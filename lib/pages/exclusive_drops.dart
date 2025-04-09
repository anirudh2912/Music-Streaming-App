import 'package:flutter/material.dart';

class ExclusiveDrops extends StatelessWidget {
  const ExclusiveDrops({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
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
