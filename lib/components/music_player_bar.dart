import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import './../pages/listening_tracker.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';
import './full_music_player.dart';

class MusicPlayerBar extends StatefulWidget {
  final String songName;
  final String artistName;
  final String imageUrl;
  final String musicFileUrl;
  final AudioPlayer audioPlayer;
  final String? songId;

  const MusicPlayerBar({
    Key? key,
    required this.songName,
    required this.artistName,
    required this.imageUrl,
    required this.musicFileUrl,
    required this.audioPlayer,
    this.songId,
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
  String? _currentTrackingId;
  bool _autoPlayEnabled = true; // Add auto-play toggle

  @override
  void initState() {
    super.initState();

    // Create a unique song ID using a combination of song and artist
    _setupTrackerForCurrentSong();

    // Listen to player state changes
    widget.audioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          isPlaying = state.playing;
        });

        // Handle automatic tracking based on player state
        _handlePlayerStateChange(state);

        // Stop tracking if the song has completed
        if (state.processingState == ProcessingState.completed) {
          if (_listeningTracker != null) {
            _listeningTracker!.stopTracking();
            print(
                'Auto-stopped tracking due to song completion for: $_currentTrackingId');
          }
        }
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

  // Generate a unique ID for this song
  String _generateSongId() {
    // Use provided songId if available, otherwise generate from song and artist
    return widget.songId ??
        '${widget.artistName}_${widget.songName}'.replaceAll(' ', '_');
  }

  void _setupTrackerForCurrentSong() {
    // Stop any existing tracker
    if (_listeningTracker != null) {
      _listeningTracker!.stopTracking();
      _listeningTracker = null;
    }

    String songId = _generateSongId();

    // Create a new tracker
    _listeningTracker = ListeningTracker(
      songId: songId,
      songName: widget.songName,
      artistName: widget.artistName,
    );

    _currentTrackingId = songId;

    // Start tracking if the player is already playing
    if (widget.audioPlayer.playing) {
      _listeningTracker!.startTracking();
      print('Started tracking for song: $songId');
    }
  }

  void _handlePlayerStateChange(PlayerState state) {
    // First check if the song ID is still the same
    String currentSongId = _generateSongId();
    if (_currentTrackingId != currentSongId) {
      // If we're tracking a different song, reset and create a new tracker
      _setupTrackerForCurrentSong();
    }

    // Only start tracking if the player is actively playing (not just loaded)
    if (state.playing && state.processingState == ProcessingState.ready) {
      _listeningTracker?.startTracking();
    } else {
      _listeningTracker?.stopTracking();
    }
  }

  @override
  void didUpdateWidget(MusicPlayerBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Check if the song has changed
    if (oldWidget.songName != widget.songName ||
        oldWidget.artistName != widget.artistName) {
      _setupTrackerForCurrentSong();
    }
  }

  @override
  void dispose() {
    _textScrollController.dispose();
    _listeningTracker?.stopTracking();
    _listeningTracker = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        print("Tap detected on music bar");
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FullMusicPlayer(
              songName: widget.songName,
              artistName: widget.artistName,
              imageUrl: widget.imageUrl,
              musicFileUrl: widget.musicFileUrl,
              audioPlayer: widget.audioPlayer,
            ),
          ),
        );
      },
      behavior: HitTestBehavior.opaque, // Change from translucent to opaque
      child: Container(
        constraints: BoxConstraints(maxHeight: 70),
        decoration: BoxDecoration(
          color: const Color(0xFF5E35B1),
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

                  // Song Info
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
                                        widget.songName.length > 15
                                            ? -0.2
                                            : 0.0,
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
                        // Heart icon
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
                      // Auto-play/repeat toggle button
                      Consumer<MusicPlayerProvider>(
                        builder: (context, musicProvider, child) {
                          bool isRepeatMode = musicProvider.repeatMode;
                          bool isAutoPlayEnabled =
                              musicProvider.autoPlayEnabled;

                          IconData iconToShow;
                          Color iconColor;

                          if (isRepeatMode) {
                            iconToShow = Icons.repeat_one;
                            iconColor = Colors.white;
                          } else if (isAutoPlayEnabled) {
                            iconToShow = Icons.repeat;
                            iconColor = Colors.white;
                          } else {
                            iconToShow = Icons.repeat;
                            iconColor = Colors.white60;
                          }

                          return IconButton(
                            icon: Icon(iconToShow, color: iconColor, size: 20),
                            onPressed: () {
                              // This will cycle through the modes: autoplay -> repeat -> off -> autoplay
                              musicProvider.togglePlaybackMode();
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 24,
                              minHeight: 24,
                            ),
                          );
                        },
                      ),

                      IconButton(
                        icon: const Icon(Icons.skip_previous,
                            color: Colors.white, size: 24),
                        onPressed: () {
                          // Implement previous functionality or disable if not needed
                          // Most music players skip to beginning of track if pressed once
                          if (context
                                  .read<MusicPlayerProvider>()
                                  .position
                                  .inSeconds >
                              3) {
                            context
                                .read<MusicPlayerProvider>()
                                .seekTo(Duration.zero);
                          } else {
                            // Play previous song if you implement that functionality
                          }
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
                              print('Attempting to pause');
                              await widget.audioPlayer.pause();
                              _listeningTracker?.stopTracking();
                              print('Paused player');
                            } else {
                              print('Attempting to play');
                              String songId = _generateSongId();
                              print(
                                  'Current song ID: $songId vs tracking ID: $_currentTrackingId');

                              if (_currentTrackingId != songId) {
                                print(
                                    'Song ID mismatch, setting up new tracker');
                                _setupTrackerForCurrentSong();
                              }

                              if (widget.audioPlayer.playerState
                                      .processingState ==
                                  ProcessingState.idle) {
                                print('Setting URL');
                                await widget.audioPlayer
                                    .setUrl(widget.musicFileUrl);
                              }

                              await widget.audioPlayer.play();
                              _listeningTracker?.startTracking();
                              print(
                                  'Manually started tracking for: $_currentTrackingId');
                            }
                          },
                          padding: EdgeInsets.zero,
                        ),
                      ),

                      IconButton(
                        icon: const Icon(Icons.skip_next,
                            color: Colors.white, size: 24),
                        onPressed: () {
                          // First notify user we're loading
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Loading next song...'),
                              duration: Duration(milliseconds: 500),
                            ),
                          );

                          // Then play random song
                          context.read<MusicPlayerProvider>().playRandomSong();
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

            // Progress bar
            SizedBox(
              height: 14,
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: 3,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 5),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
                  activeTrackColor: Colors.white,
                  inactiveTrackColor: Colors.white.withOpacity(0.3),
                  thumbColor: Colors.white,
                  overlayColor: Colors.white.withOpacity(0.2),
                ),
                child: Consumer<MusicPlayerProvider>(
                  builder: (context, provider, _) {
                    return Slider(
                      min: 0,
                      max: provider.duration.inSeconds.toDouble() > 0
                          ? provider.duration.inSeconds.toDouble()
                          : 100,
                      value: provider.position.inSeconds.toDouble().clamp(
                            0,
                            provider.duration.inSeconds.toDouble() > 0
                                ? provider.duration.inSeconds.toDouble()
                                : 100,
                          ),
                      onChanged: (value) {
                        final newPosition = Duration(seconds: value.toInt());
                        provider.seekTo(newPosition);
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
