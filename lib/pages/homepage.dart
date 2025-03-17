import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../components/playlist_card.dart';
import '../pages/artist_details.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Grid Section
                SizedBox(
                  height: 200,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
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
                    stream: FirebaseFirestore.instance
                        .collection('nfts')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                            child: Text('Something went wrong'));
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
                // Placeholder for new releases
              ],
            ),
          ),
          Consumer<MusicPlayerProvider>(builder: (context, musicPlayer, _) {
            return const SizedBox.shrink();
          }),
        ],
      ),
    );
  }

  Widget _buildNFTCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final metadata = data['metadata'] as Map<String, dynamic>;

    String imageUrl = metadata['image'] ?? '';
    String musicFileUrl = data['musicFileUrl'] ?? '';
    String songName = metadata['name'] ?? 'Unknown';
    String artistName = data['artist'] ?? 'Unknown Artist';

    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }

    return GestureDetector(
      onTap: () {
        // Update the MusicPlayerProvider with the selected song details
        context.read<MusicPlayerProvider>().playSong(
              songName,
              artistName,
              imageUrl,
              musicFileUrl,
            );
      },
      child: Container(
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
                    songName,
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
                          final artistImage = artistData['profilePicture'] ??
                              'default_image_url';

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
                      artistName,
                      style: const TextStyle(
                        color: Color(0xFF706687),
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
      ),
    );
  }
}
