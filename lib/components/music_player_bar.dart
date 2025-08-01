import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import './../pages/listening_tracker.dart';
import 'package:provider/provider.dart';
import '../providers/music_player_provider.dart';
import './full_music_player.dart';
import '../globals.dart'; // Import globals.dart to access navigatorKey
import '../services/artist_stats_service.dart'; // Import the artist stats service
import 'package:websonix/providers/liked_songs_provider.dart';

class MusicPlayerBar extends StatefulWidget {
  final String songName;
  final String artistName;
  final String imageUrl;
  final String lyrics;
  final String musicFileUrl;
  final AudioPlayer audioPlayer;
  final String? songId;
  final String username;
  final bool isExclusiveDropPreview;
  final VoidCallback? onBuyBundle;

  const MusicPlayerBar({
    super.key,
    required this.songName,
    required this.lyrics,
    required this.artistName,
    required this.imageUrl,
    required this.musicFileUrl,
    required this.audioPlayer,
    required this.songId,
    required this.username,
    this.isExclusiveDropPreview = false,
    this.onBuyBundle,
  });

  @override
  State<MusicPlayerBar> createState() => _MusicPlayerBarState();
}

class _MusicPlayerBarState extends State<MusicPlayerBar>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool isPlaying = false;
  bool isLiked = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  late AnimationController _textScrollController;
  ListeningTracker? _listeningTracker;
  String? _currentTrackingId;
  bool _isLikeLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _setupTrackerForCurrentSong();
    _checkIfSongIsLiked();

    widget.audioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          isPlaying = state.playing;
        });

        _handlePlayerStateChange(state);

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

    _textScrollController = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    )..repeat(reverse: true);
  }

  // Check if the current song is liked by the user
  void _checkIfSongIsLiked() {
    if (widget.songId == null) return;
    final likedSongsProvider =
        Provider.of<LikedSongsProvider>(context, listen: false);
    setState(() {
      isLiked = likedSongsProvider.isSongLiked(widget.songId!);
    });
  }

  // Handle like/unlike action
  Future<void> _toggleLike() async {
    if (widget.songId == null) return;
    setState(() {
      _isLikeLoading = true;
    });
    try {
      final likedSongsProvider =
          Provider.of<LikedSongsProvider>(context, listen: false);
      final artistStatsService = ArtistStatsService();
      await likedSongsProvider.toggleLike(widget.songId!);
      setState(() {
        isLiked = likedSongsProvider.isSongLiked(widget.songId!);
      });
      // Update artist stats
      artistStatsService.updateAnalytics(
        widget.username,
        'saves',
        delta: isLiked ? 1 : -1,
      );
    } catch (e) {
      print('Error toggling like: $e');
    } finally {
      setState(() {
        _isLikeLoading = false;
      });
    }
  }

  String _generateSongId() {
    return widget.songId ??
        '${widget.username}_${widget.songName}'.replaceAll(' ', '_');
  }

  void _setupTrackerForCurrentSong() {
    if (_listeningTracker != null) {
      _listeningTracker!.stopTracking();
      _listeningTracker = null;
    }

    String songId = _generateSongId();

    _listeningTracker = ListeningTracker(
      songId: songId,
      songName: widget.songName,
      username: widget.username,
    );

    _currentTrackingId = songId;

    // Increment listeners count for the artist
    final artistStatsService = ArtistStatsService();
    artistStatsService.updateAnalytics(widget.username, 'listeners', delta: 1);

    if (widget.audioPlayer.playing) {
      _listeningTracker!.startTracking();
      print('Started tracking for song: $songId');
    }
  }

  void _handlePlayerStateChange(PlayerState state) {
    String currentSongId = _generateSongId();
    if (_currentTrackingId != currentSongId) {
      _setupTrackerForCurrentSong();
    }

    if (state.playing && state.processingState == ProcessingState.ready) {
      _listeningTracker?.startTracking();
    } else if (state.processingState == ProcessingState.completed) {
      _listeningTracker?.stopTracking();
      print('Auto-stopped tracking due to song completion for: $_currentTrackingId');
      
      // If repeat is enabled, restart tracking for a new session
      if (widget.audioPlayer.loopMode == LoopMode.one) {
        _setupTrackerForCurrentSong(); // Reset tracker for new session
        _listeningTracker?.startTracking();
        print('Started new tracking session for looped song: $_currentTrackingId');
      }
    } else {
      _listeningTracker?.stopTracking();
    }
  }

  @override
  void didUpdateWidget(MusicPlayerBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.songName != widget.songName ||
        oldWidget.artistName != widget.artistName ||
        oldWidget.songId != widget.songId ||
        oldWidget.username != widget.username) {
      _setupTrackerForCurrentSong();
      _checkIfSongIsLiked(); // Recheck like status when song changes
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _textScrollController.dispose();
    _listeningTracker?.stopTracking();
    _listeningTracker = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.inactive:
        // App is going to background or being closed - save listening time
        if (_listeningTracker != null) {
          print('[LIFECYCLE] App going to background/closing - stopping tracker to save listening time');
          _listeningTracker!.stopTracking();
        }
        break;
      case AppLifecycleState.resumed:
        // App is coming back to foreground - restart tracking if music is playing
        if (widget.audioPlayer.playing && _listeningTracker != null) {
          print('[LIFECYCLE] App resumed - restarting tracker');
          _listeningTracker!.startTracking();
        }
        break;
      case AppLifecycleState.hidden:
        // Handle hidden state if needed
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Calculate if song name needs scrolling
    bool needsScrolling = widget.songName.length > 15;

    return GestureDetector(
      onTap: () {
        navigatorKey.currentState!.push(
          MaterialPageRoute(
            builder: (context) => FullMusicPlayer(
              lyrics: widget.lyrics,
              songName: widget.songName,
              artistName: widget.artistName,
              imageUrl: widget.imageUrl,
              musicFileUrl: widget.musicFileUrl,
              audioPlayer: widget.audioPlayer,
              songId: widget.songId,
              isExclusiveDropPreview: widget.isExclusiveDropPreview,
              onBuyBundle: widget.onBuyBundle,
            ),
          ),
        );
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 70),
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Row(
                children: [
                  // Album artwork
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        widget.imageUrl,
                        width: 45,
                        height: 45,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 45,
                            height: 45,
                            color: Colors.grey.shade800,
                            child: const Icon(Icons.music_note,
                                color: Colors.white70),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Song and artist info
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Song name with animated scrolling if needed
                        ShaderMask(
                          shaderCallback: (Rect bounds) {
                            return LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.white,
                                Colors.white,
                                Colors.transparent
                              ],
                              stops: const [0.0, 0.1, 0.9, 1.0],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ).createShader(bounds);
                          },
                          blendMode: BlendMode.dstIn,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: Offset.zero,
                              end: Offset(needsScrolling ? -0.3 : 0.0, 0.0),
                            ).animate(_textScrollController),
                            child: Text(
                              widget.songName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                              overflow: TextOverflow.visible,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Artist name
                        Text(
                          widget.artistName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // Like button with Firebase integration
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isLikeLoading ? null : _toggleLike,
                      borderRadius: BorderRadius.circular(20),
                      splashColor: Colors.white24,
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: _isLikeLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : Consumer<LikedSongsProvider>(
                                builder: (context, likedSongsProvider, _) {
                                  final bool currentlyLiked = widget.songId != null && likedSongsProvider.isSongLiked(widget.songId!);
                                  return Icon(
                                    currentlyLiked
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: currentlyLiked ? Colors.red : Colors.white,
                                    size: 22,
                                  );
                                },
                              ),
                      ),
                    ),
                  ),

                  // Play/pause button
                  Container(
                    width: 42,
                    height: 42,
                    margin: const EdgeInsets.only(right: 16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        isPlaying ? Icons.pause : Icons.play_arrow,
                        color: const Color(0xFF5E35B1),
                        size: 24,
                      ),
                      onPressed: () async {
                        if (isPlaying) {
                          await widget.audioPlayer.pause();
                          _listeningTracker?.stopTracking();
                        } else {
                          String songId = _generateSongId();

                          if (_currentTrackingId != songId) {
                            _setupTrackerForCurrentSong();
                          }

                          if (widget.audioPlayer.playerState.processingState ==
                              ProcessingState.idle) {
                            await widget.audioPlayer
                                .setUrl(widget.musicFileUrl);
                          }

                          await widget.audioPlayer.play();
                          _listeningTracker?.startTracking();
                        }
                      },
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),

            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 14,
                child: SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 2.5,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 4),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 7),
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
            ),
          ],
        ),
      ),
    );
  }
}
