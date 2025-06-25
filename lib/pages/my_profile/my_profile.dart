import 'package:flutter/material.dart';
import 'package:websonix/pages/my_profile/edit_profile_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:websonix/pages/playlist_detail.dart';
import 'package:share_plus/share_plus.dart';
import 'package:websonix/pages/shared_profile_view.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class MyProfile extends StatefulWidget {
  const MyProfile({super.key});

  @override
  State<MyProfile> createState() => _MyProfileState();
}

class _MyProfileState extends State<MyProfile> {
  String name = ""; // Will be filled from Firebase
  Color topGradientColor = Color(0xFFE57373);
  List<Map<String, dynamic>> playlists = [];
  bool isLoading = true;
  String profileImageUrl = "";
  String? _cachedQrData; // Add this line to cache QR data

  @override
  void initState() {
    super.initState();
    fetchUserData();
    fetchUserPlaylists();
  }

  Future<void> fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          setState(() {
            name = userDoc.data()?['username'] ??
                userDoc.data()?['name'] ??
                user.displayName ??
                user.email?.split('@')[0] ??
                "";
            profileImageUrl = userDoc.data()?['profileImage'] ?? "";
            isLoading = false;
          });
        } else {
          setState(() {
            name = user.displayName ?? user.email?.split('@')[0] ?? "";
            isLoading = false;
          });
        }
      } catch (e) {
        print("Error fetching user data: $e");
        setState(() {
          name = user.displayName ?? user.email?.split('@')[0] ?? "";
          isLoading = false;
        });
      }
    }
  }

  Future<void> fetchUserPlaylists() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('playlists')
            .where('createdBy', isEqualTo: user.email)
            .get();

        if (snapshot.docs.isEmpty) {
          // If user has no playlists, fetch the Websonix playlist
          final websonixSnapshot = await FirebaseFirestore.instance
              .collection('playlists')
              .where('createdBy', isEqualTo: 'Websonix')
              .get();

          if (websonixSnapshot.docs.isNotEmpty) {
            setState(() {
              playlists = websonixSnapshot.docs.map((doc) {
                return {
                  'id': doc.id,
                  'name': doc['name'] ?? 'Websonix Playlist',
                  'image': 'lib/assets/chaleya.png',
                  'songs': doc['songs'] ?? [],
                };
              }).toList();
            });
          }
        } else {
          setState(() {
            playlists = snapshot.docs.map((doc) {
              return {
                'id': doc.id,
                'name': doc['name'],
                'image': 'lib/assets/chaleya.png',
                'songs': doc['songs'] ?? [],
              };
            }).toList();
          });
        }
      } catch (e) {
        print("Error fetching playlists: $e");
      }
    }
  }

  // Helper function to fetch song image for a playlist
  Future<String> fetchFirstSongImage(List<dynamic> songIds) async {
    if (songIds.isEmpty) return 'lib/assets/chaleya.png'; // Fallback image

    try {
      final String firstSongId = songIds.first.toString();
      final DocumentSnapshot songDoc = await FirebaseFirestore.instance
          .collection('nfts')
          .doc(firstSongId)
          .get();

      if (songDoc.exists) {
        final data = songDoc.data() as Map<String, dynamic>;
        final Map<String, dynamic>? metadata =
            data['metadata'] as Map<String, dynamic>?;
        String imageUrl = metadata?['image'] ?? 'lib/assets/chaleya.png';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }
        return imageUrl;
      }
    } catch (e) {
      print("Error fetching song image: $e");
    }

    return 'lib/assets/chaleya.png';
  }

  @override
  Widget build(BuildContext context) {
    void showOptionsBottomSheet() {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) {
          return Container(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Profile section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      // Avatar circle with first letter of name
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: profileImageUrl.isEmpty
                              ? Color(0xFFFF8A80)
                              : null,
                          shape: BoxShape.circle,
                        ),
                        child: profileImageUrl.isNotEmpty
                            ? ClipOval(
                                child: Image.network(
                                  profileImageUrl,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Center(
                                      child: Text(
                                        name.isNotEmpty
                                            ? name[0].toUpperCase()
                                            : "A",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            : Center(
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : "A",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        name,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  color: Colors.grey[800],
                  thickness: 1,
                  height: 32,
                ),
                // Share option
                ListTile(
                  leading: Icon(
                    Icons.share_outlined,
                    color: Colors.white,
                  ),
                  title: Text(
                    "Share",
                    style: TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _shareProfileLink();
                  },
                ),
                // Show Spotify Code option
                ListTile(
                  leading: Icon(
                    Icons.bar_chart,
                    color: Colors.white,
                  ),
                  title: Text(
                    "Show Websonix Code",
                    style: TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _shareProfileCode();
                  },
                ),
              ],
            ),
          );
        },
      );
    }

    void showColorPickerBottomSheet() {
      final List<Color> colorOptions = [
        Color(0xFFE57373), // Default red
        Color(0xFF64B5F6), // Blue
        Color(0xFF81C784), // Green
        Color(0xFFFFD54F), // Amber
        Color(0xFFBA68C8), // Purple
        Color(0xFF4DB6AC), // Teal
        Color(0xFFFF8A65), // Deep Orange
        Color(0xFF9575CD), // Deep Purple
      ];

      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) {
          return Container(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Choose Background Color",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 20),
                GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: colorOptions.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          topGradientColor = colorOptions[index];
                        });
                        Navigator.pop(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: colorOptions[index],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width:
                                colorOptions[index] == topGradientColor ? 2 : 0,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              topGradientColor,
              Color.fromARGB(2, 66, 66, 66),
              Color.fromARGB(2, 66, 66, 66),
              Color.fromARGB(2, 66, 66, 66),
            ],
          ),
        ),
        child: SafeArea(
          child: isLoading
              ? Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    // Top bar with dropper icon
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: showColorPickerBottomSheet,
                            child: Transform.rotate(
                              angle: -0.8,
                              child: Icon(
                                Icons.colorize,
                                color: Colors.white70,
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Profile section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Row(
                        children: [
                          // Avatar circle with first letter of name
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: profileImageUrl.isEmpty
                                  ? topGradientColor
                                  : null,
                              shape: BoxShape.circle,
                            ),
                            child: profileImageUrl.isNotEmpty
                                ? ClipOval(
                                    child: Image.network(
                                      profileImageUrl,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return Center(
                                          child: Text(
                                            name.isNotEmpty
                                                ? name[0].toUpperCase()
                                                : "A",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 36,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      name.isNotEmpty
                                          ? name[0].toUpperCase()
                                          : "A",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                          ),
                          SizedBox(width: 20),

                          // Username and stats
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  Column(
                                    children: [
                                      Text(
                                        "0",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        "follower",
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(width: 20),
                                  Column(
                                    children: [
                                      Text(
                                        "10",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        "following",
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Edit and options buttons
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 16.0, horizontal: 24.0),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => EditProfilePage(
                                    color: topGradientColor,
                                    initialName: name,
                                    onNameChanged: (newName) async {
                                      final user =
                                          FirebaseAuth.instance.currentUser;
                                      if (user != null) {
                                        await FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(user.uid)
                                            .set({'username': newName},
                                                SetOptions(merge: true));
                                      }
                                      setState(() {
                                        name = newName;
                                      });
                                      // Update the name in Firestore here
                                    },
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white70),
                              ),
                              child: Text(
                                "Edit",
                                style: TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          IconButton(
                            onPressed: showOptionsBottomSheet,
                            icon: Icon(Icons.more_vert),
                            color: Colors.white70,
                          ),
                        ],
                      ),
                    ),

                    // Playlist label
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Playlist",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    // Add song button
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8.0,
                        horizontal: 16,
                      ),
                      child: GestureDetector(
                        onTap: () {
                          // Add a new playlist
                          // You can implement this functionality later
                        },
                        child: Row(
                          children: [
                            // Song image - you'll assign these
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Container(
                                width: 56,
                                height: 56,
                                color: Colors.grey[800],
                                child: Icon(Icons.add,
                                    color: Colors.white70, size: 32),
                              ),
                            ),
                            SizedBox(width: 12),
                            // Song info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Add a playlist",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Playlist list
                    Expanded(
                      child: playlists.isEmpty
                          ? Center(
                              child: Text(
                                "No playlists yet",
                                style: TextStyle(color: Colors.white70),
                              ),
                            )
                          : ListView.builder(
                              itemCount: playlists.length,
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              itemBuilder: (context, index) {
                                final playlist = playlists[index];
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8.0),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PlaylistDetail(
                                              playlist: playlist),
                                        ),
                                      );
                                    },
                                    child: Row(
                                      children: [
                                        // Playlist image
                                        FutureBuilder<String>(
                                          future: fetchFirstSongImage(
                                              playlist['songs']),
                                          builder: (context, snapshot) {
                                            return ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: Container(
                                                width: 56,
                                                height: 56,
                                                color: Colors.grey[800],
                                                child: snapshot
                                                            .connectionState ==
                                                        ConnectionState.waiting
                                                    ? Center(
                                                        child:
                                                            CircularProgressIndicator(
                                                                strokeWidth: 2))
                                                    : snapshot.hasData
                                                        ? Image.network(
                                                            snapshot.data!,
                                                            fit: BoxFit.cover,
                                                            errorBuilder:
                                                                (context, error,
                                                                    stackTrace) {
                                                              return Image
                                                                  .asset(
                                                                'lib/assets/chaleya.png',
                                                                fit: BoxFit
                                                                    .cover,
                                                              );
                                                            },
                                                          )
                                                        : Image.asset(
                                                            'lib/assets/chaleya.png',
                                                            fit: BoxFit.cover,
                                                          ),
                                              ),
                                            );
                                          },
                                        ),
                                        SizedBox(width: 12),
                                        // Playlist info
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                playlist['name'],
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(height: 4),
                                              Text(
                                                "Playlist • ${playlist['songs']?.length ?? 0} songs",
                                                style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 12,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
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

  void _shareProfileLink() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Error: You need to be logged in to share your profile')),
        );
        return;
      }

      // Create deep link URL with the username
      final deepLink = 'websonix://profile?username=$name';
      final webLink = 'https://websonix.world/profile?username=$name';

      // Share the link
      final String message = 'Check out my WebSoniX profile! $webLink';
      Share.share(message, subject: 'WebSoniX Profile');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing profile: $e')),
      );
    }
  }

  void _shareProfileCode() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Error: You need to be logged in to share your profile')),
        );
        return;
      }

      // Create the QR code data only if not cached
      if (_cachedQrData == null) {
        _cachedQrData = 'https://websonix.world/profile?username=$name';
      }
      
      // Show dialog with QR code
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            backgroundColor: Colors.grey[900],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Your Profile QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: QrImageView(
                      data: _cachedQrData!,
                      version: QrVersions.auto,
                      size: 200.0,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Close',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          // Create a temporary directory
                          final tempDir = await getTemporaryDirectory();
                          final file = File('${tempDir.path}/profile_qr.png');
                          
                          // Create a QR code image
                          final qrImage = QrPainter(
                            data: _cachedQrData!,
                            version: QrVersions.auto,
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                          );
                          
                          // Create a picture recorder
                          final recorder = ui.PictureRecorder();
                          final canvas = Canvas(recorder);
                          
                          // Draw QR code
                          qrImage.paint(canvas, Size(200, 200));
                          
                          // Convert to image
                          final picture = recorder.endRecording();
                          final img = await picture.toImage(200, 200);
                          final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
                          final pngBytes = byteData!.buffer.asUint8List();
                          
                          // Save to file
                          await file.writeAsBytes(pngBytes);
                          
                          // Share the QR code
                          await Share.shareXFiles(
                            [XFile(file.path)],
                            text: 'Check out my WebSoniX profile!',
                          );
                          
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: topGradientColor,
                        ),
                        child: Text('Share QR Code'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing QR code: $e')),
      );
    }
  }
}