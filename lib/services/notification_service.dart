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
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() {
    if (_player.hasNext) {
      return _player.seekToNext();
    }
    return Future.value();
  }

  @override
  Future<void> skipToPrevious() {
    if (_player.hasPrevious) {
      return _player.seekToPrevious();
    }
    return Future.value();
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
      // Create a media item for the song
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
      
      // Clear existing playlist and add new song
      await _playlist.clear();
      await _playlist.add(AudioSource.uri(Uri.parse(musicFileUrl), tag: item));
      
      // Update system UI with media info
      mediaItem.add(item);
      
      if (autoPlay) {
        await _player.play();
      }
    } catch (e) {
      debugPrint("Error playing song: $e");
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
}