import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../notification_service.dart';

class MusicPlayerProvider extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  late final MusicNotificationService _notificationService;

  AudioPlayer get audioPlayer => _audioPlayer;

  String? currentSongName;
  String? currentArtistName;
  String? currentImageUrl;
  String? currentMusicFileUrl;
  bool isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  
  // Add a throttle mechanism for UI updates
  DateTime _lastUiUpdate = DateTime.now();
  
  MusicPlayerProvider() {
    _notificationService = MusicNotificationService(_audioPlayer);
    _initializeNotifications();
    _setupAudioPlayerListeners();
  }

  Future<void> _initializeNotifications() async {
    await _notificationService.initializeService();
    debugPrint("Notifications initialized successfully");
  }

  void _setupAudioPlayerListeners() {
    // Throttle position updates to reduce rebuilds
    _audioPlayer.positionStream.listen((position) {
      _position = position;
      // Only notify listeners once every 300ms for position changes (for smooth slider)
      if (DateTime.now().difference(_lastUiUpdate).inMilliseconds > 300) {
        _lastUiUpdate = DateTime.now();
        notifyListeners();
      }
    });

    _audioPlayer.durationStream.listen((duration) {
      if (duration != null) {
        _duration = duration;
        notifyListeners();
      }
    });

    _audioPlayer.playerStateStream.listen((state) {
      final wasPlaying = isPlaying;
      isPlaying = state.playing;
      
      // Only notify when play state changes
      if (wasPlaying != isPlaying) {
        notifyListeners();
      }
      
      // Handle completed song
      if (state.processingState == ProcessingState.completed) {
        // Auto-stop at end of song
        _position = _duration;
        notifyListeners();
      }
    });
  }

  Duration get position => _position;
  Duration get duration => _duration;

  Future<void> playSong(
    String songName,
    String artistName,
    String imageUrl,
    String musicFileUrl,
  ) async {
    try {
      // Store current position if it's the same song
      Duration? lastPosition;
      bool isSameSong = currentMusicFileUrl == musicFileUrl;
      
      // If we're already playing this song, just return
      if (isSameSong && isPlaying) {
        return;
      }
      
      // If same song but paused, just resume
      if (isSameSong && !isPlaying) {
        await resumeSong();
        return;
      }
      
      // Save position if it's the same song being restarted
      if (isSameSong) {
        lastPosition = _position;
      }
      
      // Update song info
      currentSongName = songName;
      currentArtistName = artistName;
      currentImageUrl = imageUrl;
      currentMusicFileUrl = musicFileUrl;

      // Load the song
      await _audioPlayer.setUrl(musicFileUrl);
      
      // If we have a previous position for this song, seek to it
      if (lastPosition != null && lastPosition > Duration.zero) {
        await _audioPlayer.seek(lastPosition);
      }
      
      // Start playing
      await _audioPlayer.play();
      
      // Show notification
      await _notificationService.showNotification(
        songName: songName,
        artistName: artistName,
        imageUrl: imageUrl,
      );
      
      notifyListeners();
    } catch (e) {
      debugPrint("Error playing song: $e");
    }
  }

  Future<void> pauseSong() async {
    try {
      await _audioPlayer.pause();
      notifyListeners();
    } catch (e) {
      debugPrint("Error pausing song: $e");
    }
  }

  Future<void> resumeSong() async {
    try {
      await _audioPlayer.play();
      notifyListeners();
    } catch (e) {
      debugPrint("Error resuming song: $e");
    }
  }

  Future<void> stopSong() async {
    try {
      // Store position before stopping
      Duration lastPosition = _position;
      
      await _audioPlayer.stop();
      await _notificationService.cancelNotification();
      
      // Don't reset these if you want to remember the last song
      // currentSongName = null;
      // currentArtistName = null;
      // currentImageUrl = null;
      // currentMusicFileUrl = null;
      
      // Store position for later use
      _position = lastPosition;
      
      notifyListeners();
    } catch (e) {
      debugPrint("Error stopping song: $e");
    }
  }

  Future<void> seekTo(Duration position) async {
    try {
      await _audioPlayer.seek(position);
      _position = position;
      notifyListeners();
    } catch (e) {
      debugPrint("Error seeking: $e");
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _notificationService.dispose();
    super.dispose();
  }
}