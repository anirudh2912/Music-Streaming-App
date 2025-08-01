import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:math';
import 'package:websonix/services/notification_service.dart';
import 'package:provider/provider.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';


class MusicPlayerProvider extends ChangeNotifier {
  final AudioPlayerHandler _audioHandler;

  // Constructor that takes the AudioHandler
  MusicPlayerProvider(this._audioHandler) {
    _setupAudioPlayerListeners();
    _loadAvailableSongs();

    // Set up both callbacks
    _audioHandler.setSkipNextCallback(() {
      playRandomSong();
    });

    _audioHandler.setSkipPreviousCallback(() {
      // For previous, either go to start or play a different song
      // The simplest implementation is to just go to the beginning
      seekTo(Duration.zero);
    });

    syncWithAudioHandler(_audioHandler);
  }

  // Access the actual player if needed
  AudioPlayer get audioPlayer => _audioHandler.player;

  String? currentSongName;
  String? _currentSongId;
  String? currentUsername;
  String? currentImageUrl;
  String? currentMusicFileUrl;
  String? lyrics; // Add a field for lyrics
  bool isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration _bufferedPosition = Duration.zero;

  // Add a throttle mechanism for UI updates
  DateTime _lastUiUpdate = DateTime.now();

  // Track if user has played at least one song
  bool _hasUserPlayedSong = false;

  // Add two flags to control playback behavior
  bool _autoPlayEnabled = true; // Auto-play next random song
  bool _repeatMode = false; // Repeat current song
  bool _isPreviewMode = false; // Track if we're in preview mode

  // Add a list to store available songs for auto-play
  List<Map<String, dynamic>> _availableSongs = [];

  bool get autoPlayEnabled => _autoPlayEnabled;
  bool get repeatMode => _repeatMode;
  bool get hasUserPlayedSong => _hasUserPlayedSong;
  String? get currentSongId => _currentSongId;
  bool get isPreviewMode => _isPreviewMode;
  
  bool get canPlayCurrentSong => currentMusicFileUrl != null && currentMusicFileUrl != "preview_ended";
  
  // Track if current song is an exclusive drop preview
  bool _isExclusiveDropPreview = false;
  String? _exclusiveDropSongId;
  
  bool get isExclusiveDropPreview => _isExclusiveDropPreview;
  String? get exclusiveDropSongId => _exclusiveDropSongId;

  set autoPlayEnabled(bool value) {
    _autoPlayEnabled = value;
    notifyListeners();
  }

  set repeatMode(bool value) {
    _repeatMode = value;
    notifyListeners();
  }

  set isPreviewMode(bool value) {
    _isPreviewMode = value;
    notifyListeners();
  }

  // Load available songs from Cosmos DB
  Future<void> _loadAvailableSongs() async {
    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection = dotenv.env['COSMOSDB_NFT_COLLECTION'] ?? 'nfts';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
      final body = {"query": "SELECT * FROM c"};
      final result =
          await cosmos.queryCosmos(url: url, method: 'POST', body: body);
      final docs = (result['Documents'] ?? result['documents'] ?? []) as List;
      _availableSongs = docs.map((doc) {
        final data = doc;
        final metadata = data['metadata'] as Map<String, dynamic>;

        String imageUrl = metadata['image'] ?? '';
        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }

        // Get lyrics from metadata and provide a default value if it's null
        String songLyrics = metadata['lyrics'] ?? 'No lyrics available';
        String nftId = data['id'] ?? data['_id']?.toString() ?? '';
        debugPrint(
            "Loaded lyrics for  [1m${metadata['name']} [0m: ${songLyrics.substring(0, min(50, songLyrics.length))}...");

        return {
          'songName': metadata['name'] ?? 'Unknown',
          'username': data['username'] ?? 'Unknown Artist',
          'imageUrl': imageUrl,
          'musicFileUrl': data['musicFileUrl'] ?? '',
          'lyrics': songLyrics,
          'id': nftId,
        };
      }).toList();

      debugPrint(
          "Loaded  [1m${_availableSongs.length} [0m songs for auto-play");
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

