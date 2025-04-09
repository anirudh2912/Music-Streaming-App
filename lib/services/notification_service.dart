import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'package:flutter/material.dart';

// This class will handle the background audio task
class AudioPlayerHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  AudioPlayer get player => _player;
  final _playlist = ConcatenatingAudioSource(children: []);
  
  // Constructor
  AudioPlayerHandler() {
    _loadEmptyPlaylist();
    _listenToPlaybackState();
    _listenToCurrentPosition();
    _listenToBufferedPosition();
    _listenToTotalDuration();
    _listenToChangesInSong();
  }

  Future<void> _loadEmptyPlaylist() async {
    try {
      await _player.setAudioSource(_playlist);
    } catch (e) {
      print("Error: $e");
    }
  }

  void _listenToPlaybackState() {
    _player.playerStateStream.listen((playerState) {
      final isPlaying = playerState.playing;
      final processingState = {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[playerState.processingState]!;
      
      playbackState.add(playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: processingState,
        playing: isPlaying,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ));
    });
  }

  void _listenToCurrentPosition() {
    _player.positionStream.listen((position) {
      final oldState = playbackState.value;
      playbackState.add(oldState.copyWith(
        updatePosition: position,
      ));
    });
  }

  void _listenToBufferedPosition() {
    _player.bufferedPositionStream.listen((bufferedPosition) {
      final oldState = playbackState.value;
      playbackState.add(oldState.copyWith(
        bufferedPosition: bufferedPosition,
      ));
    });
  }

  void _listenToTotalDuration() {
    _player.durationStream.listen((totalDuration) {
      final oldState = mediaItem.value;
      if (oldState != null) {
        mediaItem.add(oldState.copyWith(
          duration: totalDuration,
        ));
      }
    });
  }

  void _listenToChangesInSong() {
    _player.currentIndexStream.listen((index) {
      if (index != null) {
        // Update mediaItem with the current song
        if (_playlist.length > index) {
          mediaItem.add(MediaItem(
            id: _currentMediaItems[index].id,
            album: _currentMediaItems[index].album,
            title: _currentMediaItems[index].title,
            artist: _currentMediaItems[index].artist,
            duration: _player.duration,
            artUri: _currentMediaItems[index].artUri,
          ));
        }
      }
    });
  }

  // Holds the current queue of songs
  final List<MediaItem> _currentMediaItems = [];

  // Override play control
  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> stop() async {
    await _player.stop();
    return super.stop();
  }

  // Play a specific song
  Future<void> playSong({
    required String songName,
    required String artistName,
    required String imageUrl,
    required String musicFileUrl,
    required String songId,
    bool autoPlay = true,
  }) async {
    try {
      // Create a media item for the song
      MediaItem item = MediaItem(
        id: songId,
        title: songName,
        artist: artistName,
        album: 'WebSoniX',
        artUri: Uri.parse(imageUrl),
        duration: Duration.zero,
      );

      // Update the playlist
      _currentMediaItems.clear();
      _currentMediaItems.add(item);
      
      // Clear existing playlist and add new song
      await _playlist.clear();
      await _playlist.add(AudioSource.uri(Uri.parse(musicFileUrl), tag: item));
      
      // Update system UI with media info
      mediaItem.add(item);
      
      if (autoPlay) {
        await _player.play();
      }
    } catch (e) {
      print("Error playing song: $e");
    }
  }

  // Add a song to queue
  Future<void> addSongToQueue({
    required String songName,
    required String artistName,
    required String imageUrl,
    required String musicFileUrl,
    required String songId,
  }) async {
    try {
      MediaItem item = MediaItem(
        id: songId,
        title: songName,
        artist: artistName,
        album: 'WebSoniX',
        artUri: Uri.parse(imageUrl),
        duration: Duration.zero,
      );
      
      _currentMediaItems.add(item);
      await _playlist.add(AudioSource.uri(Uri.parse(musicFileUrl), tag: item));
      
      // Notify system of queue changes
      queue.add(_currentMediaItems);
    } catch (e) {
      print("Error adding song to queue: $e");
    }
  }

  // Cleanup resources
  @override
Future<void> dispose() async {
  await _player.dispose();
}
}

// Provider to manage the audio service
class MusicPlayerProvider extends ChangeNotifier {
  late AudioPlayerHandler _audioHandler;
  bool _initialized = false;
  
