import 'package:flutter/material.dart';
import 'package:websonix/pages/artist_details.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
    return Container(
      width: 150,
      decoration: BoxDecoration(
        color: Color(0xff251440),
        borderRadius: BorderRadius.circular(15),
      ),
      padding: EdgeInsets.all(6),
      child: Column(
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
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 2),
          Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: () {
                // Show a simple dialog with the artist name
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: Text('Artist Clicked'),
                      content: Text('You clicked on artist: $artist'),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop(); // Close the dialog
                          },
                          child: Text('OK'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  artist,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
