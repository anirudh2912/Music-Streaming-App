import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/jam/add_music_screen.dart';
import 'package:websonix/pages/jam/jam_music_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class JamRoomScreen extends StatefulWidget {
  final String roomName;
  final bool autoCreate;

  const JamRoomScreen({
    Key? key,
    this.roomName = "Jam Room",
    this.autoCreate = false,
  }) : super(key: key);

  @override
  State<JamRoomScreen> createState() => _JamRoomScreenState();
}

class _JamRoomScreenState extends State<JamRoomScreen> {
  bool hotMicEnabled = false;
  bool musicRouletteEnabled = false;
  bool showInviteContainer = false;
  bool othersChangePlaying = true;
  bool othersChangeVolume = true;
  String roomId = '';
  List<JamUser> participants = [];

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

    // Initialize room and participants
    _initializeRoom();

    // Initialize playlists (keep your existing code)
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

    // Add current user to participants
    _addCurrentUserToParticipants();
  }

  // Initialize the room
  Future<void> _initializeRoom() async {
    if (widget.autoCreate) {
      // Generate a unique room ID
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final cosmos = CosmosRestService();
        final roomDoc = {
          'name': widget.roomName,
          'hostId': user.uid,
          'hostName': user.displayName ?? user.email?.split('@')[0] ?? 'User',
          'createdAt': DateTime.now().toIso8601String(),
          'active': true,
        };
        // Build the full CosmosDB URL even if baseUrl is just the account name
        String baseUrl = cosmos.baseUrl;
        if (!baseUrl.startsWith('http')) {
          baseUrl = 'https://' +
              baseUrl.replaceAll(RegExp(r'^https?://'), '') +
              '.documents.azure.com:443/';
        }
        // Use baseUrl for any CosmosDB document access below
        final insertResult = await cosmos.insertOne('jam_rooms', roomDoc);
        roomId = insertResult['insertedId']?.toString() ?? '';
      }
    }
  }

  // Add current user to participants
  Future<void> _addCurrentUserToParticipants() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final newUser = JamUser(
        id: user.uid,
        name: user.displayName ?? user.email?.split('@')[0] ?? 'User',
        imageUrl: user.photoURL ??
            'https://ui-avatars.com/api/?name=${user.displayName ?? "User"}',
        isHost: true,
      );

      setState(() {
        participants.add(newUser);
      });
    }
  }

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
    Share.share("Join my Jam room! https://websonix.world/jam?room=$roomId");
  }

  // End jam session
  void _endJamSession() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1134), // Dark purple background
      body: SafeArea(
        child: Column(
          children: [
            // Top section with room name
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.roomName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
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
            ),

            // Participants grid
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Participants",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Participant grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.8,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: participants.length + 1, // +1 for "Add" button
                    itemBuilder: (context, index) {
                      if (index == participants.length) {
                        // "Add" button
                        return _buildAddParticipantItem();
                      } else {
                        // Regular participant
                        return _buildParticipantItem(participants[index]);
                      }
                    },
                  ),
                ],
              ),
            ),

            // Toggle switches
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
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
                        scale: 0.7,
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
                        scale: 0.7,
                        child: CupertinoSwitch(
                          value: othersChangeVolume,
                          onChanged: (value) =>
                              _toggleSwitch('othersChangeVolume'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Now Playing section
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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

                    // Song list
                    Expanded(
                      child: songsList.isEmpty
                          ? const Center(
                              child: Text(
                                "No songs in queue. Add songs to start playing!",
                                style: TextStyle(color: Colors.white70),
                              ),
                            )
                          : ListView.builder(
                              itemCount: songsList.length,
                              itemBuilder: (context, index) {
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => JamMusicScreen(
                                          imageName: songsList[index].imagePath,
                                          songTitle: songsList[index].songName,
                                          artistName:
                                              songsList[index].artistName,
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
                                    isDragging: false,
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom action buttons
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF2D1E4A),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.mic,
                    label: "Hot Mic",
                    isActive: hotMicEnabled,
                    onTap: () => _toggleSwitch('hotMic'),
                  ),
                  _buildActionButton(
                    icon: Icons.people,
                    label: "Invite",
                    isActive: false,
                    onTap: _shareLink,
                  ),
                  _buildActionButton(
                    icon: Icons.casino,
                    label: "Roulette",
                    isActive: musicRouletteEnabled,
                    onTap: () => _toggleSwitch('musicRoulette'),
                  ),
                  _buildActionButton(
                    icon: Icons.call_end,
                    label: "End",
                    isActive: false,
                    color: Colors.red,
                    onTap: _endJamSession,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build a participant item
  Widget _buildParticipantItem(JamUser user) {
    return Column(
      children: [
        Stack(
          children: [
            // User avatar
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: user.isHost ? Colors.purple : Colors.white24,
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: CachedNetworkImage(
                  imageUrl: user.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[800],
                    child: const Icon(Icons.person,
                        color: Colors.white54, size: 40),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[800],
                    child: const Icon(Icons.error, color: Colors.white54),
                  ),
                ),
              ),
            ),

            // Host badge if applicable
            if (user.isHost)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.purple,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.star, color: Colors.white, size: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          user.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // Build the "Add participant" item
  Widget _buildAddParticipantItem() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 2),
          ),
          child: InkWell(
            onTap: _shareLink,
            borderRadius: BorderRadius.circular(40),
            child: const Icon(
              Icons.add,
              color: Colors.white54,
              size: 40,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Invite",
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  // Build action button for bottom bar
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
    Color color = Colors.white,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? Colors.purple : const Color(0xFF1A1134),
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// Models and widgets (keep these from your existing code)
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

class Playlist {
  final String name;
  final String imagePath;
  final List<Song> songs;
  final int songCount;
  final bool isOfficial;
  bool isSelected;

  Playlist({
    required this.name,
    required this.imagePath,
    required this.songs,
    required this.songCount,
    this.isOfficial = false,
    this.isSelected = false,
  });
}

// New user model for jam participants
class JamUser {
  final String id;
  final String name;
  final String imageUrl;
  final bool isHost;

  JamUser({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.isHost = false,
  });
}

// Keep your existing SongListTile widget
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
          const Icon(Icons.drag_handle, color: Colors.white),
        ],
      ),
      dense: true,
    );
  }
}
