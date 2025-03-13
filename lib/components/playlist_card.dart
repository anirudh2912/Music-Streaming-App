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
        width: 150,
        decoration: BoxDecoration(
          color: Color(0xff251440),
          borderRadius: BorderRadius.circular(15),
        ),
        padding: EdgeInsets.all(6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: image.startsWith('http')
                ? Image.network(
                    image,
                    width: 140,
                    height: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 140,
                        height: 140,
                        color: Colors.grey,
                        child: const Icon(Icons.error),
                      );
                    },
                  )
                : Image.asset(
                    image,
                    width: 140,
                    height: 140,
                    fit: BoxFit.cover,
                  ),
            ),
            SizedBox(height: 8),
            Container(
              width: 140,
              child: Text(
                title,
                style: TextStyle(
                  color: Colors.white, 
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(height: 2),
            Text(
              artist,
              style: TextStyle(color: Colors.white70, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
