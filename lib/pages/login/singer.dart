import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:websonix/pages/tabs2.dart';


class SingerPage extends StatefulWidget {
  final String email; // Pass the email to save preferences

  const SingerPage({super.key, required this.email});

  @override
  State<SingerPage> createState() => _SingerPageState();
}

class _SingerPageState extends State<SingerPage> {
  List<int> selectedArtists = [];
  final List<String> artists = [
    "Artist 1",
    "Artist 2",
    "Artist 3",
    "Artist 4",
    "Artist 5",
    "Artist 6",
    "Artist 7",
    "Artist 8",
    "Artist 9",
    "Artist 10",
    "Artist 11",
    "Artist 12",
    "Artist 13",
    "Artist 14",
    "See More", // 15th option
  ];

  Future<void> _saveSelectedArtists() async {
    try {
      await FirebaseFirestore.instance
          .collection('preferences')
          .doc(widget.email)
          .update({
        'selectedArtists':
            selectedArtists.map((index) => artists[index]).toList(),
      });

      // Navigate to the homepage after saving preferences
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const TabsScreen()),
      );
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saving artists failed: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 45),
              Text(
                "Choose your Favorite Artists",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 20),
              Container(
                height: MediaQuery.of(context).size.height 
                    , // Adjust height as needed
                child: GridView.builder(
                  itemCount: artists.length,
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(), // Disable scrolling
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    mainAxisExtent: 130,
                    crossAxisCount: 3,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 20,
                  ),
                  itemBuilder: (BuildContext context, int index) {
                    final bool isSelected = selectedArtists.contains(index);

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            selectedArtists.remove(index);
                          } else {
                            if (selectedArtists.length < 15) {
                              selectedArtists.add(index);
                            }
                          }
                        });
                      },
                      child: Column(
                        children: [
                          CircleAvatar(
                            foregroundImage:
                                AssetImage("lib/assets/hindi music.png"),
                            radius: 50,
                            backgroundColor: isSelected
                                ? Colors.black.withOpacity(0.5)
                                : Colors.transparent,
                            child: isSelected
                                ? Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black.withOpacity(0.5),
                                    ),
                                    child: Center(
                                      child: Text(
                                        artists[index],
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          SizedBox(height: 8),
                          Text(
                            artists[index],
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 20),
              selectedArtists.length >= 5
                  ? Center(
                      child: ElevatedButton(
                        onPressed: () {
                          _saveSelectedArtists();
                          // Navigate to the next screen or show a success message
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Color(0xFFE817BB), // Set the button color
                          padding: EdgeInsets.symmetric(
                              horizontal: 40, vertical: 12), // Adjust padding
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(30), // Rounded corners
                          ),
                        ),
                        child: Text(
                          "Continue",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  : SizedBox(), // Button only shows if 5 artists are selected
            ],
          ),
        ),
      ),
    );
  }
}
