import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:websonix/pages/jam/add_music_screen.dart';
import 'package:websonix/pages/jam/jam_music_screen.dart';

class JamRoomScreen extends StatefulWidget {
  const JamRoomScreen({super.key});

  @override
  State<JamRoomScreen> createState() => _JamRoomScreenState();
}

class _JamRoomScreenState extends State<JamRoomScreen> {
  bool hotMicEnabled = false;
  bool musicRouletteEnabled = false;
  bool showInviteContainer =
      false; // Controls visibility of the invite container
  bool othersChangePlaying = false;
  bool othersChangeVolume = false;

  // List of songs in the queue
  List<Song> songsList = [];

  // Sample list of songs that can be added
  final List<Song> availableSongs = [
    Song(
      imagePath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/covers%2FRihanna%20-%20Diamonds.jpg?alt=media",
      songName: "Diamonds",
      artistName: "Rihanna",
      songPath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/songs%2FRihanna%20-%20Diamonds.mp3?alt=media",
    ),
    Song(
      imagePath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/covers%2FEd%20Sheeran%20-%20Shape%20Of%20You.jpg?alt=media",
      songName: "Shape of You",
      artistName: "Ed Sheeran",
      songPath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/songs%2FEd%20Sheeran%20-%20Shape%20Of%20You.mp3?alt=media",
    ),
    Song(
      imagePath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/covers%2FCalvin%20Harris%20%2C%20Dua%20Lipa%20%20-%20One%20Kiss.jpg?alt=media",
      songName: "One Kiss",
      artistName: "Dua Lipa",
      songPath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/songs%2FCalvin%20Harris%20%2C%20Dua%20Lipa%20%20-%20One%20Kiss.mp3?alt=media",
    ),
    Song(
      songPath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/songs%2Fchaleya.mp3?alt=media",
      imagePath:
          "https://firebasestorage.googleapis.com/v0/b/spotify-clone-45250.appspot.com/o/covers%2Fchaleya.png?alt=media",
      songName: "Chaleya",
      artistName: "Arjit Singh",
    ),
  ];

  late List<Playlist> availablePlaylists;

  @override
  void initState() {
    super.initState();
    availablePlaylists = [
      Playlist(
        name: "My Favorite Playlist",
        imagePath: availableSongs[0].imagePath,
        songCount: 2,
        songs: [
          availableSongs[0],
          availableSongs[2],
        ],
      ),
      Playlist(
        name: "Party Mix",
        imagePath: availableSongs[1].imagePath,
        songCount: 3,
        songs: [
          availableSongs[1],
          availableSongs[2],
          availableSongs[0],
        ],
        isOfficial: true,
      ),
      Playlist(
        name: "Chill Vibes",
        imagePath: availableSongs[3].imagePath,
        songCount: 2,
        songs: [
          availableSongs[3],
          availableSongs[0],
        ],
      ),
      Playlist(
        name: "Workout Playlist",
        imagePath: availableSongs[2].imagePath,
        songCount: 4,
        songs: [
          availableSongs[0],
          availableSongs[1],
          availableSongs[2],
          availableSongs[3],
        ],
        isOfficial: true,
      ),
      Playlist(
        name: "Relaxing Tunes",
        imagePath: availableSongs[3].imagePath,
        songCount: 3,
        songs: [
          availableSongs[3],
          availableSongs[0],
          availableSongs[2],
        ],
      ),
    ];
  }

  int? _draggingIndex;

  // Toggle switches
  void _toggleSwitch(String switchName) {
    setState(() {
      if (switchName == 'hotMic') {
        hotMicEnabled = !hotMicEnabled;
      } else if (switchName == 'musicRoulette') {
        musicRouletteEnabled = !musicRouletteEnabled;
      } else if (switchName == 'othersChangePlaying') {
        othersChangePlaying = !othersChangePlaying;
      } else if (switchName == 'othersChangeVolume') {
        othersChangeVolume = !othersChangeVolume;
      }
    });
  }