  // Song info
  String? currentSongName;
  String? currentArtistName;
  String? currentImageUrl;
  String? currentMusicFileUrl;
  String? currentSongId;
  bool isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  
  // Throttle mechanism for UI updates
  DateTime _lastUiUpdate = DateTime.now();
  
  // Auto-play flag
  bool _autoPlayEnabled = true;
  
  // Available songs for auto-play
  List<Map<String, dynamic>> _availableSongs = [];
  
  bool get autoPlayEnabled => _autoPlayEnabled;
  
  set autoPlayEnabled(bool value) {
    _autoPlayEnabled = value;
    notifyListeners();
  }
  
  AudioPlayer get audioPlayer => _audioHandler.player;
  
  MusicPlayerProvider() {
    _initializeAudioService();
  }
  
  Future<void> _initializeAudioService() async {
    try {
      _audioHandler = await AudioService.init(
        builder: () => AudioPlayerHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.websonix.music',
          androidNotificationChannelName: 'WebSoniX Music',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
          androidShowNotificationBadge: true,
          notificationColor: Color(0xFF5E35B1),
        ),
      );
      
      _setupAudioHandlerListeners();
      _loadAvailableSongs();
      _initialized = true;
      debugPrint("Audio service initialized successfully");
    } catch (e) {
      debugPrint("Failed to initialize audio service: $e");
    }
  }
  
  void _setupAudioHandlerListeners() {
    // Listen to playback state changes
    _audioHandler.playbackState.listen((state) {
      isPlaying = state.playing;
      _position = state.position;
      
      // Only notify listeners once every 1000ms for position changes
      if (DateTime.now().difference(_lastUiUpdate).inMilliseconds > 1000) {
        _lastUiUpdate = DateTime.now();
        notifyListeners();
      }
      
      // Handle song completion for auto-play
      if (state.processingState == AudioProcessingState.completed && _autoPlayEnabled) {
        debugPrint("Song completed! Auto-play is enabled");
        playRandomSong();
      }
    });
    
    // Listen to current media item
    _audioHandler.mediaItem.listen((item) {
      if (item != null) {
        currentSongName = item.title;
        currentArtistName = item.artist;
        currentImageUrl = item.artUri?.toString();
        currentSongId = item.id;
        _duration = item.duration ?? Duration.zero;
        notifyListeners();
      }
    });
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
          'songId': doc.id,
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
    
    // Play the selected song
    await playSong(
      randomSong['songName'],
      randomSong['artistName'],
      randomSong['imageUrl'],
      randomSong['musicFileUrl'],
      songId: randomSong['songId'] ?? randomSong['songName'],
      autoPlay: _autoPlayEnabled,
    );
    
    debugPrint("Loaded next random song: ${randomSong['songName']}");
  }

  Duration get position => _position;
  Duration get duration => _duration;

  Future<void> playSong(
    String songName,
    String artistName,
    String imageUrl,
    String musicFileUrl, {
    String? songId,
    bool autoPlay = true,
  }) async {
    if (!_initialized) {
      await _initializeAudioService();
    }
    
    try {
      // Generate a song ID if not provided
      final String actualSongId = songId ?? '${artistName}_${songName}'.replaceAll(' ', '_');
      
      // Update state variables
      currentSongName = songName;
      currentArtistName = artistName;
      currentImageUrl = imageUrl;
      currentMusicFileUrl = musicFileUrl;
      currentSongId = actualSongId;
      
      // Play using audio handler
      await _audioHandler.playSong(
        songName: songName,
        artistName: artistName,
        imageUrl: imageUrl,
        musicFileUrl: musicFileUrl,
        songId: actualSongId,
        autoPlay: autoPlay,
      );
      
      notifyListeners();
    } catch (e) {
      debugPrint("Error playing song: $e");
    }
  }

  Future<void> pauseSong() async {
    try {
      await _audioHandler.pause();
      notifyListeners();
    } catch (e) {
      debugPrint("Error pausing song: $e");
    }
  }

  Future<void> resumeSong() async {
    try {
      await _audioHandler.play();
      notifyListeners();
    } catch (e) {
      debugPrint("Error resuming song: $e");
    }
  }

  Future<void> stopSong() async {
    try {
      await _audioHandler.stop();
      notifyListeners();
    } catch (e) {
      debugPrint("Error stopping song: $e");
    }
  }

  Future<void> seekTo(Duration position) async {
    try {
      await _audioHandler.seek(position);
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
    _audioHandler.dispose();
    super.dispose();
  }
}