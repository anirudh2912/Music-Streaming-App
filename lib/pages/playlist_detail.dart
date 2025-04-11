import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Firebase Auth
import 'package:websonix/pages/library/my_library.dart'; // Import Library page
import 'package:websonix/pages/tabs2.dart';
import 'package:cached_network_image/cached_network_image.dart';

// class PlaylistDetail extends StatefulWidget {
//   final String playlistName;

//   const PlaylistDetail({Key? key, required this.playlistName})
//       : super(key: key);

//   @override
//   _PlaylistDetailState createState() => _PlaylistDetailState();
// }

// class _PlaylistDetailState extends State<PlaylistDetail> {
//   final Map<String, bool> _selectedItems = {}; // To manage checkbox states
//   bool _isContinueVisible =
//       false; // To manage the visibility of the continue button

//       final ValueNotifier<bool> _isContinueVisibleNotifier = ValueNotifier(false);


//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Color(0xFF0D021E), // Set background color
//       body: Container(
//         decoration: BoxDecoration(
//           gradient:
//               LinearGradient(colors: [Color(0xff36215A), Color(0xff7447C0)]),
//         ),
//         child: Padding(
//           padding: const EdgeInsets.all(24.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Playlist Icon and Name
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Image.asset('lib/assets/add_to_play.png',
//                       height: 36), // Adjusted size
//                   SizedBox(width: 12), // Increased spacing
//                   Padding(
//                     padding:
//                         const EdgeInsets.only(top: 16.0), // Add top padding
//                     child: Text(
//                       widget.playlistName,
//                       style: TextStyle(
//                         fontSize: 30,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 20),
//               Expanded(
//                 child: StreamBuilder<QuerySnapshot>(
//                   stream:
//                       FirebaseFirestore.instance.collection('nfts').snapshots(),
//                   builder: (context, snapshot) {
//                     if (snapshot.hasError) {
//                       return const Center(child: Text('Something went wrong'));
//                     }

//                     if (snapshot.connectionState == ConnectionState.waiting) {
//                       return const Center(child: CircularProgressIndicator());
//                     }

//                     final docs = snapshot.data?.docs ?? [];

//                     return ListView.builder(
//   itemCount: docs.length,
//   itemBuilder: (context, index) {
//     final doc = docs[index];
//     final data = doc.data() as Map<String, dynamic>;
//     final metadata = data['metadata'] as Map<String, dynamic>;
//     String imageUrl = metadata['image'] ?? '';

//     // Convert IPFS URL to HTTP
//     if (imageUrl.startsWith('ipfs://')) {
//       imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
//     }

//     return SongListItem(
//       key: ValueKey(doc.id),
//       docId: doc.id,
//       imageUrl: imageUrl,
//       songName: metadata['name'] ?? 'Unknown',
//       artist: data['artist'] ?? 'Unknown Artist',
//       isInitiallySelected: _selectedItems[doc.id] ?? false,
//       onChanged: (isChecked) {
//         _selectedItems[doc.id] = isChecked;

//         // This `setState` only triggers when button visibility might change
//         final shouldShow = _selectedItems.values.any((v) => v);
//         if (shouldShow != _isContinueVisible) {
//           setState(() {
//             _isContinueVisible = shouldShow;
//           });
//         }
//       },
//     );
//   },
// );

//                   },
//                 ),
//               ),
//               // Continue Button
//               Center(
//   child: ElevatedButton(
//     onPressed: _isContinueVisible ? savePlaylist : null, // disables if false
//     style: ElevatedButton.styleFrom(
//       backgroundColor: _isContinueVisible ? Colors.pink : Colors.grey,
//     ),
//     child: const Text(
//       'Continue',
//       style: TextStyle(color: Colors.white, fontSize: 18),
//     ),
//   ),
// ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   void savePlaylist() async {
//     // Get the current user's email
//     User? user = FirebaseAuth.instance.currentUser;
//     String? userEmail = user?.email;

//     // Create a list of selected song IDs
//     List<String> selectedSongIds = _selectedItems.entries
//         .where((entry) => entry.value)
//         .map((entry) => entry.key)
//         .toList();

//     // Save the playlist name, selected songs, and user email to Firestore
//     await FirebaseFirestore.instance.collection('playlists').add({
//       'name': widget.playlistName,
//       'songs': selectedSongIds,
//       'createdBy': userEmail, // Store the user's email
//     }).then((value) {
//       // Show a success message
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Playlist saved successfully!')),
//       );
//       // Redirect to the TabsScreen without initialIndex
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(
//           builder: (context) => TabsScreen(selectedIndex: 3,), // No initialIndex parameter
//         ),
//       );
//     }).catchError((error) {
//       // Handle any errors
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Error saving playlist: $error')),
//       );
//     });
//   }


  
// }
// class SongListItem extends StatefulWidget {
//   final String docId;
//   final String imageUrl;
//   final String songName;
//   final String artist;
//   final bool isInitiallySelected;
//   final ValueChanged<bool> onChanged;

//   const SongListItem({
//     Key? key,
//     required this.docId,
//     required this.imageUrl,
//     required this.songName,
//     required this.artist,
//     required this.isInitiallySelected,
//     required this.onChanged,
//   }) : super(key: key);

//   @override
//   State<SongListItem> createState() => _SongListItemState();
// }

// class _SongListItemState extends State<SongListItem>
//     with AutomaticKeepAliveClientMixin {
//   late bool isSelected;

//   @override
//   void initState() {
//     super.initState();
//     isSelected = widget.isInitiallySelected;
//   }

//   @override
//   bool get wantKeepAlive => true;

//   @override
//   Widget build(BuildContext context) {
//     super.build(context); // Required for AutomaticKeepAliveClientMixin

//     return ListTile(
//       key: ValueKey(widget.docId),
//       leading: Image.network(
//         widget.imageUrl,
//         width: 50,
//         height: 50,
//         fit: BoxFit.cover,
//         // Prevents reloading when the same image is used
//         cacheWidth: 100,
//         errorBuilder: (context, error, stackTrace) =>
//             const Icon(Icons.error, color: Colors.red),
//       ),
//       title: Text(
//         widget.songName,
//         style: const TextStyle(color: Colors.white),
//       ),
//       subtitle: Text(
//         widget.artist,
//         style: const TextStyle(color: Colors.grey),
//       ),
//       trailing: Transform.scale(
//         scale: 1.5,
//         child: Checkbox(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(50),
//           ),
//           value: isSelected,
//           onChanged: (value) {
//             setState(() {
//               isSelected = value!;
//             });
//             widget.onChanged(value!);
//           },
//         ),
//       ),
//     );
//   }
// }




import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PlaylistDetail extends StatefulWidget {
  final String playlistName;

  const PlaylistDetail({Key? key, required this.playlistName}) : super(key: key);

  @override
  _PlaylistDetailState createState() => _PlaylistDetailState();
}

class _PlaylistDetailState extends State<PlaylistDetail> {
  final Map<String, bool> _selectedItems = {};
  final ValueNotifier<bool> _isContinueVisibleNotifier = ValueNotifier(false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0D021E),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xff36215A), Color(0xff7447C0)]),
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
                  Image.asset('lib/assets/add_to_play.png', height: 36),
                  SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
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
                        final metadata = data['metadata'] as Map<String, dynamic>;
                        String imageUrl = metadata['image'] ?? '';

                        // Convert IPFS URL to HTTP
                        if (imageUrl.startsWith('ipfs://')) {
                          imageUrl =
                              imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                        }

                        return SongListItem(
                          key: ValueKey(doc.id),
                          docId: doc.id,
                          imageUrl: imageUrl,
                          songName: metadata['name'] ?? 'Unknown',
                          artist: data['artist'] ?? 'Unknown Artist',
                          isInitiallySelected:
                              _selectedItems[doc.id] ?? false,
                          onChanged: (isChecked) {
                            _selectedItems[doc.id] = isChecked;

                            // Update ValueNotifier instead of setState
                            final shouldShow =
                                _selectedItems.values.any((v) => v);
                            _isContinueVisibleNotifier.value = shouldShow;
                          },
                        );
                      },
                    );
                  },
                ),
              ),
              // Continue Button
              Center(
                child: ValueListenableBuilder<bool>(
                  valueListenable: _isContinueVisibleNotifier,
                  builder: (context, isVisible, _) {
                    return ElevatedButton(
                      onPressed:
                          isVisible ? savePlaylist : null, // disables if false
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isVisible ? Colors.pink : Colors.grey,
                      ),
                      child: const Text(
                        'Continue',
                        style:
                            TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void savePlaylist() async {
    User? user = FirebaseAuth.instance.currentUser;
    String? userEmail = user?.email;

    List<String> selectedSongIds = _selectedItems.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    await FirebaseFirestore.instance.collection('playlists').add({
      'name': widget.playlistName,
      'songs': selectedSongIds,
      'createdBy': userEmail,
    }).then((value) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Playlist saved successfully!')),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => TabsScreen(selectedIndex: 3)),
      );
    }).catchError((error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving playlist: $error')),
      );
    });
  }
}

