import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Firebase Auth
import 'package:websonix/pages/library/my_library.dart'; // Import Library page
import 'package:websonix/pages/tabs2.dart'; // Corrected import for TabsScreen

class PlaylistDetail extends StatefulWidget {
  final String playlistName;

  const PlaylistDetail({Key? key, required this.playlistName})
      : super(key: key);

  @override
  _PlaylistDetailState createState() => _PlaylistDetailState();
}

class _PlaylistDetailState extends State<PlaylistDetail> {
  final Map<String, bool> _selectedItems = {}; // To manage checkbox states
  bool _isContinueVisible =
      false; // To manage the visibility of the continue button

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0D021E), // Set background color
      body: Container(
        decoration: BoxDecoration(
          gradient:
              LinearGradient(colors: [Color(0xff36215A), Color(0xff7447C0)]),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Playlist Icon and Name
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('lib/assets/add_to_play.png',
                      height: 36), // Adjusted size
                  SizedBox(width: 12), // Increased spacing
                  Padding(
                    padding:
                        const EdgeInsets.only(top: 16.0), // Add top padding
                    child: Text(
                      widget.playlistName,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream:
                      FirebaseFirestore.instance.collection('nfts').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text('Something went wrong'));
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data?.docs ?? [];

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final metadata =
                            data['metadata'] as Map<String, dynamic>;
                        String imageUrl = metadata['image'] ?? '';

                        // Convert IPFS URL to HTTP URL
                        if (imageUrl.startsWith('ipfs://')) {
                          imageUrl = imageUrl.replaceFirst(
                              'ipfs://', 'https://ipfs.io/ipfs/');
                        }

                        return ListTile(
                          leading: Image.network(imageUrl,
                              width: 50, height: 50, fit: BoxFit.cover),
                          title: Text(metadata['name'] ?? 'Unknown',
                              style: TextStyle(color: Colors.white)),
                          subtitle: Text(data['artist'] ?? 'Unknown Artist',
                              style: TextStyle(color: Colors.grey)),
                          trailing: Transform.scale(
                            scale: 1.5, // Scale the checkbox
                            child: Checkbox(
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(50), // Round shape
                              ),
                              value: _selectedItems[doc.id] ?? false,
                              onChanged: (value) {
                                setState(() {
                                  _selectedItems[doc.id] =
                                      value!; // Update checkbox state
                                  _isContinueVisible = _selectedItems.values
                                      .any((selected) =>
                                          selected); // Show continue button if any song is selected
                                });
                              },
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              // Continue Button
              if (_isContinueVisible) // Show button only if at least one song is selected
                Center(
                  child: ElevatedButton(
                    onPressed: () {
                      // Save the playlist to the backend
                      savePlaylist();

                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                    ),
                    child: Text(
                      'Continue',
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void savePlaylist() async {
    // Get the current user's email
    User? user = FirebaseAuth.instance.currentUser;
    String? userEmail = user?.email;

    // Create a list of selected song IDs
    List<String> selectedSongIds = _selectedItems.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    // Save the playlist name, selected songs, and user email to Firestore
    await FirebaseFirestore.instance.collection('playlists').add({
      'name': widget.playlistName,
      'songs': selectedSongIds,
      'createdBy': userEmail, // Store the user's email
    }).then((value) {
      // Show a success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Playlist saved successfully!')),
      );
      // Redirect to the TabsScreen without initialIndex
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => TabsScreen(selectedIndex: 3,), // No initialIndex parameter
        ),
      );
    }).catchError((error) {
      // Handle any errors
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving playlist: $error')),
      );
    });
  }
}
