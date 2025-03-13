import 'package:flutter/material.dart';
import 'package:websonix/pages/playlist_screen.dart';

class CreatePlaylist extends StatelessWidget {
  const CreatePlaylist({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
            gradient:
                LinearGradient(colors: [Color(0xff36215A), Color(0xff7447C0)])),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Name your Playlist',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),
                Divider(
                  color: Colors.transparent,
                ),
                // TextField(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "My Playlist",
                      hintStyle: TextStyle(
                        color: Colors.grey,
                        fontSize: 18,
                      ),
                      filled: true,
                      fillColor: Color(0xFF140A20), // Dark background
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(20), // Rounded edges
                        borderSide: BorderSide.none, // Remove border outline
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                    ),
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600), // Text color
                    textAlign: TextAlign.center, // Center the text
                  ),
                ),

                Divider(
                  color: Colors.transparent,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // OutlinedButton(onPressed: (){}, child: Text('Cancel'),),
                    OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: Colors.white, width: 2), // White border
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(30), // Rounded edges
                        ),
                        // padding: EdgeInsets.symmetric(
                        //     horizontal: 30, vertical: 12), // Button padding
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                            color: Colors.white, fontSize: 18), // White text
                      ),
                    ),

                    SizedBox(
                      width: 20,
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pink,
                      ),
                      onPressed: () {
                        Navigator.pop(context, "Playlist Created");
                      },
                      child: Text(
                        'Create',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    )
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
