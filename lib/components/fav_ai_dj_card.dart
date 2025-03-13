import 'package:flutter/material.dart';

class FavoriteDJMoodScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Title
          Text(
            "Favourite AI Dj mood",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 20),

          // Card UI
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Image.asset("lib/assets/starboy.jpg"),
              ),

              // Smiley Icon
              Positioned(
                top: -10,
                right: -10,
                child: CircleAvatar(
                  backgroundColor: Colors.yellow,
                  radius: 25,
                  child: Text(
                    "😊",
                    style: TextStyle(fontSize: 24),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10),

          // Song Title
          Text(
            "On My Way",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),

          // Play Now Button
          OutlinedButton(
            onPressed: () {
              // Add action for play button
            },
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              side: BorderSide(color: Colors.black),
            ),
            child: Text(
              "Play now",
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }
}