    try {
      // Get a random song, but avoid playing the same song again
      final random = Random();
      Map<String, dynamic>? randomSong;

      if (_availableSongs.length > 1 && currentMusicFileUrl != null) {
        List<Map<String, dynamic>> differentSongs = _availableSongs
            .where((song) => song['musicFileUrl'] != currentMusicFileUrl)
            .toList();

        if (differentSongs.isNotEmpty) {
          randomSong = differentSongs[random.nextInt(differentSongs.length)];
        }
      }

      randomSong ??= _availableSongs[random.nextInt(_availableSongs.length)];

      // Force stop current playback and reset player
      await _audioHandler.stop();
      await Future.delayed(Duration(milliseconds: 100));

      // Update state immediately
      _hasUserPlayedSong = true;
      currentSongName = randomSong['songName'];
      currentUsername = randomSong['username'];
      currentImageUrl = randomSong['imageUrl'];
      currentMusicFileUrl = randomSong['musicFileUrl'];
      lyrics =
          randomSong['lyrics']; // Set lyrics from the randomly selected song

      debugPrint(
          "Setting lyrics for random song: ${lyrics?.substring(0, min(50, lyrics?.length ?? 0))}...");

      // Notify before playing new song
      notifyListeners();

      // Play the new song
      await _audioHandler.playSong(
        songName: randomSong['songName'],
        username: randomSong['username'],
        imageUrl: randomSong['imageUrl'],
        musicFileUrl: randomSong['musicFileUrl'],
        songId: randomSong['id'],
        autoPlay: true,
      );

      // Force play after a short delay
      await Future.delayed(Duration(milliseconds: 150));
      if (!_audioHandler.player.playing) {
        debugPrint("Forcing play command after delay");
        await _audioHandler.player.play();
      }

      debugPrint("Random song playback initiated: ${randomSong['songName']}");
    } catch (e) {
      debugPrint("Error in playRandomSong: $e");
    }
  }

  // Add method to handle recovery from stuck/stopped state
  Future<void> recoverPlayback() async {
    if (currentMusicFileUrl == null) return;

    try {
      debugPrint("Attempting to recover playback");
      await _audioHandler.stop();
      await Future.delayed(Duration(milliseconds: 100));

      await _audioHandler.playSong(
        songName: currentSongName ?? 'Unknown',
        username: currentUsername ?? 'Unknown Artist',
        imageUrl: currentImageUrl ?? '',
        musicFileUrl: currentMusicFileUrl!,
        songId: _currentSongId!,
        autoPlay: true,
      );

      debugPrint("Playback recovery attempted");
    } catch (e) {
      debugPrint("Error in recoverPlayback: $e");
    }
  }

  void _setupAudioPlayerListeners() {
    // Use _audioHandler.player consistently for all listeners
    _audioHandler.player.positionStream.listen((position) {
      _position = position;
      // Update notification position more frequently

      if (DateTime.now().difference(_lastUiUpdate).inMilliseconds > 200) {
        _lastUiUpdate = DateTime.now();
        notifyListeners();
      }
    });

    _audioHandler.player.durationStream.listen((duration) {
      if (duration != null) {
        _duration = duration;
        notifyListeners();
      }
    });

    _audioHandler.player.playerStateStream.listen((state) {
      final wasPlaying = isPlaying;
      isPlaying = state.playing;

      if (wasPlaying != isPlaying) {
        notifyListeners();
      }

      if (state.processingState == ProcessingState.completed) {
        debugPrint(
            "Song completed! Repeat mode: $_repeatMode, Auto-play: $_autoPlayEnabled, Preview mode: $_isPreviewMode");
        _position = _duration;
        notifyListeners();

        // Don't auto-play or repeat if we're in preview mode
        if (_isPreviewMode) {
          debugPrint("Song completed in preview mode - not auto-playing");
          _isPreviewMode = false; // Reset preview mode
          return;
        }

        if (_hasUserPlayedSong) {
          if (_repeatMode) {
            if (currentMusicFileUrl != null) {
              debugPrint("Repeating current song: $currentSongName");
              _audioHandler.player.seek(Duration.zero);
              _audioHandler.player.play();
            }
          } else if (_autoPlayEnabled) {
            debugPrint("Auto-playing next random song");
            playRandomSong();
          }
        }
      }
    });
  }

  Duration get position => _position;
  Duration get duration => _duration;
// Updated playSong method in MusicPlayerProvider


