import 'package:flutter/material.dart';
import 'package:websonix/pages/Aidj/ai_dj_options.dart';
import 'package:websonix/pages/playlist_list.dart';

import '../playlist_screen.dart';
// import 'package:audioplayers/audioplayers.dart';

class AiDjMusicPlayer extends StatefulWidget {
  @override
  _AiDjMusicPlayerState createState() => _AiDjMusicPlayerState();
}

class _AiDjMusicPlayerState extends State<AiDjMusicPlayer> {
  // final AudioPlayer _audioPlayer = AudioPlayer();
  // bool isPlaying = false;
  // Duration _duration = Duration.zero;
  // Duration _position = Duration.zero;

  // @override
  // void initState() {
  //   super.initState();

  //   _audioPlayer.onDurationChanged.listen((d) {
  //     setState(() {
  //       _duration = d;
  //     });
  //   });

  //   _audioPlayer.onPositionChanged.listen((p) {
  //     setState(() {
  //       _position = p;
  //     });
  //   });

  //   _audioPlayer.onPlayerComplete.listen((event) {
  //     setState(() {
  //       isPlaying = false;
  //       _position = Duration.zero;
  //     });
  //   });
  // }

  // void _playPause() async {
  //   if (isPlaying) {
  //     await _audioPlayer.pause();
  //   } else {
  //     await _audioPlayer.play(UrlSource('https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3'));
  //   }
  //   setState(() {
  //     isPlaying = !isPlaying;
  //   });
  // }

  // void _seekTo(double value) {
  //   final position = Duration(seconds: value.toInt());
  //   _audioPlayer.seek(position);
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Discover Weekly", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {
              Navigator.push(context,
                    MaterialPageRoute(builder: (context) => AiDjOptionsScreen()));
            },
          ),
        ],
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Circular Visualizer
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: GestureDetector(
              onTap: () =>
Navigator.push(context, MaterialPageRoute(builder: (context) => PlaylistScreen()))
              ,
              child: Container(
                height: 300,
                child: Image.asset(
                  'lib/assets/tame.jpg', // Replace with your visualizer image
                  width: 300,
                  height: 300,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),


          SizedBox(height: 20),

          // Song Title and Artist Name
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "On my Way",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      "Salena",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => PlayListAddScreen())), icon: Image.asset('lib/assets/add_to_play.png',height: 40, fit: BoxFit.contain,), )
            ],
          ),

          SizedBox(height: 20),

          // Progress Bar
          Slider(
            activeColor: Colors.orange,
            inactiveColor: Colors.grey,
            value: 0.5, // Static value for now
            max: 1.0,
            onChanged: (value) {},
          ),

          // Control Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                icon: Icon(Icons.shuffle, color: Colors.white, size: 30),
                onPressed: () {},
              ),
              IconButton(
                icon: Icon(Icons.skip_previous, color: Colors.white, size: 40),
                onPressed: () {},
              ),
              FloatingActionButton(
                shape:  CircleBorder(),
                backgroundColor: Colors.white,
                child: Icon(Icons.play_arrow, color: Colors.blue, size: 40),
                onPressed: () {},
              ),
              IconButton(
                icon: Icon(Icons.skip_next, color: Colors.white, size: 40),
                onPressed: () {},
              ),
              IconButton(
                icon: Icon(Icons.share, color: Colors.white, size: 30),
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }
}

//   @override
//   void dispose() {
//     _audioPlayer.dispose();
//     super.dispose();
//   }
// }
