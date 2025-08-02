import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:websonix/components/artist_bio.dart';
import 'package:websonix/components/music_player_bar.dart';
import 'package:websonix/pages/artist_details.dart';
import 'package:websonix/pages/live_events/live_event_screen.dart';
import 'package:websonix/pages/live_rooms/liverooms.dart';
import 'package:websonix/pages/reel_feature/preview_item.dart';
import 'package:websonix/pages/reel_feature/reel_model.dart';
import 'package:websonix/pages/reel_feature/reels_page.dart';
import 'package:websonix/pages/antakshari_intro_screen.dart';
import 'package:websonix/pages/antakshari_home_screen.dart';
import 'package:websonix/providers/music_player_provider.dart';
import '../pages/game/quiz.dart';
import 'live_room.dart';
import 'package:websonix/multi.dart';
import 'package:websonix/pages/coming_soon_screen.dart';
import 'package:websonix/pages/new_releases.dart';

class ExplorePage extends StatefulWidget {
  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: Color(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: TextField(
          decoration: InputDecoration(
            hintText: 'Search',
            prefixIcon: Icon(Icons.search, color: Colors.white),
            filled: true,
            fillColor: Colors.grey[900],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30),
              borderSide: BorderSide.none,
            ),
          ),
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionsGrid(),
                  SizedBox(height: 20),
                  // Discover section
                  Text(
                    "Discover Something New",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  _buildHorizontalImageList(),
                  SizedBox(height: 20),
                  // Browse section
                  Text(
                    "Browse All",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  _buildBrowseGrid(),
                ],
              ),
            ),
          ),
          Consumer<MusicPlayerProvider>(
            builder: (context, musicPlayer, _) {
              // Only show the player bar if a song is set and properly initialized
              if (musicPlayer.currentSongName != null &&
                  musicPlayer.currentUsername != null &&
                  musicPlayer.currentImageUrl != null &&
                  musicPlayer.currentMusicFileUrl != null) {
                return MusicPlayerBar(
                  lyrics: musicPlayer.lyrics!,
                  songName: musicPlayer.currentSongName!,
                  artistName: musicPlayer.currentUsername!,
                  imageUrl: musicPlayer.currentImageUrl!,
                  musicFileUrl: musicPlayer.currentMusicFileUrl!,
                  audioPlayer: musicPlayer.audioPlayer,
                  songId: musicPlayer.currentSongId,
                  username: musicPlayer.currentUsername!,
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalImageList() {
    List<String> imageUrls = [
      "lib/assets/sup_listener.png", // Replace with your actual image paths
      "lib/assets/sup_listener.png", // Replace with your actual image paths
      "lib/assets/sup_listener.png", // Replace with your actual image paths
      "lib/assets/sup_listener.png", // Replace with your actual image paths
    ];

    final List<ReelModel> reels = [
      ReelModel(videoPath: 'lib/assets/videos/video1.mp4'),
      ReelModel(videoPath: 'lib/assets/videos/video2.mp4'),
      ReelModel(videoPath: 'lib/assets/videos/video3.mp4'),
    ];

    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: reels.length,
        itemBuilder: (context, index) {
          return PreviewItem(
            videoPath: reels[index].videoPath,
            onTap: () {
              // Navigate to full screen reels
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ReelsPage(reels: reels, initialIndex: index),
                ),
              );
            },
          );
        },
      ),
    );
    // SizedBox(
    //   height: 180,
    //   child: ListView(
    //     scrollDirection: Axis.horizontal,
    //     children: List.generate(
    //       imageUrls.length,
    //       (index) => GestureDetector(
    //         onTap: () {
    //           Navigator.push(
    //               context,
    //               PageRouteBuilder(
    //                 pageBuilder: (context, animation, secondaryAnimation) =>
    //                     ReelsPage(),
    //               ));
    //         },
    //         child: Container(
    //           width: 120,
    //           margin: EdgeInsets.only(right: 10),
    //           decoration: BoxDecoration(
    //             borderRadius: BorderRadius.circular(10),
    //             image: DecorationImage(
    //               image:
    //                   AssetImage(imageUrls[index]), // Using local asset images
    //               fit: BoxFit.cover, // Ensures the image covers the container
    //             ),
    //           ),
    //           child: Align(
    //             alignment: Alignment.center,
    //             child: Icon(
    //               Icons.play_circle_fill,
    //               color: Colors.white.withOpacity(0.8),
    //               size: 40, // Play button size
    //             ),
    //           ),
    //         ),
    //       ),
    //     ),
    //   ),
    // );
  }

  Widget _buildBrowseGrid() {
    return GridView.count(
      shrinkWrap: true,
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 3,
      children: [
        _buildBrowseButton("For You"),
        _buildBrowseButton("New Releases"),
        _buildBrowseButton("Hindi"),
        _buildBrowseButton("English"),
        _buildBrowseButton("Electronic"),
        _buildBrowseButton("Instrumental"),
      ],
    );
  }

  Widget _buildSectionsGrid() {
    return GridView.count(
      shrinkWrap: true,
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 3,
      children: [
        _buildSectionButton("Music"),
        _buildSectionButton("Games"),
        _buildSectionButton("Live Events"),
        _buildSectionButton("Rooms"),
      ],
    );
  }

  Widget _buildSectionButton(String title) {
    String img = "lib/assets/interact/music.jpg";
    Color color = Colors.white;
    if (title == "Music") {
      img = "lib/assets/interact/music.jpg";
      color = Color.fromRGBO(102, 102, 102, 1);
    } else if (title == "Games") {
      img = "lib/assets/interact/games.jpeg";
      color = Color.fromRGBO(104, 51, 106, 1);
    } else if (title == "Live Events") {
      img = "lib/assets/interact/events.jpeg";
      color = Color.fromRGBO(254, 208, 182, 1);
    } else if (title == "Rooms") {
      img = "lib/assets/interact/rooms.jpeg";
      color = Color.fromRGBO(77, 52, 242, 1);
    }

    return GestureDetector(
      onTap: () {
        if (title == "Games") {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => const GamesSelectionScreen()),
          );
        } else if (title == "Rooms") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => InteractiveRoomsScreen()),
          );
        } else if (title == "Live Events") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ComingSoonScreen()),
          );
        }
      },
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
            image: DecorationImage(
                image: AssetImage(img), fit: BoxFit.fitWidth, opacity: 0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color)),
        child: Text(
          title,
          style: TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildBrowseButton(String title) {
    return GestureDetector(
      onTap: () {
        if (title == "New Releases") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NewReleasesScreen()),
          );
        } else if (title == "For You") {
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return Dialog(
                backgroundColor: const Color(0xFF140A20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Container(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.music_note,
                        size: 60,
                        color: const Color(0xFFB163FF),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Coming Soon',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$title section is under development',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB163FF).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: const Color(0xFFB163FF)),
                        ),
                        child: const Text(
                          'Stay tuned for amazing content!',
                          style: TextStyle(
                            color: Color(0xFFB163FF),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFB163FF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text(
                            'Got it!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }
        // Add other navigation if needed
      },
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient:
              LinearGradient(colors: [Color(0xFF36215A), Color(0xFFEC8136)]),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class GamesSelectionScreen extends StatelessWidget {
  const GamesSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Choose Your Game",
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 22),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              "Select a game to play",
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 30),
            _buildGameOption(
              context,
              title: "Quiz Challenge",
              icon: Icons.quiz,
              color: Color(0xFFEC8136),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const QuizScreen()),
                );
              },
            ),
            const SizedBox(height: 20),
            _buildGameOption(
              context,
              title: "Musical Antakshari",
              icon: Icons.music_note,
              color: Color(0xFFEC8136),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => AntakshariIntroScreen()),
                );
              },
            ),
            const SizedBox(height: 50),

            // )
          ],
        ),
      ),
    );
  }

  Widget _buildGameOption(BuildContext context,
      {required String title,
      required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.5),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