Future<void> playSong(
  String songName,
  String username,
  String imageUrl,
  String musicFileUrl, {
  String? providedLyrics,
  bool autoPlay = true,
  String? songId, // Make this nullable with default null
  bool isExclusiveDropPreview = false,
}) async {
  try {
    // Set flag that user has played a song
    _hasUserPlayedSong = true;

    // First, stop the current playback immediately to prevent overlapping audio
    if (isPlaying) {
      await _audioHandler.player.stop();
    }

    // Update state in provider BEFORE playing the new song
    currentSongName = songName;
    currentUsername = username;
    currentImageUrl = imageUrl;
    currentMusicFileUrl = musicFileUrl;
    _currentSongId = songId; // This can be null now
    
    // Set exclusive drop preview flags
    _isExclusiveDropPreview = isExclusiveDropPreview;
    _exclusiveDropSongId = isExclusiveDropPreview ? songId : null;

    // Set lyrics with the provided value or try to find it in available songs
    if (providedLyrics != null &&
        providedLyrics.trim().isNotEmpty &&
        providedLyrics.trim().toLowerCase() != 'coming soon') {
      lyrics = providedLyrics;
    } else {
      // Try to find lyrics in available songs if not provided directly
      final matchingSong = _availableSongs.firstWhere(
        (song) => song['musicFileUrl'] == musicFileUrl,
        orElse: () => {'lyrics': 'No lyrics available'},
      );
      final fetchedLyrics = matchingSong['lyrics'];
      if (fetchedLyrics != null &&
          fetchedLyrics.trim().isNotEmpty &&
          fetchedLyrics.trim().toLowerCase() != 'coming soon') {
        lyrics = fetchedLyrics;
      } else {
        lyrics = 'No lyrics available';
      }
    }

    debugPrint("Setting lyrics for song: ${lyrics?.substring(0, min(50, lyrics?.length ?? 0))}...");
    debugPrint("Playing song: $songName by $username");
    debugPrint("Music file URL: $musicFileUrl");
    debugPrint("Song ID: $songId");

    // Notify UI right away
    notifyListeners();

    // Use the handler to play the song
    await _audioHandler.playSong(
      songName: songName,
      username: username,
      imageUrl: imageUrl,
      musicFileUrl: musicFileUrl,
      songId: songId ?? '', // Always provide songId, use empty string if null
      autoPlay: autoPlay,
    );

    // Make sure to play if autoPlay is true
    if (autoPlay && !_audioHandler.player.playing) {
      await _audioHandler.player.play();
    }

    notifyListeners();
    debugPrint("Now playing: $songName by $username");
  } catch (e) {
    debugPrint("Error playing song: $e");
    // Print the stack trace to help debug
    debugPrint("Stack trace: ${StackTrace.current}");
  }
}

  Future<void> pauseSong() async {
    try {
      await _audioHandler.player.pause();
      notifyListeners();
    } catch (e) {
      debugPrint("Error pausing song: $e");
    }
  }

  Future<void> resumeSong() async {
    try {
      // Check if there's a valid music file URL to play
      if (currentMusicFileUrl == null || currentMusicFileUrl == "preview_ended") {
        debugPrint("Cannot resume song: no valid music file URL available");
        return;
      }
      
      await _audioHandler.player.play();
      notifyListeners();
    } catch (e) {
      debugPrint("Error resuming song: $e");
    }
  }

  Future<void> stopSong() async {
    try {
      Duration lastPosition = _position;
      await _audioHandler.player.stop();

      _position = lastPosition;
      notifyListeners();
    } catch (e) {
      debugPrint("Error stopping song: $e");
    }
  }

  Future<void> stopPreview() async {
    try {
      debugPrint("Stopping preview immediately");
      _isPreviewMode = false; // Reset preview mode first
      await _audioHandler.player.stop();
      _position = Duration.zero; // Reset position
      
      // Set a special placeholder URL to keep player visible but prevent replay
      currentMusicFileUrl = "preview_ended";
      _currentSongId = null;
      
      // Clear exclusive drop preview flag but keep the song ID for purchase functionality
      _isExclusiveDropPreview = false;
      // Don't clear _exclusiveDropSongId - keep it for purchase functionality
      
      notifyListeners();
    } catch (e) {
      debugPrint("Error stopping preview: $e");
    }
  }

  Future<void> seekTo(Duration position) async {
    try {
      print("Seeking to: ${position.inSeconds} seconds");
      await _audioHandler.player.seek(position);
      _position = position;
      notifyListeners();
      print("Seek complete. New position: ${_position.inSeconds} seconds");
    } catch (e) {
      print("Error seeking: $e");
    }
  }

  // Toggle between repeat mode and auto-play
  void togglePlaybackMode() {
    // If repeat mode is on, turn it off
    if (_repeatMode) {
      _repeatMode = false;
      _autoPlayEnabled = true; // Enable auto-play when repeat is turned off
    }
    // If auto-play is on, turn it off and enable repeat
    else if (_autoPlayEnabled) {
      _autoPlayEnabled = false;
      _repeatMode = true;
    }
    // If both are off, turn on auto-play
    else {
      _autoPlayEnabled = true;
      _repeatMode = false;
    }

    debugPrint(
        "Playback mode: repeat=$_repeatMode, autoPlay=$_autoPlayEnabled");
    notifyListeners();
  }

  void syncWithAudioHandler(AudioPlayerHandler handler) {
    // Listen to player position changes from the handler
    handler.playbackState.listen((state) {
      _position = state.position;
      _bufferedPosition = state.bufferedPosition;
      notifyListeners();
    });

    // Listen to duration changes from the handler
    handler.mediaItem.listen((item) {
      if (item?.duration != null) {
        _duration = item!.duration!;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }
}
