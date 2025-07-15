import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:just_audio/just_audio.dart';
import 'package:websonix/services/stream_token_service.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class MusicBotService {
  final String roomId;
  final String songUrl;

  late stream_video.Call botCall;
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription? _playerStateSubscription;
  StreamSubscription<dynamic>? _botControlSubscription;
  Timer? _updateTimer;

  bool _isInitialized = false;
  bool _isDisposed = false;

  // Static map to track active instances by roomId.
  static final Map<String, MusicBotService> _activeInstances = {};

  MusicBotService({
    required this.roomId,
    required this.songUrl,
  });

  // Factory method to get or create an instance.
  static Future<MusicBotService> getInstance({
    required String roomId,
    required String songUrl,
  }) async {
    if (_activeInstances.containsKey(roomId)) {
      await _activeInstances[roomId]!.dispose();
      _activeInstances.remove(roomId);
    }
    final instance = MusicBotService(roomId: roomId, songUrl: songUrl);
    _activeInstances[roomId] = instance;
    return instance;
  }

  // Initialize and connect the bot to the room.
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    if (_isDisposed) return false;

    try {
      debugPrint('Initializing music bot for room $roomId with song: $songUrl');

      // 1. Configure the audio player.
      try {
        await _audioPlayer.setUrl(
          songUrl,
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
          },
        );
        final duration = await _audioPlayer.load();
        debugPrint(
            'Successfully loaded audio with duration: ${duration?.inMilliseconds ?? 0}ms');

        // Update Firestore with song info early.
        final cosmos = CosmosRestService();
        await cosmos.updateOne(
          'audio_rooms',
          roomId,
          {
            r'$set': {'songDuration': duration?.inMilliseconds ?? 225000}
          },
        );
      } catch (audioError) {
        debugPrint('Error loading audio from URL: $audioError');
        // Continue anyway – we’ll attempt to join the call.
      }

      // 2. Reset the existing StreamVideo instance so we can reinitialize for the bot.
      // WARNING: This resets the singleton and will disconnect any previous user!
      await stream_video.StreamVideo.reset();

      // 3. Generate a unique bot user ID and token.
      final botUserId =
          'music_bot_${roomId}_${DateTime.now().millisecondsSinceEpoch}';
      const apiKey = '4qn5ju5appyz';
      const apiSecret =
          'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27';
      final customToken = StreamTokenService.generateStreamToken(
        userId: botUserId,
        apiKey: apiKey,
        apiSecret: apiSecret,
      );

      // 4. Initialize a new StreamVideo instance with the bot's credentials.
      final botClient = stream_video.StreamVideo(
        apiKey,
        user: stream_video.User(
          info: stream_video.UserInfo(
            name: 'Music Bot',
            id: botUserId,
            role: 'bot',
            image: 'https://example.com/music_bot_avatar.png',
          ),
        ),
        userToken: customToken,
      );

      // 5. Create a call for the bot with the room ID.
      botCall = botClient.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomId,
      );
      debugPrint('Bot call created for room $roomId');

      // 6. Request necessary call permissions.
      final capabilities = [
        stream_video.CallPermission.sendAudio,
      ];
      try {
        await botCall.requestPermissions(capabilities);
        debugPrint('Bot permissions requested successfully');
      } catch (permissionError) {
        debugPrint('Error requesting bot permissions: $permissionError');
      }

      // 7. Set call options (disable camera, enable microphone).
      botCall.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.enabled(),
        screenShare: stream_video.TrackOption.disabled(),
      );

      // 8. Attempt to join the call.
      debugPrint('Bot attempting to join room: $roomId');
      final result = await botCall.join();
      if (!result.isSuccess) {
        debugPrint('Bot failed to join room: ${result.toString()}');
        return false;
      }
      debugPrint('Bot successfully joined room $roomId');

      // 9. Set up listeners for call events and audio state.
      _setupListeners();

      // 10. Start audio playback after a short delay.
      await Future.delayed(Duration(milliseconds: 500));
      await _audioPlayer.play();
      debugPrint('Audio playback started');

      _isInitialized = true;
      return true;
    } catch (e) {
      debugPrint('Error initializing music bot: $e');
      return false;
    }
  }

  // Set up listeners for call events and audio state changes.
  void _setupListeners() {
    _botControlSubscription = botCall.callEvents.listen((event) {
      if (_isDisposed) return;
      if (event is stream_video.StreamCallCustomEvent &&
          event.eventType == 'botControl') {
        final data = event.custom;
        if (data == null || data is! Map<String, dynamic>) return;
        final command = data['command'] as String?;
        if (command == null) return;
        _handleCommand(command, data);
      }
    });

    _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
      if (_isDisposed) return;
      if (state.processingState == ProcessingState.completed) {
        // When the song ends, restart playback.
        _audioPlayer.seek(Duration.zero);
        _audioPlayer.play();
      }
    });

    _updateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _broadcastPositionUpdate();
    });
  }

  // Handle incoming commands (play, pause, seek, stop).
  void _handleCommand(String command, Map<String, dynamic> data) async {
    switch (command) {
      case 'play':
        await _audioPlayer.play();
        break;
      case 'pause':
        await _audioPlayer.pause();
        break;
      case 'seek':
        final position = data['position'] as int?;
        if (position != null) {
          await _audioPlayer.seek(Duration(milliseconds: position));
        }
        break;
      case 'stop':
        await dispose();
        break;
    }
    _broadcastPositionUpdate();
  }

  // Broadcast current playback state to all participants.
  void _broadcastPositionUpdate() {
    if (_isDisposed ||
        botCall.state.value.status != stream_video.CallStatus.joined()) return;
    try {
      final position = _audioPlayer.position.inMilliseconds;
      final duration = _audioPlayer.duration?.inMilliseconds ?? 225000;
      final isPlaying = _audioPlayer.playing;
      final updateData = <String, Object>{
        'position': position,
        'duration': duration,
        'isPlaying': isPlaying,
      };
      botCall.sendCustomEvent(
        eventType: "songUpdate",
        custom: updateData,
      );
    } catch (e) {
      debugPrint('Error sending position update: $e');
    }
  }

  // Clean up resources.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;

    _updateTimer?.cancel();
    await _playerStateSubscription?.cancel();
    await _botControlSubscription?.cancel();

    await _audioPlayer.stop();
    await _audioPlayer.dispose();

    try {
      debugPrint('Attempting to leave call for room $roomId...');
      if (botCall.state.value.status != stream_video.CallStatus.idle()) {
        await botCall.leave();
        debugPrint('Bot successfully left the call.');
      } else {
        debugPrint('Bot was not in a joined state, no need to leave.');
      }
    } catch (e) {
      debugPrint('Error leaving call: $e');
    }

    if (_activeInstances[roomId] == this) {
      _activeInstances.remove(roomId);
    }
    debugPrint('Music bot disposed for room $roomId');
  }
}
