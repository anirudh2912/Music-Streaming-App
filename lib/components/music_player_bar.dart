import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import './../pages/listening_tracker.dart';

class MusicPlayerBar extends StatefulWidget {
  final String songName;
  final String artistName;
  final String imageUrl;
  final String musicFileUrl;
  final AudioPlayer audioPlayer;
  

  const MusicPlayerBar({
    Key? key,
    required this.songName,
    required this.artistName,
    required this.imageUrl,
    required this.musicFileUrl,
    required this.audioPlayer,
  }) : super(key: key);

  @override
  State<MusicPlayerBar> createState() => _MusicPlayerBarState();
}

class _MusicPlayerBarState extends State<MusicPlayerBar>
    with SingleTickerProviderStateMixin {
  bool isPlaying = false;
  bool isLiked = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  late AnimationController _textScrollController;
  ListeningTracker? _listeningTracker;

  @override
  void initState() {
    super.initState();
    // Listen to player state changes
widget.audioPlayer.playerStateStream.listen((state) {
  if (mounted) {
    setState(() {
      isPlaying = state.playing;
    });
  }
});

widget.audioPlayer.durationStream.listen((newDuration) {
  if (mounted && newDuration != null) {
    setState(() {
      _duration = newDuration;
    });
  }
});

widget.audioPlayer.positionStream.listen((newPosition) {
  if (mounted) {
    setState(() {
      _position = newPosition;
    });
  }
});

    // For scrolling text animation
    _textScrollController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
  }

@override
void dispose() {
  _textScrollController.dispose();
  _listeningTracker?.stopTracking();
  super.dispose();
}


  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Container(
      constraints:
          BoxConstraints(maxHeight: 70), // Constrain height to avoid overflow
      decoration: BoxDecoration(
        color:
            const Color(0xFF5E35B1), // Deep purple color that matches the image
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Main player content
          Expanded(
            child: Row(
              children: [
                // Album Art
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Image.network(
                      widget.imageUrl,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 40,
                          height: 40,
                          color: Colors.grey,
                          child: const Icon(Icons.error),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Song Info with Heart moved further right
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      // Song name and artist name in column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Scrolling text for song name
                            ShaderMask(
                              shaderCallback: (Rect bounds) {
                                return LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    Colors.white,
                                    Colors.white,
                                    Colors.transparent
                                  ],
                                  stops: [0.0, 0.1, 0.9, 1.0],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ).createShader(bounds);
                              },
                              blendMode: BlendMode.dstIn,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: Offset.zero,
                                  end: Offset(
                                      widget.songName.length > 15 ? -0.2 : 0.0,
                                      0.0),
                                ).animate(_textScrollController),
                                child: Text(
                                  widget.songName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.visible,
                                ),
                              ),
                            ),
                            // Artist name
                            Text(
                              widget.artistName,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      // Heart icon - positioned far right
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              isLiked = !isLiked;
                            });
                          },
                          child: Icon(
                            isLiked ? Icons.favorite : Icons.favorite_border,
                            color: isLiked ? Colors.red : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Media Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Loop icon moved to the left of previous button
                    IconButton(
                      icon: const Icon(Icons.loop,
                          color: Colors.white60, size: 20),
                      onPressed: () {
                        // Handle repeat
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                      ),
                    ),

                    // Previous button
                    IconButton(
                      icon: const Icon(Icons.skip_previous,
                          color: Colors.white, size: 24),
                      onPressed: () {
                        // Handle previous
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                    ),

                    // Play/Pause button
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          isPlaying ? Icons.pause : Icons.play_arrow,
                          color: const Color(0xFF5E35B1),
                          size: 20,
                        ),
onPressed: () async {
  if (isPlaying) {
    await widget.audioPlayer.pause();
    _listeningTracker?.stopTracking();
  } else {
    // Stop any existing tracker before creating a new one
    _listeningTracker?.reset();

    // Create a new tracker instance for this song
    _listeningTracker = ListeningTracker(
      songId: widget.songName, // Use a unique song ID if available
      songName: widget.songName,
      artistName: widget.artistName,
    );

    if (widget.audioPlayer.playerState.processingState == ProcessingState.idle) {
      await widget.audioPlayer.setUrl(widget.musicFileUrl);
    }
    await widget.audioPlayer.play();
    _listeningTracker?.startTracking();
  }
},
                        padding: EdgeInsets.zero,
                      ),
                    ),

                    // Next button
                    IconButton(
                      icon: const Icon(Icons.skip_next,
                          color: Colors.white, size: 24),
                      onPressed: () {
                        // Handle next
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ],
            ),
          ),

          // Progress bar with thumb - positioned at bottom of the container
          SizedBox(
            height: 14,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
                activeTrackColor: Colors.white,
                inactiveTrackColor: Colors.white.withOpacity(0.3),
                thumbColor: Colors.white,
                overlayColor: Colors.white.withOpacity(0.2),
              ),
              child: Slider(
                min: 0,
                max: _duration.inSeconds.toDouble() > 0
                    ? _duration.inSeconds.toDouble()
                    : 100,
                value: _position.inSeconds.toDouble().clamp(
                      0,
                      _duration.inSeconds.toDouble() > 0
                          ? _duration.inSeconds.toDouble()
                          : 100,
                    ),
                onChanged: (value) {
                  final newPosition = Duration(seconds: value.toInt());
                  widget.audioPlayer.seek(newPosition);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
