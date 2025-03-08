import 'package:flutter/material.dart';

import '../pages/album.dart';

class ArtistBio extends StatefulWidget {
  const ArtistBio({super.key});

  @override
  State<ArtistBio> createState() => _ArtistBioState();
}

class _ArtistBioState extends State<ArtistBio> {
  @override
  Widget build(BuildContext context) {
    bool isExpanded = false;
    final String fullText =
        "Arijit Singh is an Indian playback singer and music composer. The recipient of several awards.Arijit Singh is an Indian playback singer and music composer. The recipient of several awards.Arijit Singh is an Indian playback singer and music composer. The recipient of several awards.Arijit Singh is an Indian playback singer and music composer. The recipient of several awards.";
    final int maxLength = 60;

    List<Map<String, String>> songs = [
      {
        "title": "Kaavaala",
        "artist": "Anirudh Ravichander",
        "image":
            "https://via.placeholder.com/150" // Replace with actual image URL
      },
      {
        "title": "Kaavaala",
        "artist": "Anirudh Ravichander",
        "image": "https://via.placeholder.com/150"
      },
      {
        "title": "Kaavaala",
        "artist": "Anirudh Ravichander",
        "image": "https://via.placeholder.com/150"
      },
      {
        "title": "Kaavaala",
        "artist": "Anirudh Ravichander",
        "image": "https://via.placeholder.com/150"
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // bio text
        RichText(
          text: TextSpan(
            style: const TextStyle(color: Colors.white, fontSize: 16),
            children: [
              TextSpan(
                text: isExpanded
                    ? fullText
                    : "${fullText.substring(0, maxLength)}...", // Show limited text
              ),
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

        const SizedBox(height: 20),
        // playlists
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
                decoration: TextDecoration.underline, decorationColor: Colors.white, decorationThickness: 0.5
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        SizedBox(
          height: 180,
          width: 800, // Adjust height as needed
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            shrinkWrap:
                true, // Allows ListView to be constrained inside a Column
            physics: BouncingScrollPhysics(),
            itemCount: songs.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () {
                    // Navigator.push(
                    //     context,
                    //     MaterialPageRoute(
                    //         builder: (context) => ArtistProfileScreen()));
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
                              'lib/assets/am.jpg',
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            songs[index]["title"]!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            songs[index]["artist"]!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                              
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
        // songs

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Songs',style: TextStyle(fontSize: 22,
                fontWeight: FontWeight.bold,
            ),),
            Text('View all', style: TextStyle(fontSize: 18, decoration: TextDecoration.underline,           decorationColor: Colors.white,
          decorationThickness: 0.5,),),
          ],
        ),
        SizedBox(height: 20,),
        ListView(
                physics: const NeverScrollableScrollPhysics(), // Disable list's own scrolling
                shrinkWrap: true, // Allow ListView to be inside SingleChildScrollView
                children: const [
                  SongTile(title: "Balam Pichkari", artist: "Pritam, Benny Dayal", duration: "4:48"),
                  SongTile(title: "Ilahi", artist: "Pritam, Benny Dayal", duration: "3:48"),
                  SongTile(title: "Balam Pichkari", artist: "Pritam, Benny Dayal", duration: "4:48"),
                  SongTile(title: "Ilahi", artist: "Pritam, Benny Dayal", duration: "3:48"),
                ],
              ),
      ],
    );
  }
}
