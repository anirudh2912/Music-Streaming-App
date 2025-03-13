import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';

import '../components/playlist_card.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  @override
  Widget build(BuildContext context) {

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final List<Map<String, String>> playlists = List.generate(
      10,
      (index) => {
        "title": index % 3 == 0
            ? "Kabira"
            : index % 3 == 1
                ? "Bunny Theme"
                : "Badtameez Dil",
        "artist": "Arijit Singh, ARR",
        "image": "lib/assets/am.jpg", // Replace with your asset image
      },
    );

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
                      color:Color(0xff251440),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 6,
                          offset: const Offset(2, 4),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                      //image
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.asset('lib/assets/starboy.jpg',fit: BoxFit.contain,)),

                      SizedBox(width: 10,),
                      // name
                      Text('Playlist')
                      ],
                    )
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
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,),
                      ),
                    ),
                    SizedBox(width: 10,),
                    Expanded(
                      flex: 1, // Takes 1/3rd of the available space
                      child: Image.asset('lib/assets/dragons.png',height: 200,
                          fit: BoxFit.fitHeight),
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
              height: 320, // Adjust height as needed
              child: ListView.builder(
                scrollDirection:
                    Axis.horizontal, // Enables horizontal scrolling
                itemCount: (playlists.length / 2).ceil(), // Number of columns
                itemBuilder: (context, colIndex) {
                  int firstIndex = colIndex * 2;
                  int secondIndex = firstIndex + 1;

                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (firstIndex < playlists.length)
                          PlaylistCard(
                            title: playlists[firstIndex]["title"]!,
                            artist: playlists[firstIndex]["artist"]!,
                            image: playlists[firstIndex]["image"]!,
                          ),
                        const SizedBox(height: 10), // Spacing between rows
                        if (secondIndex < playlists.length)
                          PlaylistCard(
                            title: playlists[secondIndex]["title"]!,
                            artist: playlists[secondIndex]["artist"]!,
                            image: playlists[secondIndex]["image"]!,
                          ),
                      ],
                    ),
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
}



// import 'package:flutter/material.dart';
// import 'package:marquee/marquee.dart';
// import '../components/playlist_card.dart';

// class Homepage extends StatefulWidget {
//   const Homepage({super.key});

//   @override
//   State<Homepage> createState() => _HomepageState();
// }

// class _HomepageState extends State<Homepage> {
//   @override
//   Widget build(BuildContext context) {
//     final screenWidth = MediaQuery.of(context).size.width;
//     final screenHeight = MediaQuery.of(context).size.height;

//     final List<Map<String, String>> playlists = List.generate(
//       10,
//       (index) => {
//         "title": index % 3 == 0
//             ? "Kabira"
//             : index % 3 == 1
//                 ? "Bunny Theme"
//                 : "Badtameez Dil",
//         "artist": "Arijit Singh, ARR",
//         "image": "lib/assets/am.jpg", // Replace with your asset image
//       },
//     );

//     return SingleChildScrollView(
//       child: Padding(
//         padding: EdgeInsets.all(screenWidth * 0.04),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Grid Section
//             SizedBox(
//               height: screenHeight * 0.25,
//               child: GridView.builder(
//                 gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//                   crossAxisCount: screenWidth > 600 ? 3 : 2,
//                   childAspectRatio: 3.5,
//                   mainAxisSpacing: screenHeight * 0.02,
//                   crossAxisSpacing: screenWidth * 0.03,
//                 ),
//                 itemCount: 6, // Number of items
//                 itemBuilder: (context, index) {
//                   return Container(
//                     decoration: BoxDecoration(
//                       color: index == 0 ? Colors.black : Colors.green,
//                       borderRadius: BorderRadius.circular(15),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withOpacity(0.2),
//                           blurRadius: 6,
//                           offset: const Offset(2, 4),
//                         )
//                       ],
//                     ),
//                     child: Center(
//                       child: Text(
//                         "Item ${index + 1}",
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),

