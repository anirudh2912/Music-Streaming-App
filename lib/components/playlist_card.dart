import 'package:flutter/material.dart';
import 'package:websonix/components/artist_bio.dart';
import 'package:websonix/pages/artist_details.dart';

class PlaylistCard extends StatelessWidget {
  final String title;
  final String artist;
  final String image;

  const PlaylistCard({
    required this.title,
    required this.artist,
    required this.image,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
            context, MaterialPageRoute(builder: (context) => ArtistProfileScreen()));
      },
      child: Container(
        decoration: BoxDecoration(
          color: Color(0xff251440),
          borderRadius: BorderRadius.circular(15),
        ),
        padding: EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                image,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
              ),
            ),
            SizedBox(height: 8),
            Text(
              title,
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            Text(
              artist,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
