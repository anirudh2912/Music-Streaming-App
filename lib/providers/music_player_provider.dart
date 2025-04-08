import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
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
  
  // Add a flag to control auto-play behavior
  bool _autoPlayEnabled = true;
  
  // Add a list to store available songs for auto-play
  List<Map<String, dynamic>> _availableSongs = [];
  
  bool get autoPlayEnabled => _autoPlayEnabled;
  
  set autoPlayEnabled(bool value) {
    _autoPlayEnabled = value;
    notifyListeners();
  }
  
  MusicPlayerProvider() {
    _notificationService = MusicNotificationService(_audioPlayer);
    _initializeNotifications();
    _setupAudioPlayerListeners();
    _loadAvailableSongs();
  }

  Future<void> _initializeNotifications() async {
    await _notificationService.initializeService();
    debugPrint("Notifications initialized successfully");
  }

  // Load available songs from Firestore
  Future<void> _loadAvailableSongs() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('nfts').get();
      _availableSongs = snapshot.docs.map((doc) {
        final data = doc.data();
        final metadata = data['metadata'] as Map<String, dynamic>;
        
        String imageUrl = metadata['image'] ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }
        
        return {
          'songName': metadata['name'] ?? 'Unknown',
          'artistName': data['artist'] ?? 'Unknown Artist',
          'imageUrl': imageUrl,
          'musicFileUrl': data['musicFileUrl'] ?? '',
        };
      }).toList();
      
      debugPrint("Loaded ${_availableSongs.length} songs for auto-play");
    } catch (e) {
      debugPrint("Error loading available songs: $e");
    }
  }
  
  // Play a random song from available songs
  Future<void> playRandomSong() async {
    if (_availableSongs.isEmpty) {
      await _loadAvailableSongs();
      if (_availableSongs.isEmpty) {
        debugPrint("No songs available for auto-play");
        return;
      }
    }
    
    // Get a random song, but avoid playing the same song again
    final random = Random();
    Map<String, dynamic>? randomSong;
    
    if (_availableSongs.length > 1 && currentMusicFileUrl != null) {
      // Try to find a different song than the current one
      List<Map<String, dynamic>> differentSongs = _availableSongs
          .where((song) => song['musicFileUrl'] != currentMusicFileUrl)
          .toList();
      
      if (differentSongs.isNotEmpty) {
        randomSong = differentSongs[random.nextInt(differentSongs.length)];
      }
    }
    
    // If we couldn't find a different song or there's only one song, just pick randomly
    randomSong ??= _availableSongs[random.nextInt(_availableSongs.length)];
    
    // Play the selected song but don't start playing automatically
    await playSong(
      randomSong['songName'],
      randomSong['artistName'],
      randomSong['imageUrl'],
      randomSong['musicFileUrl'],
      autoPlay: false, // Don't auto-play
    );
    
    debugPrint("Loaded next random song: ${randomSong['songName']} but not playing yet");
  }

void _setupAudioPlayerListeners() {
  // Position updates
  _audioPlayer.positionStream.listen((position) {
    _position = position;
    // Only notify listeners once every 1000ms for position changes
    if (DateTime.now().difference(_lastUiUpdate).inMilliseconds > 1000) {
      _lastUiUpdate = DateTime.now();
      notifyListeners();
    }
  });

  // Duration updates
  _audioPlayer.durationStream.listen((duration) {
    if (duration != null) {
      _duration = duration;
      notifyListeners();
    }
  });

  // Player state changes
  _audioPlayer.playerStateStream.listen((state) {
    final wasPlaying = isPlaying;
    isPlaying = state.playing;
    
    // Only notify when play state changes
    if (wasPlaying != isPlaying) {
      notifyListeners();
    }
    
    // Handle completed song - this is where we implement auto-play
    if (state.processingState == ProcessingState.completed) {
      debugPrint("Song completed! Auto-play is ${_autoPlayEnabled ? 'enabled' : 'disabled'}");
      
      // Update position to end of song
      _position = _duration;
      notifyListeners();
      
      // Auto-play next random song if enabled
      if (_autoPlayEnabled) {
        playRandomSong();
      }
    }
  });
}

  Duration get position => _position;
  Duration get duration => _duration;

  Future<void> playSong(
    String songName,
    String artistName,
    String imageUrl,
    String musicFileUrl, {
    bool autoPlay = true, // Add parameter to control auto-play
  }) async {
    try {
      // Store current position if it's the same song
      Duration? lastPosition;
      bool isSameSong = currentMusicFileUrl == musicFileUrl;
      
      // If we're already playing this song, just return
      if (isSameSong && isPlaying) {
        return;
      }
      
      // If same song but paused, just resume
      if (isSameSong && !isPlaying && autoPlay) {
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
      
      // Start playing if autoPlay is true
      if (autoPlay) {
        await _audioPlayer.play();
      }
      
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

  // Toggle auto-play feature
  void toggleAutoPlay() {
    _autoPlayEnabled = !_autoPlayEnabled;
    debugPrint("Auto-play is now ${_autoPlayEnabled ? 'enabled' : 'disabled'}");
    notifyListeners();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _notificationService.dispose();
    super.dispose();
  }
}