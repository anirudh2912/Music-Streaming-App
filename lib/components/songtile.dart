
import 'package:flutter/material.dart';

class SongTile extends StatelessWidget {
  final String title;
  final String artist;
  final String duration;

  const SongTile({
    super.key,
    required this.title,
    required this.artist,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF2A1A3A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'lib/assets/goa.jpg', // Replace with actual asset path
            height: 50,
            width: 50,
            fit: BoxFit.cover,
          ),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text(artist, style: const TextStyle(color: Colors.white70)),
        trailing: Text(duration, style: const TextStyle(color: Colors.white70)),
      ),
    );
  }
}