  // Show song selection dialog
  void _showAddSongsDialog() async {
    final selectedSongs = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddMusicScreen(
          availablePlaylists: availablePlaylists,
          availableSongs: availableSongs,
        ),
      ),
    );

    if (selectedSongs != null && selectedSongs is List<Song>) {
      setState(() {
        songsList.addAll(selectedSongs);
      });
    }
  }

  // Share link method
  void _shareLink() {
    Share.share("Explore the world of music \nhttps://websonix.world/");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1134), // Dark purple background
      body: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with title and controls
                Row(
                  children: [
                    const Text(
                      "Ayushi's Jam",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white30),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.qr_code_2,
                          color: Colors.white, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Action buttons
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          showInviteContainer =
                              !showInviteContainer; // Toggle invite container
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text("Invite",
                          style: TextStyle(color: Colors.white)),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text("End",
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Toggle switches for others changing what's playing and volume
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Let others change what's playing",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.7, // Scale down the switch
                      child: CupertinoSwitch(
                        value: othersChangePlaying,
                        onChanged: (value) =>
                            _toggleSwitch('othersChangePlaying'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Let others change the volume",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.7, // Scale down the switch
                      child: CupertinoSwitch(
                        value: othersChangeVolume,
                        onChanged: (value) =>
                            _toggleSwitch('othersChangeVolume'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Now Playing section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Now Playing",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _showAddSongsDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF38B8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      child: const Text("Add songs",
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Draggable song list
                songsList.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 30.0),
                          child: Text(
                            "No songs in queue. Add songs to start playing!",
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      )
                    : SizedBox(
                        height: songsList.length *
                            70.0, // Adjust height based on number of songs
                        child: ReorderableListView.builder(
                          physics:
                              const NeverScrollableScrollPhysics(), // Disable scrolling
                          itemCount: songsList.length,
                          onReorderStart: (index) {
                            setState(() {
                              _draggingIndex = index;
                            });
                          },
                          onReorderEnd: (index) {
                            setState(() {
                              _draggingIndex = null;
                            });
                          },
                          onReorder: (oldIndex, newIndex) {
                            setState(() {
                              if (newIndex > oldIndex) newIndex -= 1;
                              final Song item = songsList.removeAt(oldIndex);
                              songsList.insert(newIndex, item);
                            });
                          },
                          proxyDecorator: (Widget child, int index,
                              Animation<double> animation) {
                            return Material(
                              color: Colors.transparent,
                              child: Opacity(
                                opacity: 0.5,
                                child: child,
                              ),
                            );
                          },
                          itemBuilder: (context, index) {
                            // Creating a unique key for each item using its index and song name
                            return GestureDetector(
                              key: ValueKey(
                                  '${songsList[index].songName}-$index'),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => JamMusicScreen(
                                      imageName: songsList[index].imagePath,
                                      songTitle: songsList[index].songName,
                                      artistName: songsList[index].artistName,
                                      songPath: songsList[index].songPath,
                                    ),
                                  ),
                                );
                              },
                              child: SongListTile(
                                imagePath: songsList[index].imagePath,
                                songName: songsList[index].songName,
                                artistName: songsList[index].artistName,
                                onDelete: () {
                                  setState(() {
                                    songsList.removeAt(index);
                                  });
                                },
                                isDragging: _draggingIndex == index,
                              ),
                            );
                          },
                        ),
                      ),
                const SizedBox(height: 20),

                // Invite your friends container (visible only when showInviteContainer is true)
                if (showInviteContainer)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4D4CAC),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text(
                          "Invite your friends",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Hot mic toggle
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Hot mic ",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            CupertinoSwitch(
                              value: hotMicEnabled,
                              onChanged: (value) => _toggleSwitch('hotMic'),
                            ),
                          ],
                        ),
                        const Text(
                          "Allow user to turn on a mic and sing along a track",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 10),

                        // Music Roulette toggle
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Music Roulette",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            CupertinoSwitch(
                              value: musicRouletteEnabled,
                              onChanged: (value) =>
                                  _toggleSwitch('musicRoulette'),
                            ),
                          ],
                        ),
                        const Text(
                          "Allow user to turn on a mic and sing along a track",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 16),

                        // Share link button
                        Center(
                          child: OutlinedButton(
                            onPressed: _shareLink,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                            ),
                            child: const Text("Share this link",
                                style: TextStyle(color: Colors.white)),
                          ),
                        ),
                        const Divider(color: Colors.white24, height: 32),

                        // Bluetooth connection
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Bluetooth Connection",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Turn on the Bluetooth and bring phones together",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.phone_android,
                                color: Colors.white),
                            const SizedBox(width: 4),
                            const Icon(Icons.phone_android,
                                color: Colors.white),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // QR code
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Scan QR code",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Scan the QR and let your friends join your Jam",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.white),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(Icons.qr_code,
                                  color: Colors.white, size: 50),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Song data model
class Song {
  final String imagePath;
  final String songName;
  final String artistName;
  final String songPath;

  Song({
    required this.songPath,
    required this.imagePath,
    required this.songName,
    required this.artistName,
  });
}

// New Playlist model
class Playlist {
  final String name;
  final String imagePath;
  final List<Song> songs;
  final int songCount;
  final bool isOfficial; // For marking playlists as official/personal
  bool isSelected; // To track selection in the UI

  Playlist({
    required this.name,
    required this.imagePath,
    required this.songs,
    required this.songCount,
    this.isOfficial = false,
    this.isSelected = false,
  });
}

// SongListTile with drag handle
class SongListTile extends StatelessWidget {
  final String imagePath;
  final String songName;
  final String artistName;
  final VoidCallback onDelete;
  final bool isDragging;

  const SongListTile({
    super.key,
    required this.imagePath,
    required this.songName,
    required this.artistName,
    required this.onDelete,
    this.isDragging = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          image: DecorationImage(
            image: CachedNetworkImageProvider(imagePath),
            fit: BoxFit.cover,
          ),
        ),
      ),
      title: Text(
        songName,
        style: TextStyle(
          color: isDragging ? Colors.grey : Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Text(
        artistName,
        style: TextStyle(
          color: isDragging ? Colors.grey : Colors.white.withOpacity(0.7),
          fontSize: 12,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white54),
            onPressed: onDelete,
          ),
          const Icon(Icons.drag_handle, color: Colors.white), // Drag handle
        ],
      ),
      dense: true,
    );
  }
}
