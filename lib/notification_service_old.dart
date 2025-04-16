import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class MusicNotificationService {
  Uint8List? _albumArtBytes;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer;
  bool _isInitialized = false;
  MediaItem? _currentMediaItem;
  Timer? _positionUpdateTimer;
  StreamSubscription? _playerStateSubscription;
  Duration? _lastPosition;

  MusicNotificationService(this._audioPlayer);

Future<void> initializeService() async {
  if (_isInitialized) return;

  // Make sure to create these drawable resources in your Android project
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('mipmap/ic_launcher');
  
  final DarwinInitializationSettings initializationSettingsDarwin =
      DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
    defaultPresentAlert: false,
    defaultPresentBadge: false,
    defaultPresentSound: false,
  );
  
  final InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
    iOS: initializationSettingsDarwin,
  );

  // Setup notification action handling
  await _flutterLocalNotificationsPlugin.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      _handleNotificationAction(response.actionId);
    },
  );

  // Create the notification channel with proper settings for persistent media notifications
  final AndroidNotificationChannel channel = AndroidNotificationChannel(
    'com.websonix.music',
    'WebSoniX Music Playback',
    description: 'Music playback controls',
    importance: Importance.high,
    playSound: false,
    enableLights: false,
    enableVibration: false,
    showBadge: false,
  );
  
  // Create the channel before showing notifications
  await _flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  try {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    
    // Listen to player state changes to update notification
    _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
      _updateNotificationState();
    });
    
    // Also listen to position changes to save last position
    _audioPlayer.positionStream.listen((position) {
      _lastPosition = position;
    });
    
    _isInitialized = true;
    debugPrint("MusicNotificationService initialized successfully");
  } catch (e) {
    debugPrint("Failed to initialize MusicNotificationService: $e");
  }
}

  void updatePosition(Duration position, Duration duration) {
    // Logic to update the notification with the current position and duration
    // This could involve updating a notification's progress bar, etc.
    debugPrint("Updating notification position: $position / $duration");
    // Implement the actual notification update logic here
  }

  void _handleNotificationAction(String? actionId) {
    debugPrint("Notification action received: $actionId");
    
    switch (actionId) {
      case 'play':
        _audioPlayer.play();
        break;
      case 'pause':
        _audioPlayer.pause();
        break;
      case 'previous':
        // Handle previous song
        break;
      case 'next':
        // Handle next song
        break;
      case 'stop':
        _audioPlayer.stop();
        cancelNotification();
        break;
    }
  }

  Future<void> showNotification({
    required String songName,
    String? artistName,
    String? imageUrl,
  }) async {
    if (!_isInitialized) {
      await initializeService();
    }

    Uint8List? albumArtBytes;
    if (imageUrl != null) {
      try {
        final response = await http.get(Uri.parse(imageUrl));
        if (response.statusCode == 200) {
          albumArtBytes = response.bodyBytes;
          _albumArtBytes = albumArtBytes;
        }
      } catch (e) {
        debugPrint("Failed to download album art: $e");
      }
    }

    _currentMediaItem = MediaItem(
      id: DateTime.now().toString(),
      title: songName,
      artist: artistName ?? '',
      artUri: imageUrl != null ? Uri.parse(imageUrl) : null,
    );

    _startPositionUpdateTimer();
    await _updateNotificationState();
  }

  void _startPositionUpdateTimer() {
    // Cancel existing timer if any
    _positionUpdateTimer?.cancel();

    // Update notification every second to reflect current position
    _positionUpdateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_audioPlayer.playing) {
        _updateNotificationState();
      }
    });
  }

  Future<void> _updateNotificationState() async {
    if (_currentMediaItem == null) return;

    final isPlaying = _audioPlayer.playing;
    final position = _audioPlayer.position;
    final duration = _audioPlayer.duration ?? Duration.zero;

    // Format position for display (mm:ss)
    final positionText = _formatDuration(position);
    final durationText = _formatDuration(duration);

    // Progress as percentage for Android progress indicator
    final progress = duration.inMilliseconds > 0 
        ? (position.inMilliseconds / duration.inMilliseconds * 100).clamp(0, 100).toInt()
        : 0;

    // Ensure these drawable resources exist in your Android project
    final androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'com.websonix.music',
      'WebSoniX Music Playback',
      channelDescription: 'Music playback controls',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      showWhen: false,
      playSound: false,
      showProgress: true,
      maxProgress: 100,
      progress: progress,
      subText: '$positionText / $durationText',
      icon: 'mipmap/ic_launcher',
      largeIcon: _albumArtBytes != null
          ? ByteArrayAndroidBitmap(_albumArtBytes!)
          : null,
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction('previous', 'Previous', 
          icon: DrawableResourceAndroidBitmap('@drawable/ic_previous')),
        if (isPlaying)
          const AndroidNotificationAction('pause', 'Pause', 
            icon: DrawableResourceAndroidBitmap('@drawable/ic_pause'))
        else
          const AndroidNotificationAction('play', 'Play', 
            icon: DrawableResourceAndroidBitmap('@drawable/ic_play')),
        const AndroidNotificationAction('next', 'Next', 
          icon: DrawableResourceAndroidBitmap('@drawable/ic_next')),
      ],
      color: const Color(0xFF5E35B1),
      colorized: true,
    );

    final platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _flutterLocalNotificationsPlugin.show(
      0,
      _currentMediaItem!.title,
      _currentMediaItem!.artist ?? '',
      platformChannelSpecifics,
      payload: 'item id ${_currentMediaItem!.id}',
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  Future<void> cancelNotification() async {
    await _flutterLocalNotificationsPlugin.cancel(0);
    _positionUpdateTimer?.cancel();
  }

  Duration? getStoredPosition() {
    return _lastPosition;
  }

  void dispose() {
    _positionUpdateTimer?.cancel();
    _playerStateSubscription?.cancel();
  }
}

class MediaItem {
  final String id;
  final String title;
  final String? artist;
  final Uri? artUri;

  MediaItem({
    required this.id,
    required this.title,
    this.artist,
    this.artUri,
  });
}