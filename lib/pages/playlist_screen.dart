import 'package:flutter/material.dart';
import 'package:websonix/pages/playlist_list.dart';

import '../components/premium_button_appbar.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  final List<Map<String, String>> songs = List.generate(
    5,
    (index) => {
      'title': 'On My Way',
      'artist': 'Alan Walker, Sabrina Carpenter, Farruko',
    },
  );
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
                'lib/assets/logo_white bg 1.png',
                fit: BoxFit.fitHeight, // Replace with your actual logo path
                // height: 30,
              ),
              Image.asset(
                'lib/assets/websonix.png',
                fit: BoxFit.contain, // Replace with your actual logo path
                height: 14,
              ),
            ],
          ),
        ),
        actions: [
          // Text('Premium', style: TextStyle(color: Colors.white, fontSize: 18),),
          PremiumButton(),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(
              Icons.person,
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              children: [
                // row
                TextField(
                  decoration: InputDecoration(
                    hintText: "Search here",
                    hintStyle: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                    // Dark background
                    prefixIcon:
                        Icon(Icons.search, color: Colors.white), // Search icon
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30), // Rounded edges
                      borderSide: BorderSide(
                          color: Colors.white, width: 1.5), // White border
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide(color: Colors.white, width: 1.5),
                    ),
                    // focusedBorder: OutlineInputBorder(
                    //   borderRadius: BorderRadius.circular(30),
                    //   borderSide: BorderSide(color: Colors.white, width: 2),
                    // ),
                    contentPadding:
                        EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                  ),
                  style: TextStyle(color: Colors.white), // Text color
                  cursorColor: Colors.white, // Cursor color
                ),
                Divider(
                  color: Colors.transparent,
                ),
                GestureDetector(
                  onTap: () {},
                  child: Container(
                      height: 250,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blueAccent,
                              blurRadius: 10,
                            ),
                          ]),
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: Image.asset('lib/assets/tame.jpg'))),
                ),

                SizedBox(
                  height: 20,
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: Icon(Icons.skip_previous,
                          color: Colors.white, size: 40),
                      onPressed: () {
                        // Handle previous action
                      },
                    ),
                    SizedBox(width: 20),
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white, // Background color of play button
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 10,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: Icon(Icons.play_arrow,
                            color: Colors.blue, size: 50),
                        onPressed: () {
                          // Handle play action
                        },
                      ),
                    ),
                    SizedBox(width: 20),
                    IconButton(
                      icon:
                          Icon(Icons.skip_next, color: Colors.white, size: 40),
                      onPressed: () {
                        // Handle next action
                      },
                    ),
                  ],
                ),
                //     SizedBox(height: 10),
                // Padding(
                //   padding: const EdgeInsets.symmetric(horizontal: 16),
                //   child: Row(
                //     children: [
                //       Text('Playlist #1',
                //                         style: TextStyle(
                //               fontSize: 22,
                //               fontWeight: FontWeight.bold,
                //               color: Colors.white,
                //                         ),
                //                       ),
                //     ],
                //   ),
                // ),

                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12, // Adjust the size as needed
                        backgroundColor: Colors.blue, // Avatar background color
                        child: Text(
                          'A', // First letter of the name
                          style: TextStyle(
                            color: Colors.white, // Text color
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(width: 10), // Space between avatar and name
                      Text(
                        'Aditya',
                        style: TextStyle(
                          color: Colors.white, // Username text color
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Liked Songs Header
                Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                      ),
                      child: Text(
                        'Liked Songs',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Spacer(),
                    Icon(
                      Icons.share,
                      color: Colors.white,
                    )
                  ],
                ),
                Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'Public',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),

                // Add a song button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.grey[800],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.add, color: Colors.white, size: 30),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Add a song',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20),

                // Liked Songs List

                //  Expanded(
                //     child:
                ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      title: Text(
                        songs[index]['title']!,
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      subtitle: Text(
                        songs[index]['artist']!,
                        style: TextStyle(color: Colors.grey[400]),
                      ),
                      trailing:
                          Icon(Icons.play_arrow, color: Colors.blue, size: 30),
                    );
                  },
                ),
                // ),

                // Expanded(
                //   child:
                //   ListView.builder(
                //     itemCount: 2, // Change this based on your data
                //     itemBuilder: (context, index) {
                //       return ListTile(
                //         leading: ClipRRect(
                //           borderRadius: BorderRadius.circular(8),
                //           child: Image.asset(
                //             'lib/assets/goa.jpg', // Change with actual song cover
                //             width: 50,
                //             height: 50,
                //             fit: BoxFit.cover,
                //           ),
                //         ),
                //         title: Text(
                //           'On My Way',
                //           style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                //         ),
                //         subtitle: Text(
                //           'Alan Walker, Sabrina Carpenter, Farruko',
                //           style: TextStyle(color: Colors.grey),
                //         ),
                //         trailing: Icon(Icons.more_vert, color: Colors.white),
                //       );
                //     },
                //   ),
                // ),

                // Suggested Songs Header
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 10),
                  child: Text(
                    'Suggested Songs',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),

                // Suggested Songs List
                Column(
                  children: List.generate(2, (index) {
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'lib/assets/am.jpg', // Change with actual song cover
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: Text(
                        'On My Way',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Alan Walker, Sabrina Carpenter, Farruko',
                        style: TextStyle(color: Colors.grey),
                      ),
                      trailing: CircleAvatar(
                        backgroundColor: Color(0xffA28DF6),
                        child: Icon(Icons.add, color: Colors.white),
                      ),
                    );
                  }),
                ),
              ],
            )),
      ),
    );
  }
}
