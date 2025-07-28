import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:websonix/pages/playlist_screen.dart';
import 'package:websonix/pages/playlist_detail.dart';
import 'package:uuid/uuid.dart';
import '../services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/tabs2.dart'; // Correct import for TabsScreen
import 'package:websonix/providers/playlist_provider.dart';

class CreatePlaylist extends StatefulWidget {
  CreatePlaylist({super.key});
  @override
  State<CreatePlaylist> createState() => _CreatePlaylistState();
}

class _CreatePlaylistState extends State<CreatePlaylist> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;

  void _navigateToAddSongs(
      BuildContext context, String playlistName, String playlistId) async {
    final selectedSongIds = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (context) => AddSongsToPlaylist(
          playlistName: playlistName,
          playlistId: playlistId,
        ),
      ),
    );
    if (selectedSongIds != null) {
      setState(() {
        _isLoading = true;
      });
      final user = FirebaseAuth.instance.currentUser;
      final playlistDoc = {
        "id": playlistId,
        "name": playlistName,
        "createdBy": user?.email ?? "anonymous",
        "createdAt": DateTime.now().toUtc().toIso8601String(),
        "songs": selectedSongIds,
      };
      print('[PLAYLIST][PUT][DEBUG] playlistDoc: $playlistDoc');
      final cosmos = CosmosRestService();
      try {
        final response = await cosmos.insertOne(
          "playlists",
          playlistDoc,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$playlistId"]'},
        );
        print('[PLAYLIST][INSERT][DEBUG] Cosmos DB response: $response');
        print('[PLAYLIST][PUT][DEBUG] Playlist PUT successful');
        
        // Update local state
        if (mounted) {
          final playlistProvider = Provider.of<PlaylistProvider>(context, listen: false);
          playlistProvider.addPlaylistLocally({
            'id': playlistId,
            ...playlistDoc,
          });
        }
        
        setState(() {
          _isLoading = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Playlist created successfully!")),
        );
        
        // Navigate back to library with result
        if (mounted) {
          Navigator.of(context).pop(true); // Return success
        }
      } catch (e) {
        print('[PLAYLIST][PUT][ERROR] $e');
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Failed to create playlist: $e"),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF3A1100), Color(0xFF000000)])),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Name your Playlist',
                      style:
                          TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                    ),
                    Divider(
                      color: Colors.transparent,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _controller,
                        decoration: InputDecoration(
                          hintText: "My Playlist",
                          hintStyle: TextStyle(
                            color: Colors.grey,
                            fontSize: 18,
                          ),
                          filled: true,
                          fillColor: Color(0xFF140A20), // Dark background
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(20), // Rounded edges
                            borderSide:
                                BorderSide.none, // Remove border outline
                          ),
                          contentPadding: EdgeInsets.symmetric(
                              vertical: 15, horizontal: 20),
                        ),
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600), // Text color
                        textAlign: TextAlign.center, // Center the text
                      ),
                    ),
                    Divider(
                      color: Colors.transparent,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                                color: Colors.white, width: 2), // White border
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(30), // Rounded edges
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18), // White text
                          ),
                        ),
                        SizedBox(
                          width: 20,
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFFEC8136),
                          ),
                          onPressed: _isLoading
                              ? null
                              : () async {
                                  final playlistId = Uuid().v4();
                                  final playlistName = _controller.text.isEmpty
                                      ? "My Playlist"
                                      : _controller.text;
                                  _navigateToAddSongs(
                                      context, playlistName, playlistId);
                                },
                          child: _isLoading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  'Create',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 18),
                                ),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
