import 'package:flutter/material.dart';
import 'package:websonix/components/fav_ai_dj_card.dart';
import 'package:websonix/components/feedback.dart';

class AiDjOptionsScreen extends StatefulWidget {
  const AiDjOptionsScreen({super.key});

  @override
  State<AiDjOptionsScreen> createState() => _AiDjOptionsScreenState();
}

class _AiDjOptionsScreenState extends State<AiDjOptionsScreen> {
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
        title: Text(
          "Your DJ",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),

      // body: Column(
      //   children: [
      //     Expanded(
      //         child:
      //         ListView.builder(
      //           shrinkWrap: true,
      //           itemCount: songs.length,
      //           itemBuilder: (context, index) {
      //             return ListTile(
      //               leading: Container(
      //                 width: 50,
      //                 height: 50,
      //                 decoration: BoxDecoration(
      //                   color: Colors.white,
      //                   borderRadius: BorderRadius.circular(8),
      //                 ),
      //               ),
      //               title: Text(
      //                 songs[index]['title']!,
      //                 style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      //               ),
      //               subtitle: Text(songs[index]['artist']!,style: TextStyle(color: Colors.grey[400]),),
      //               trailing: Icon(Icons.play_arrow, color: Colors.blue, size: 30),
      //             );
      //           },
      //         ),
      //       ),

      //       Container(
      //         height: 40,
      //         child: Text('FeedBack'),
      //       )
      //   ],
      // ),

      //    body: SingleChildScrollView(
      //      child: Padding(
      //        padding: const EdgeInsets.all(16.0),
      //        child: Column(
      //         crossAxisAlignment: CrossAxisAlignment.start,
      //         children: [
      //           Text('Queue', style: TextStyle(fontSize: 20),),
      //           Expanded(
      //             child: ListView.builder(
      //               itemCount: songs.length,
      //               itemBuilder: (context, index) {
      //                 return ListTile(
      //                   leading: Container(
      //                     width: 50,
      //                     height: 50,
      //                     decoration: BoxDecoration(
      //                       color: Colors.grey.shade300,
      //                       borderRadius: BorderRadius.circular(10),
      //                     ),
      //                   ),
      //                   title: Text(
      //                     songs[index]["title"]!,
      //                     style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      //                   ),
      //                   subtitle: Text(
      //                     songs[index]["artist"]!,
      //                     style: TextStyle(color: Colors.white),
      //                   ),
      //                   trailing: Icon(Icons.play_arrow, color: Colors.blue, size: 30),
      //                   onTap: () {
      //                     // Action on song tap
      //                   },
      //                 );
      //               },
      //             ),
      //           ),

      //           // Feedback Section
      //           Container(
      //             color: Colors.grey.shade300,
      //             padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      //             child: Row(
      //               mainAxisAlignment: MainAxisAlignment.spaceBetween,
      //               children: [
      //                 Text(
      //                   "Feedback",
      //                   style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
      //                 ),
      //                 Icon(Icons.arrow_forward, color: Colors.black),
      //               ],
      //             ),
      //           ),

      //         FavoriteDJMoodScreen(),

      //         ],
      //              ),
      //      ),
      //    ),
      // );

      backgroundColor: Colors.black,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Queue Section
              Text(
                'Queue',
                style: TextStyle(fontSize: 20, color: Colors.white),
              ),
              SizedBox(height: 10),
              ListView.builder(
                shrinkWrap: true, // Ensures ListView takes only necessary space
                physics:
                    NeverScrollableScrollPhysics(), // Disables ListView scrolling
                itemCount: songs.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    leading: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    title: Text(
                      songs[index]["title"]!,
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    subtitle: Text(
                      songs[index]["artist"]!,
                      style: TextStyle(color: Colors.white),
                    ),
                    trailing:
                        Icon(Icons.play_arrow, color: Colors.blue, size: 30),
                  );
                },
              ),

              SizedBox(height: 20),

              GestureDetector(
                onTap: () {
                  // RateUsDialog();
                  // return Dialog(
                  //   child: ,
                  // );
                },
                child: Container(
                  color: Colors.grey.shade300,
                  padding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Feedback",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black),
                      ),
                      Icon(Icons.arrow_forward, color: Colors.black),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 20),
              FavoriteDJMoodScreen(),

              // Another List (Played DJ)
              Text(
                'Played DJ',
                style: TextStyle(fontSize: 20, color: Colors.white),
              ),
              SizedBox(height: 10),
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
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    title: Text(
                      songs[index]["title"]!,
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    subtitle: Text(
                      songs[index]["artist"]!,
                      style: TextStyle(color: Colors.white),
                    ),
                    trailing:
                        Icon(Icons.play_arrow, color: Colors.blue, size: 30),
                  );
                },
              ),

              SizedBox(height: 20),

              // Feedback Section
            ],
          ),
        ),
      ),
    );
  }
}
