// lib/pages/song_selection_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SongSelectionScreen extends StatefulWidget {
  final String playlistName;

  const SongSelectionScreen({super.key, required this.playlistName});

  @override
  _SongSelectionScreenState createState() => _SongSelectionScreenState();
}

class _SongSelectionScreenState extends State<SongSelectionScreen> {
  List<String> selectedSongs = [];
  List<Map<String, dynamic>> songs = []; // Change to dynamic

  @override
  void initState() {
    super.initState();
    fetchSongs(); // Fetch songs from Firestore
  }

  Future<void> fetchSongs() async {
    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance.collection('nfts').get();
      setState(() {
        songs = snapshot.docs.map((doc) {
          return {
            'title': doc['title'],
            'artist': doc['artist'],
            'id': doc.id, // Store the document ID for saving later
          };
        }).toList();
      });
    } catch (e) {
      print("Error fetching songs: $e");
    }
  }

  Future<void> savePlaylist() async {
    // Save the playlist with selected songs to Firestore
    String email = "user@example.com"; // Replace with actual user email
    try {
      await FirebaseFirestore.instance.collection('playlists').doc(email).set({
        'playlistName': widget.playlistName,
        'songs': selectedSongs,
      });
      Navigator.pop(context); // Go back to the previous screen
    } catch (e) {
      print("Error saving playlist: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Select Songs for ${widget.playlistName}"),
        actions: [
          IconButton(
            icon: Icon(Icons.done),
            onPressed: () {
              savePlaylist(); // Save the playlist when done
            },
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, index) {
          return CheckboxListTile(
            title: Text(songs[index]['title']!),
            subtitle: Text(songs[index]['artist']!),
            value: selectedSongs.contains(songs[index]['id']),
            onChanged: (bool? value) {
              setState(() {
                if (value == true) {
                  selectedSongs.add(songs[index]['id']!);
                } else {
                  selectedSongs.remove(songs[index]['id']);
                }
              });
            },
          );
        },
      ),
    );
  }
}
