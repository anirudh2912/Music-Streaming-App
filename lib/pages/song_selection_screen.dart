// lib/pages/song_selection_screen.dart
import 'package:flutter/material.dart';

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
    // TODO: Replace with CosmosRestService logic for nfts and playlists queries.
    fetchSongs(); // Fetch songs from Firestore
  }

  Future<void> fetchSongs() async {
    try {
      // await CosmosDbService.connect(); // Removed CosmosDbService
      // final nftsColl = CosmosDbService.db.collection('nfts'); // Removed CosmosDbService
      // final docs = await nftsColl.find({}).toList(); // Removed CosmosDbService
      setState(() {
        songs = List<Map<String, dynamic>>.from([
          // Placeholder data
          {
            'title': 'Song 1',
            'artist': 'Artist 1',
            'id': '1',
          },
          {
            'title': 'Song 2',
            'artist': 'Artist 2',
            'id': '2',
          },
          {
            'title': 'Song 3',
            'artist': 'Artist 1',
            'id': '3',
          },
        ]);
      });
    } catch (e) {
      print("Error fetching songs: $e");
    }
  }

  Future<void> savePlaylist() async {
    String email = "user@example.com"; // Replace with actual user email
    try {
      // await CosmosDbService.connect(); // Removed CosmosDbService
      // final playlistsColl = CosmosDbService.db.collection('playlists'); // Removed CosmosDbService
      // await playlistsColl.insertOne({ // Removed CosmosDbService
      //   'playlistName': widget.playlistName,
      //   'songs': selectedSongs,
      //   'createdBy': email,
      //   'createdAt': DateTime.now(),
      // });
      Navigator.pop(context);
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
