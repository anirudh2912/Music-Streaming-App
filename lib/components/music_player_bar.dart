import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart'
    show AudioPlayer, LoopMode, ProcessingState;
import 'dart:async';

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
  bool isBuffering = false;
  bool isLoading = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  // Stream subscriptions to manage and dispose properly
  late StreamSubscription<Duration?> _durationSubscription;
  late StreamSubscription<Duration> _positionSubscription;
  late StreamSubscription _playerStateSubscription;
  late StreamSubscription _playbackEventSubscription;

  // Add animation controller for play/pause button
  late AnimationController _playPauseController;
  late Animation<double> _playPauseAnimation;

  @override
  void initState() {
    super.initState();
    _playPauseController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _playPauseAnimation = CurvedAnimation(
      parent: _playPauseController,
      curve: Curves.fastOutSlowIn,
    );
    _initializeAudioPlayer();
  }

  Future<void> _initializeAudioPlayer() async {
    // Listen to player state changes with improved state handling
    _playerStateSubscription =
        widget.audioPlayer.playerStateStream.listen((playerState) {
      if (!mounted) return;

      setState(() {
        // Handle different processing states
        switch (playerState.processingState) {
          case ProcessingState.loading:
          case ProcessingState.buffering:
            isBuffering = true;
            isPlaying = playerState.playing;
            break;
          case ProcessingState.ready:
            isBuffering = false;
            isPlaying = playerState.playing;
            // Update animation controller based on playing state
            if (isPlaying) {
              _playPauseController.forward();
            } else {
              _playPauseController.reverse();
            }
            break;
          case ProcessingState.completed:
            isPlaying = false;
            isBuffering = false;
            _playPauseController.reverse();
            // Auto-seek to beginning when completed
            if (_position >= _duration && _duration > Duration.zero) {
              widget.audioPlayer.seek(Duration.zero);
            }
            break;
          case ProcessingState.idle:
            isPlaying = false;
            isBuffering = false;
            _playPauseController.reverse();
            break;
        }
      });
    });

    // Listen to duration changes
    _durationSubscription =
        widget.audioPlayer.durationStream.listen((newDuration) {
      if (!mounted) return;
      setState(() {
        _duration = newDuration ?? Duration.zero;
      });
    });

    // Listen to position changes
    _positionSubscription =
        widget.audioPlayer.positionStream.listen((newPosition) {
      if (!mounted) return;
      setState(() {
        _position = newPosition;
      });
    });

    // Add error handling for player errors
    _playbackEventSubscription = widget.audioPlayer.playbackEventStream.listen(
      (event) {},
      onError: (Object e, StackTrace st) {
        if (!mounted) return;
        setState(() {
          isPlaying = false;
          isBuffering = false;
          _playPauseController.reverse();
        });
      },
    );

    // Pre-load the audio file to check if it works
    await _preloadAudio();
  }

  Future<void> _preloadAudio() async {
    if (!mounted) return;

    try {
      setState(() {
        isLoading = true;
      });

      // Add timeout to prevent indefinite loading
      await widget.audioPlayer.setUrl(widget.musicFileUrl).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('Audio loading timed out');
        },
      );

      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading audio: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        _showErrorSnackBar(context, 'Unable to load audio. Please try again.');
      }
    }
  }

  // Show error messages to user
  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Format duration to display time
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  @override
  void dispose() {
    // Cancel all stream subscriptions to prevent memory leaks
    _durationSubscription.cancel();
    _positionSubscription.cancel();
    _playerStateSubscription.cancel();
    _playbackEventSubscription.cancel();
    _playPauseController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use MediaQuery for responsive sizing
    final screenWidth = MediaQuery.of(context).size.width;
    // Set minimum height and use percentage of screen height with safeguards
    final minHeight = 100.0;
    final maxHeight = 120.0;
    final calculatedHeight = MediaQuery.of(context).size.height * 0.12;
    final adaptiveHeight = calculatedHeight.clamp(minHeight, maxHeight) + 30;

    // Use LayoutBuilder to constrain the widget size
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          height: adaptiveHeight,
          decoration: BoxDecoration(
            color: const Color(0xFF5E35B1),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      // Album Art with loading placeholder and hero animation
                      Hero(
                        tag: 'album-${widget.songName}',
                        child: Material(
                          elevation: 4,
                          borderRadius: BorderRadius.circular(12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              widget.imageUrl,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  width: 64,
                                  height: 64,
                                  color: Colors.grey.shade300,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white70,
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 64,
                                  height: 64,
                                  color: Colors.grey,
                                  child: const Icon(Icons.music_note,
                                      color: Colors.white),
                                );
                              },
                            ),
                          ),
                        ),
                      ),

                      // Add some spacing between image and text
                      const SizedBox(width: 16),

                      // Expanded column with song info on top and controls below
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Top section: Song title and artist name
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Song name with marquee effect for long titles
                                Tooltip(
                                  message: widget.songName,
                                  child: Text(
                                    widget.songName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.2,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                // Artist name
                                Text(
                                  widget.artistName,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                    letterSpacing: 0.1,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),

                            // Bottom section: Media controls and like button
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                InkWell(
                                  onTap: () {
                                    if (!mounted) return;
                                    setState(() {
                                      isLiked = !isLiked;
                                    });
                                    // Add haptic feedback
                                    HapticFeedback.lightImpact();
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isLiked
                                          ? Colors.white10
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Icon(
                                      isLiked
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: isLiked ? Colors.red : Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ),

                                // Previous button with ripple effect
                                Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  child: InkWell(
                                    onTap: () {
                                      try {
                                        if (_position.inSeconds > 3) {
                                          widget.audioPlayer.seek(Duration.zero);
                                          // Add haptic feedback
                                          HapticFeedback.mediumImpact();
                                        } else {
                                          // Previous track logic would go here
                                        }
                                      } catch (e) {
                                        debugPrint('Error seeking: $e');
                                      }
                                    },
                                    borderRadius: BorderRadius.circular(20),
                                    child: const Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Icon(
                                        Icons.skip_previous,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                ),

                                // Play/Pause button with animation
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 5,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: isBuffering || isLoading
                                      ? const Center(
                                          child: SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              color: Color(0xFF5E35B1),
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        )
                                      : Material(
                                          color: Colors.transparent,
                                          shape: const CircleBorder(),
                                          clipBehavior: Clip.antiAlias,
                                          child: InkWell(
                                            onTap: () async {
                                              if (!mounted) return;
                                              try {
                                                // Add haptic feedback
                                                HapticFeedback.mediumImpact();
                                                
                                                if (isPlaying) {
                                                  await widget.audioPlayer
                                                      .pause();
                                                } else {
                                                  if (widget
                                                          .audioPlayer
                                                          .playerState
                                                          .processingState ==
                                                      ProcessingState.idle) {
                                                    if (!mounted) return;
                                                    setState(
                                                        () => isLoading = true);

                                                    await widget.audioPlayer
                                                        .setUrl(
                                                            widget.musicFileUrl)
                                                        .timeout(
                                                      const Duration(
                                                          seconds: 15),
                                                      onTimeout: () {
                                                        throw TimeoutException(
                                                            'Audio loading timed out');
                                                      },
                                                    );

                                                    if (!mounted) return;
                                                    setState(
                                                        () => isLoading = false);
                                                  }
                                                  await widget.audioPlayer
                                                      .play();
                                                }
                                              } catch (e) {
                                                debugPrint(
                                                    'Error playing audio: $e');
                                                if (mounted) {
                                                  setState(() {
                                                    isPlaying = false;
                                                    isLoading = false;
                                                    isBuffering = false;
                                                  });
                                                  _showErrorSnackBar(context,
                                                      'Error playing audio. Please try again.');
                                                }
                                              }
                                            },
                                            splashColor: const Color(0xFF5E35B1)
                                                .withOpacity(0.2),
                                            child: Center(
                                              child: AnimatedIcon(
                                                icon: AnimatedIcons.play_pause,
                                                progress: _playPauseAnimation,
                                                color: const Color(0xFF5E35B1),
                                                size: 28,
                                              ),
                                            ),
                                          ),
                                        ),
                                ),

                                // Next button with ripple effect
                                Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  child: InkWell(
                                    onTap: () {
                                      // Next track logic would go here
                                      HapticFeedback.mediumImpact();
                                    },
                                    borderRadius: BorderRadius.circular(20),
                                    child: const Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Icon(
                                        Icons.skip_next,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            // Time indicators and slider
                            Row(
                              children: [
                                // Current position
                                Text(
                                  _formatDuration(_position),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                
                                // Slider with expanded touch area
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderThemeData(
                                      trackHeight: 4,
                                      thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 6),
                                      overlayShape: const RoundSliderOverlayShape(
                                          overlayRadius: 16),
                                      activeTrackColor: Colors.white,
                                      inactiveTrackColor:
                                          Colors.white.withOpacity(0.3),
                                      thumbColor: Colors.white,
                                      overlayColor: Colors.white.withOpacity(0.2),
                                    ),
                                    child: Slider(
                                      min: 0,
                                      max: _duration.inSeconds.toDouble() > 0
                                          ? _duration.inSeconds.toDouble()
                                          : 1,
                                      value: _position.inSeconds.toDouble().clamp(
                                            0,
                                            _duration.inSeconds.toDouble() > 0
                                                ? _duration.inSeconds.toDouble()
                                                : 1,
                                          ),
                                      onChanged: (value) {
                                        if (_duration.inSeconds > 0) {
                                          try {
                                            final newPosition =
                                                Duration(seconds: value.toInt());
                                            widget.audioPlayer.seek(newPosition);
                                          } catch (e) {
                                            debugPrint(
                                                'Error seeking to position: $e');
                                          }
                                        }
                                      },
                                      // Add haptic feedback when dragging ends
                                      onChangeEnd: (_) {
                                        HapticFeedback.lightImpact();
                                      },
                                    ),
                                  ),
                                ),
                                
                                // Remaining time
                                Text(
                                  "-" + _formatDuration(_duration - _position),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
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
            ],
          ),
        );
      },
    );
  }
}