import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../pages/album.dart';

class ArtistBio extends StatefulWidget {
  final Map<String, dynamic> artistData;

  const ArtistBio({
    Key? key,
    required this.artistData,
  }) : super(key: key);

  @override
  State<ArtistBio> createState() => _ArtistBioState();
}

class _ArtistBioState extends State<ArtistBio> {
  bool isExpanded = false;
  final int maxLength = 60;

  @override
  Widget build(BuildContext context) {
    // Fetching the bio from artistData
    String bioText = widget.artistData['bio'] ?? 'No bio available';
    String displayBio = isExpanded
        ? bioText
        : (bioText.length > maxLength
            ? "${bioText.substring(0, maxLength)}..."
            : bioText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bio text with padding
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 16.0), // Add horizontal padding
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.white, fontSize: 16),
              children: [
                TextSpan(text: displayBio),
                WidgetSpan(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        isExpanded = !isExpanded; // Toggle state
                      });
                    },
                    child: Text(
                      isExpanded ? " Read less" : " Read more..",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Display top playlists
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Top Playlists',
              textAlign: TextAlign.left,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              'View all',
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 18,
                decoration: TextDecoration.underline,
                decorationColor: Colors.white,
                decorationThickness: 0.5,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Playlists section (keep as it was)
        SizedBox(
          height: 180,
          width: 800, // Adjust height as needed
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            shrinkWrap:
                true, // Allows ListView to be constrained inside a Column
            physics: const BouncingScrollPhysics(),
            itemCount: 4, // Adjust based on your playlists
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () {
                    // Handle playlist tap
                  },
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: const Color.fromARGB(255, 50, 29, 103),
                    elevation: 4,
                    child: SizedBox(
                      width: 100, // Adjust width as needed
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'lib/assets/am.jpg', // Replace with actual image URL
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Playlist Title", // Replace with actual title
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 20),

        // Fetch and display songs uploaded by the artist
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Songs',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              'View all',
              style: TextStyle(
                fontSize: 18,
                decoration: TextDecoration.underline,
                decorationColor: Colors.white,
                decorationThickness: 0.5,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        FutureBuilder<QuerySnapshot>(
          future: FirebaseFirestore.instance
              .collection('nfts')
              .where('artist',
                  isEqualTo:
                      widget.artistData['stageName']) // Filter by artist name
              .get(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Center(child: Text('Error fetching songs'));
            }

            final songs = snapshot.data?.docs ?? [];

            return ListView.builder(
              physics:
                  const NeverScrollableScrollPhysics(), // Disable scrolling
              shrinkWrap:
                  true, // Allow ListView to be inside SingleChildScrollView
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final songData = songs[index].data() as Map<String, dynamic>;

                // Convert IPFS URL to HTTP URL
                String imageUrl = songData['image'] ?? 'default_image_url';
                if (imageUrl.startsWith('ipfs://')) {
                  imageUrl =
                      imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Card(
                    color: const Color(0xFF251440),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imageUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 50,
                              height: 50,
                              color: Colors.grey,
                              child: const Icon(Icons.error),
                            );
                          },
                        ),
                      ),
                      title: Text(
                        songData['name'] ?? 'Unknown Song',
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        songData['artist'] ?? 'Unknown Artist',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
