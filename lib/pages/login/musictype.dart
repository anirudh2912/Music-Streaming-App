import 'package:flutter/material.dart';
import 'package:websonix/pages/login/singer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MusictypePage extends StatefulWidget {
  final String email; // Pass the email to save preferences

  const MusictypePage({super.key, required this.email});

  @override
  State<MusictypePage> createState() => _MusictypePageState();
}

class _MusictypePageState extends State<MusictypePage> {
  List<int> selectedGenres = [];
  final List<String> genres = [
    "Pop",
    "Rock",
    "Hip-Hop",
    "Jazz",
    "Classical",
    "Country",
    "Reggae",
    "Electronic",
    "Bollywood",
    "K-Pop",
    "Latin",
    "Afrobeats",
  ];

  Future<void> _savePreferences() async {
    try {
      await FirebaseFirestore.instance
          .collection('preferences')
          .doc(widget.email)
          .set({
        'selectedGenres': selectedGenres.map((index) => genres[index]).toList(),
      });

      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => SingerPage(email: widget.email)),
      );
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Preferences save failed: $e")),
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
                "Choose at least 5 Music Types",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w600),
              ),
              Text(
                "Type",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 20),
              GridView.builder(
                itemCount: genres.length,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(), // Disable scrolling
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10, // Adjust spacing between boxes
                  crossAxisSpacing: 10, // Adjust spacing between boxes
                  childAspectRatio:
                      2, // Adjust the aspect ratio for width/height
                ),
                itemBuilder: (BuildContext context, int index) {
                  final bool isSelected = selectedGenres.contains(index);

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          selectedGenres.remove(index);
                        } else {
                          if (selectedGenres.length < 5) {
                            selectedGenres.add(index);
                          }
                        }
                      });
                    },
                    child: Container(
                      padding:
                          EdgeInsets.all(8), // Adjust padding for smaller boxes
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage(
                              "lib/assets/hindi music.png"), // Keep the existing image
                          fit: BoxFit.cover,
                          colorFilter: isSelected
                              ? ColorFilter.mode(Colors.black.withOpacity(0.5),
                                  BlendMode.darken)
                              : null,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        genres[index],
                        style: TextStyle(
                            fontSize: 16, // Adjust font size if needed
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: 20),
              selectedGenres.length >= 5
                  ? Center(
                      // Center the button
                      child: ElevatedButton(
                        onPressed: _savePreferences,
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
                  : SizedBox(), // Button only shows if 5 genres are selected
            ],
          ),
        ),
      ),
    );
  }
}
