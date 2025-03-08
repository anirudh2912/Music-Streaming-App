import 'package:flutter/material.dart';
import 'package:websonix/components/artist_bio.dart';
import 'package:websonix/components/artist_crowdfunding.dart';

class ArtistProfileScreen extends StatefulWidget {
  const ArtistProfileScreen({super.key});

  @override
  State<ArtistProfileScreen> createState() => _ArtistProfileScreenState();
}

class _ArtistProfileScreenState extends State<ArtistProfileScreen> {
  int selectedIndex = 0;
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
              'lib/assets/logo.png',fit: BoxFit.fitHeight, // Replace with your actual logo path
              // height: 30,
            ),
              Image.asset(
              'lib/assets/websonix.png',fit: BoxFit.contain, // Replace with your actual logo path
              height: 14,
            ),
            
            ],
          ),
        ),
        actions: [
          Text('Premium', style: TextStyle(color: Colors.white),),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(Icons.person, color: Colors.white),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search',
                  prefixIcon: Icon(Icons.search, color: Colors.white),
                  filled: true,
                  fillColor: Colors.grey[900],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                ),
                style: TextStyle(color: Colors.white),
              ),

              SizedBox(
                height: 20,
              ),

              Container(
                // padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  // color: Color(0xFF1A122A), // Dark background color
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    // Profile Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(50), // Circular image
                      child: Image.asset(
                        "lib/assets/arijit.jpg", // Replace with actual image path
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(width: 12), // Spacing

                    // Artist Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Artist",
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                          Text(
                            "Arijit Singh",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.verified,
                                  color: Colors.blue, size: 18),
                              SizedBox(width: 5),
                              Text(
                                "Verified Artist",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 14),
                              ),
                            ],
                          ),
                          SizedBox(
                            height: 10,
                          ),
                          Row(
                            children: [
                              _buildButton("Tip Now", Icons.attach_money),
                              SizedBox(width: 8),
                              _buildButton("SuperFan", null),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
SizedBox(height: 20,),
              // tabs

              Row(
              children: [
                _buildTab("Bio", 0),
                const SizedBox(width: 16),
                _buildTab("Crowdfunding", 1),
              ],
            ),
            const SizedBox(height: 10),

            // Content Section
            // Text(
            //   selectedIndex == 0
            //       ? "Arijit Singh is an Indian playback singer and music composer. The recipient of several awards."
            //       : "Support Arijit Singh’s independent music projects by contributing to his crowdfunding campaigns.",
            //   style: const TextStyle(
            //     color: Colors.white,
            //     fontSize: 16,
            //     fontWeight: FontWeight.w400,
            //   ),
            // ),
          selectedIndex == 0 ? ArtistBio() : ArtistCrowdfunding(),

            ],
          ),
        ),
      ),
    );
  }
  Widget _buildTab(String text, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedIndex = index;
        });
      },
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          decoration:
              selectedIndex == index ? TextDecoration.underline : TextDecoration.none,
          decorationColor: Colors.white,
          decorationThickness: 2,
        ),
      ),
    );
  }
}



Widget _buildButton(String text, IconData? icon) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.purple,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: Colors.white, size: 16),
          SizedBox(width: 5),
        ],
        Text(
          text,
          style: TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
}
