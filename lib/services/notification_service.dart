import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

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
    _listenToSequenceState();

    // Set up command handlers for notifications
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        MediaControl.pause,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.idle,
    ));
  }

  Future<void> _loadEmptyPlaylist() async {
    try {
      await _player.setAudioSource(_playlist);
    } catch (e) {
      debugPrint("Error loading playlist: $e");
    }
  }

  // Audio source sequence state changes
  void _listenToSequenceState() {
    _player.sequenceStateStream.listen((sequenceState) {
      if (sequenceState == null) return;

      final sequence = sequenceState.effectiveSequence;
      if (sequence.isEmpty) return;

      final items = sequence.map((source) => source.tag as MediaItem).toList();
      queue.add(items);
    });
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
      // Make sure we update the position more frequently to keep OS controls in sync
      playbackState.add(oldState.copyWith(
        updatePosition: position,
        // Also add the buffered position to ensure smooth progress display
        bufferedPosition: _player.bufferedPosition,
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
      if (totalDuration != null) {
        debugPrint("Duration received: $totalDuration");
        final oldState = mediaItem.value;
        if (oldState != null) {
          mediaItem.add(oldState.copyWith(
            duration: totalDuration,
          ));
          debugPrint("Updated MediaItem with duration: $totalDuration");
        }
      }
    });
  }

  void _listenToChangesInSong() {
    _player.currentIndexStream.listen((index) {
      if (index != null && _player.sequenceState != null) {
        final sequence = _player.sequenceState!.effectiveSequence;
        if (sequence.isEmpty) return;

        final currentItem = sequence[index].tag as MediaItem;
        mediaItem.add(currentItem);
      }
    });
  }

  // Holds the current queue of songs
  final List<MediaItem> _currentMediaItems = [];

  // Override play control
  @override
  Future<void> play() async {
    print("Play command received from notification");
    try {
      if (_player.processingState == ProcessingState.idle &&
          _currentMediaItems.isNotEmpty &&
          _currentMediaItems.first.extras?.containsKey('url') == true) {
        // If player is idle but we have a media item, try to set it up again
        final url = _currentMediaItems.first.extras!['url'] as String;
        await _player.setUrl(url);
        await Future.delayed(Duration(milliseconds: 50));
      }

      await _player.play();
    } catch (e) {
      print("Error in play method: $e");
    }
  }

  @override
  Future<void> pause() async {
    print("Pause command received from notification");
    return _player.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    debugPrint("Seek requested from OS controls to position: $position");
    try {
      await _player.seek(position);
      // Update the UI immediately after seeking
      final oldState = playbackState.value;
      playbackState.add(oldState.copyWith(
        updatePosition: position,
      ));
      return;
    } catch (e) {
      debugPrint("Error in seek method: $e");
      return;
    }
  }

  @override
  Future<void> skipToNext() async {
    print("Skip next command received from notification");
    try {
      // If we have a next track in the queue, go to it
      if (_player.hasNext) {
        await _player.seekToNext();
        await _player.play();
      } else {
        // Otherwise play a random song using callback
        await stop(); // Stop current playback

        // Use a short delay to ensure the audio system has time to reset
        await Future.delayed(Duration(milliseconds: 50));

        // Call the callback to play the next random song
        if (_onSkipNextCallback != null) {
          _onSkipNextCallback!();
        }
      }
    } catch (e) {
      print("Error in skipToNext: $e");
    }
  }

  @override
  Future<void> skipToPrevious() async {
    print("Skip previous command received from notification");
    try {
      // If we're more than 3 seconds into the song, go to beginning instead
      if (_player.position.inSeconds > 3) {
        await _player.seek(Duration.zero);
        await _player.play();
      } else if (_player.hasPrevious) {
        // If we have a previous track, go to it
        await _player.seekToPrevious();
        await _player.play();
      } else {
        // Otherwise call the callback (which could load a previous song)
        if (_onSkipPreviousCallback != null) {
          _onSkipPreviousCallback!();
        }
      }
    } catch (e) {
      print("Error in skipToPrevious: $e");
    }
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    return super.stop();
  }

  @override
  Future<void> addQueueItem(MediaItem mediaItem) async {
    final audioSource = AudioSource.uri(
      Uri.parse(mediaItem.extras?['url'] ?? ''),
      tag: mediaItem,
    );
    await _playlist.add(audioSource);

    final newQueue = List<MediaItem>.from(queue.value ?? []);
    newQueue.add(mediaItem);
    queue.add(newQueue);
  }

  @override
  Future<void> removeQueueItem(MediaItem mediaItem) async {
    final index = queue.value?.indexOf(mediaItem) ?? -1;
    if (index != -1) {
      await _playlist.removeAt(index);

      final newQueue = List<MediaItem>.from(queue.value ?? []);
      newQueue.removeAt(index);
      queue.add(newQueue);
    }
  }

  @override
  Future<void> playMediaItem(MediaItem mediaItem) async {
    final index = queue.value?.indexOf(mediaItem) ?? -1;
    if (index != -1) {
      await _player.seek(Duration.zero, index: index);
      await _player.play();
    }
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
      // First force stop the current playback
      await _player.stop();

      // Create a media item for the song (initially with zero duration)
      MediaItem item = MediaItem(
        id: songId,
        title: songName,
        artist: artistName,
        album: 'WebSoniX',
        artUri: Uri.parse(imageUrl),
        extras: {'url': musicFileUrl},
        duration: Duration.zero,
      );

      // Update the queue
      _currentMediaItems.clear();
      _currentMediaItems.add(item);
      queue.add(_currentMediaItems);

      // Clear the playlist
      await _playlist.clear();

      // Add debugging to trace the URL
      debugPrint("Setting audio URL to: $musicFileUrl");

      // Create a new audio source with the URL
      final audioSource = AudioSource.uri(Uri.parse(musicFileUrl), tag: item);

      // Set the audio source
      await _player.setAudioSource(audioSource);

      // Wait for the player to be ready and get the duration
      await _player.processingStateStream.firstWhere((state) =>
          state == ProcessingState.ready || state == ProcessingState.completed);
      final duration = _player.duration ?? Duration.zero;
      debugPrint("Loaded duration: $duration");

      // Update the MediaItem with the correct duration
      item = item.copyWith(duration: duration);
      mediaItem.add(item);

      if (autoPlay) {
        // Ensure the player is ready before playing
        await _player.play();
        debugPrint("Playing now: $songName");
      }
    } catch (e) {
      debugPrint("Error playing song: $e");
      debugPrint("Error details: ${e.toString()}");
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
        extras: {'url': musicFileUrl},
        duration: Duration.zero,
      );

      _currentMediaItems.add(item);
      await _playlist.add(AudioSource.uri(Uri.parse(musicFileUrl), tag: item));

      // Notify system of queue changes
      queue.add(_currentMediaItems);
    } catch (e) {
      debugPrint("Error adding song to queue: $e");
    }
  }

  // Cleanup resources
  @override
  Future<void> dispose() async {
    await _player.dispose();
  }

  // Add a callback field for skip next
  Function? _onSkipNextCallback;

  // Method to set the callback
  void setSkipNextCallback(Function callback) {
    _onSkipNextCallback = callback;
  }

  // Add a callback for skip previous too
  Function? _onSkipPreviousCallback;

  // Method to set the callback
  void setSkipPreviousCallback(Function callback) {
    _onSkipPreviousCallback = callback;
  }

  // Add this method to handle system media button events
  @override
  Future<void> onTaskRemoved() async {
    // Make sure playback stops when the app is removed from recent tasks
    await stop();
    return super.onTaskRemoved();
  }
}