class SongListItem extends StatefulWidget {
  final String docId;
  final String imageUrl;
  final String songName;
  final String artist;
  final bool isInitiallySelected;
  final ValueChanged<bool> onChanged;

  const SongListItem({
    Key? key,
    required this.docId,
    required this.imageUrl,
    required this.songName,
    required this.artist,
    required this.isInitiallySelected,
    required this.onChanged,
  }) : super(key: key);

  @override
  State<SongListItem> createState() => _SongListItemState();
}

class _SongListItemState extends State<SongListItem>
    with AutomaticKeepAliveClientMixin {
  late bool isSelected;

  @override
  void initState() {
    super.initState();
    isSelected = widget.isInitiallySelected;
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListTile(
      key: ValueKey(widget.docId),
      leading: Image.network(
        widget.imageUrl,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        cacheWidth: 100,
        errorBuilder:
            (context, error, stackTrace) => const Icon(Icons.error, color: Colors.red),
      ),
      title: Text(widget.songName, style: const TextStyle(color: Colors.white)),
      subtitle:
          Text(widget.artist, style: const TextStyle(color: Colors.grey)),
      trailing:
          Transform.scale(scale: 1.5, child:
          Checkbox(shape:
          RoundedRectangleBorder(borderRadius:
          BorderRadius.circular(50)), value:isSelected,onChanged:(value){
setState((){isSelected=value!;});
widget.onChanged(value!);},),),);}}