//             SizedBox(height: screenHeight * 0.03),

//             // Highlighted Section
//             Container(
//               decoration: BoxDecoration(
//                 gradient:
//                     LinearGradient(colors: [Color(0xff4f4138), Color(0xff040404)]),
//                 borderRadius: BorderRadius.circular(20),
//                 boxShadow: [
//                   BoxShadow(
//                     blurRadius: 8,
//                     offset: const Offset(0, 4),
//                   )
//                 ],
//               ),
//               height: screenHeight * 0.2,
//               child: Padding(
//                 padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                   children: [
//                     Expanded(
//                       flex: 2,
//                       child: Text(
//                         'Top Songs of the week...',
//                         style: TextStyle(fontSize: screenWidth * 0.05, fontWeight: FontWeight.bold),
//                       ),
//                     ),
//                     SizedBox(width: screenWidth * 0.02),
//                     Expanded(
//                       flex: 1,
//                       child: Image.asset('lib/assets/dragons.png',
//                           height: screenHeight * 0.2, fit: BoxFit.fitHeight),
//                     ),
//                   ],
//                 ),
//               ),
//             ),

//             SizedBox(height: screenHeight * 0.03),

//             Text(
//               'New Releases',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontSize: screenWidth * 0.06,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),

//             SizedBox(height: screenHeight * 0.02),

//             SizedBox(
//               height: screenHeight * 0.45,
//               child: ListView.builder(
//                 scrollDirection: Axis.horizontal,
//                 itemCount: (playlists.length / 2).ceil(),
//                 itemBuilder: (context, colIndex) {
//                   int firstIndex = colIndex * 2;
//                   int secondIndex = firstIndex + 1;

//                   return Padding(
//                     padding: EdgeInsets.only(right: screenWidth * 0.03),
//                     child: Column(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         if (firstIndex < playlists.length)
//                           PlaylistCard(
//                             title: playlists[firstIndex]["title"]!,
//                             artist: playlists[firstIndex]["artist"]!,
//                             image: playlists[firstIndex]["image"]!,
//                           ),
//                         SizedBox(height: screenHeight * 0.02),
//                         if (secondIndex < playlists.length)
//                           PlaylistCard(
//                             title: playlists[secondIndex]["title"]!,
//                             artist: playlists[secondIndex]["artist"]!,
//                             image: playlists[secondIndex]["image"]!,
//                           ),
//                       ],
//                     ),
//                   );
//                 },
//               ),
//             ),

//             SizedBox(height: screenHeight * 0.02),

//             Container(
//               height: screenHeight * 0.1,
//               padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.04, vertical: screenHeight * 0.01),
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(25),
//                 gradient: const LinearGradient(
//                   colors: [Color(0xFF251440), Color(0xFF7447C0)],
//                   begin: Alignment.centerLeft,
//                   end: Alignment.centerRight,
//                 ),
//               ),
//               child: Row(
//                 crossAxisAlignment: CrossAxisAlignment.center,
//                 children: [
//                   ClipRRect(
//                     borderRadius: BorderRadius.circular(50),
//                     child: Image.asset(
//                       'lib/assets/goa.jpg',
//                       width: screenWidth * 0.12,
//                       height: screenWidth * 0.12,
//                       fit: BoxFit.cover,
//                     ),
//                   ),
//                   SizedBox(width: screenWidth * 0.03),
//                   Expanded(
//                     child: SizedBox(
//                       height: screenHeight * 0.025,
//                       child: Marquee(
//                         text: 'Very Long Song Name',
//                         style: TextStyle(
//                           color: Colors.white,
//                           fontSize: screenWidth * 0.04,
//                           fontWeight: FontWeight.bold,
//                         ),
//                         velocity: 30.0,
//                         pauseAfterRound: Duration(seconds: 1),
//                         startPadding: 10.0,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             )
//           ],
//         ),
//       ),
//     );
//   }
// }
