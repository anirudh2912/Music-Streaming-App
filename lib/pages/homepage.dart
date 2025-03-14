import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../components/playlist_card.dart';
import '../pages/artist_details.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  @override
  Widget build(BuildContext context) {
    // List<Map<String, String>> songs = [
    //   {
    //     "title": "Kaavaala",
    //     "artist": "Anirudh Ravichander",
    //     "image":
    //         "https://via.placeholder.com/150" // Replace with actual image URL
    //   },
    //   {
    //     "title": "Kaavaala",
    //     "artist": "Anirudh Ravichander",
    //     "image": "https://via.placeholder.com/150"
    //   },
    //   {
    //     "title": "Kaavaala",
    //     "artist": "Anirudh Ravichander",
    //     "image": "https://via.placeholder.com/150"
    //   },
    //   {
    //     "title": "Kaavaala",
    //     "artist": "Anirudh Ravichander",
    //     "image": "https://via.placeholder.com/150"
    //   },
    // ];

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Grid Section
            SizedBox(
              height: 200,
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 3.5,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                ),
                itemCount: 6, // Number of items
                itemBuilder: (context, index) {
                  return Container(
                    decoration: BoxDecoration(
                      color: index == 0 ? Colors.black : Colors.green,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 6,
                          offset: const Offset(2, 4),
                        )
                      ],
                    ),
                    child: Center(
                      child: Text(
                        "Item ${index + 1}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Highlighted Section
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [Color(0xff4f4138), Color(0xff040404)]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    // color: Colors.amber.withOpacity(0.5),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              height: 150,
              // child: const Center(
              //   child: Text(
              //     "Featured Content",
              //     style: TextStyle(
              //       fontSize: 20,
              //       fontWeight: FontWeight.bold,
              //     ),
              //   ),
              // ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      flex: 2, // Takes 2/3rd of the available space
                      child: Text(
                        'Top Songs of the week...',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 10,
                    ),
                    Expanded(
                      flex: 1, // Takes 1/3rd of the available space
                      child: Image.asset('lib/assets/dragons.png',
                          height: 200, fit: BoxFit.fitHeight),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // New Releases Section
            const Text(
              'New Releases',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              height: 420,
              child: StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance.collection('nfts').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Something went wrong'));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? [];

                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: (docs.length / 2).ceil(),
                    itemBuilder: (context, colIndex) {
                      int firstIndex = colIndex * 2;
                      int secondIndex = firstIndex + 1;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (firstIndex < docs.length)
                              _buildNFTCard(docs[firstIndex]),
                            const SizedBox(height: 8),
                            if (secondIndex < docs.length)
                              _buildNFTCard(docs[secondIndex]),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            SizedBox(
              height: 10,
            ),

            Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF251440),
                    Color(0xFF7447C0)
                  ], // Purple gradient
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Album Art
                  ClipRRect(
                    borderRadius: BorderRadius.circular(50),
                    child: Image.asset(
                      'lib/assets/goa.jpg', // Replace with actual image URL
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Song Title
                  Expanded(
                    child: SizedBox(
                      height: 20, // Adjust height as needed
                      child: Marquee(
                        text: 'Very Long Song Name',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        scrollAxis: Axis.horizontal,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        blankSpace: 50.0,
                        velocity: 30.0, // Speed of scrolling
                        pauseAfterRound:
                            Duration(seconds: 1), // Pause before repeating
                        startPadding: 10.0,
                      ),
                    ),
                  ),

                  // Playback Controls
                  IconButton(
                    icon: const Icon(Icons.skip_previous,
                        color: Colors.white, size: 30),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.pause_circle_outline,
                        color: Colors.white, size: 36),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next,
                        color: Colors.white, size: 30),
                    onPressed: () {},
                  ),

                  // Repeat and Favorite Icons
                  IconButton(
                    icon:
                        const Icon(Icons.repeat, color: Colors.white, size: 24),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.favorite_border,
                        color: Colors.white, size: 24),
                    onPressed: () {},
                  ),
                ],
              ),
            )
            // Placeholder for new releases
          ],
        ),
      ),
    );
  }

  Widget _buildNFTCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final metadata = data['metadata'] as Map<String, dynamic>;

    String imageUrl = metadata['image'] ?? '';

    // Convert IPFS URL to HTTP URL
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    print('Artist Name: ${data['artist']}');
    print('Artist Image: $imageUrl'); // Updated to print the modified image URL

    return Container(
      width: 140,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF251440), // Card background color
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            child: Image.network(
              imageUrl,
              width: 140,
              height: 140,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 140,
                  height: 140,
                  color: Colors.grey,
                  child: const Icon(Icons.error),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metadata['name'] ?? 'Unknown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                GestureDetector(
                  onTap: () async {
                    try {
                      final artistName = data['artist'] ?? 'Unknown Artist';
                      print(
                          'Fetching artist data for: $artistName'); // Log the artist name

                      // Fetch artist data from Firestore based on the artist name
                      final artistQuery = await FirebaseFirestore.instance
                          .collection('artists')
                          .where('stageName',
                              isEqualTo:
                                  artistName) // Use stageName for querying
                          .get();

                      if (artistQuery.docs.isNotEmpty) {
                        final artistData = artistQuery.docs.first.data()
                            as Map<String, dynamic>;
                        final artistImage =
                            artistData['profilePicture'] ?? 'default_image_url';

                        // Navigate to the artist details page
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ArtistDetails(
                              artistName:
                                  artistData['stageName'] ?? 'Unknown Artist',
                              artistImage: artistImage,
                              artistData: artistData,
                            ),
                          ),
                        );
                      } else {
                        print('Artist not found');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Artist not found'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    } catch (e) {
                      print('Error navigating to artist details: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text('Error navigating to artist details: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: Text(
                    data['artist'] ?? 'Unknown Artist',
                    style: const TextStyle(
                      color: Color(0xFF706687), // Keep the original color
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
