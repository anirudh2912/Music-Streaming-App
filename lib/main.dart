import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:just_audio/just_audio.dart';
import 'package:websonix/firebase_options.dart';
import 'package:websonix/pages/login/signup.dart';
import 'package:websonix/pages/splash_screen/splash_screen_for_signup.dart';
import 'package:websonix/pages/splash_screen/splash_screen_for_user.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:provider/provider.dart';

import 'package:app_links/app_links.dart';
import 'package:websonix/services/stream_token_service.dart';
import 'package:websonix/components/music_player_bar.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_analytics/observer.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/services/notification_service.dart';
import 'package:websonix/join_audio_room_loading.dart';
import 'package:audio_service/audio_service.dart';
import 'package:websonix/pages/jam/jam_centra.dart';
import 'package:websonix/pages/shared_profile_view.dart';
import 'package:websonix/providers/playlist_manager.dart';
import 'package:websonix/pages/playlist_detail.dart';
import 'package:websonix/globals.dart';
import 'package:websonix/providers/user_provider.dart';
import 'package:websonix/providers/nft_provider.dart';
import 'package:websonix/providers/playlist_provider.dart';
import 'package:websonix/providers/liked_songs_provider.dart';
import 'package:websonix/providers/artist_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/cosmos_rest_service.dart';

// Global online status service
class OnlineStatusService {
  static final OnlineStatusService _instance = OnlineStatusService._internal();
  factory OnlineStatusService() => _instance;
  OnlineStatusService._internal();

  String? _currentUserId;
  Timer? _heartbeatTimer;

  void initialize() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user != null) {
      _currentUserId = user.uid;
      _setOnlineStatus(true);
      _startHeartbeat();
    }

    // Listen for auth state changes
    firebase_auth.FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _currentUserId = user.uid;
        _setOnlineStatus(true);
        _startHeartbeat();
      } else {
        _setOnlineStatus(false);
        _stopHeartbeat();
        _currentUserId = null;
      }
    });
  }

  void _setOnlineStatus(bool isOnline) async {
    if (_currentUserId == null) return;

    try {
      final cosmos = CosmosRestService();
      await cosmos.updateOne('users', _currentUserId!, {
        'lastLogin': DateTime.now().toIso8601String(),
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$_currentUserId"]'
      });
    } catch (e) {
      print('Error setting online status: $e');
    }
  }

  void _startHeartbeat() {
    _stopHeartbeat(); // Stop any existing timer
    _heartbeatTimer = Timer.periodic(Duration(seconds: 30), (timer) {
      _setOnlineStatus(true);
    });
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  void dispose() {
    _setOnlineStatus(false);
    _stopHeartbeat();
  }
}

// Global AppLinks instance for deep link handling
final AppLinks appLinks = AppLinks();
bool _isHandlingDeepLink = false;

// Setup deep link handling
void setupDeepLinkHandling() {
  // Listen for links while app is already running
  appLinks.uriLinkStream.listen((Uri? uri) {
    if (uri != null) {
      handleDeepLink(uri);
    }
  });

  // Handle initial link (app opened from link)
  appLinks.getInitialLink().then((Uri? initialLink) {
    if (initialLink != null) {
      handleDeepLink(initialLink);
    }
  });
}

class MusicPlayerWrapper extends StatelessWidget {
  final Widget child;

  const MusicPlayerWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          child, // Your main screen content
        ],
      ),
    );
  }
}

void navigateToAudioRoomView(String roomId) {
  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => JoinAudioRoomLoadingScreen(roomId: roomId),
      ),
    );
  } else {
    prefs.setString('pendingAudioRoomIdForView', roomId);
  }
}

// Handle deep links
void handleDeepLink(Uri uri) {
  if (_isHandlingDeepLink) return;
  _isHandlingDeepLink = true;

  try {
    // Handle 'websonix://joinaudio' scheme
    if (uri.scheme == 'websonix' && uri.host == 'joinaudio') {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        navigateToAudioRoom(roomId);
      }
    }
    // Handle 'websonix://antakshari' scheme
    else if (uri.scheme == 'websonix' && uri.host == 'antakshari') {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        navigateToAudioRoomView(roomId);
      }
    }
    // Handle 'websonix://joinblend' scheme
    else if (uri.scheme == 'websonix' && uri.host == 'joinblend') {
      final username = uri.queryParameters['username'];
      if (username != null) {
        navigateToBlendProfile(username);
      }
    }
    // Handle 'websonix://profile' scheme
    else if (uri.scheme == 'websonix' && uri.host == 'profile') {
      final username = uri.queryParameters['username'];
      if (username != null) {
        navigateToUserProfile(username);
      }
    }
    // Handle 'websonix://playlist' scheme
    else if (uri.scheme == 'websonix' && uri.host == 'playlist') {
      final playlistId = uri.queryParameters['playlistId'];
      if (playlistId != null) {
        navigateToPlaylist(playlistId);
      }
    }
    // Handle http/https links
    else if ((uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host == 'websonix.world') {
      if (uri.path.startsWith('/joinaudio')) {
        final roomId = uri.queryParameters['roomId'];
        if (roomId != null) {
          navigateToAudioRoom(roomId);
        }
      } else if (uri.path.startsWith('/antakshari')) {
        final roomId = uri.queryParameters['roomId'];
        if (roomId != null) {
          navigateToAudioRoomView(roomId);
        }
      } else if (uri.path.startsWith('/joinblend')) {
        final username = uri.queryParameters['username'];
        if (username != null) {
          navigateToBlendProfile(username);
        }
      } else if (uri.path.startsWith('/profile')) {
        final username = uri.queryParameters['username'];
        if (username != null) {
          navigateToUserProfile(username);
        }
      }
    }
  } finally {
    Future.delayed(Duration(milliseconds: 500), () {
      _isHandlingDeepLink = false;
    });
  }
}

// Navigate to audio room
void navigateToAudioRoom(String roomId) {
  print("Navigating to audio room with ID: $roomId");
  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    navigatorKey.currentState?.pushReplacement(
      MaterialPageRoute(
        builder: (context) => AudioRoomScreen(initialRoomId: roomId),
      ),
    );
  } else {
    prefs.setString('pendingAudioRoomId', roomId);
  }
}

// Add this new function to navigate to blend profile
void navigateToBlendProfile(String username) {
  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    navigatorKey.currentState?.pushReplacement(
      MaterialPageRoute(
        builder: (context) => SharedProfileView(username: username),
      ),
    );
  } else {
    prefs.setString('pendingBlendUsername', username);
  }
}

// Add a new function to navigate to user profile
void navigateToUserProfile(String username) {
  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    navigatorKey.currentState?.pushReplacement(
      MaterialPageRoute(
        builder: (context) => SharedProfileView(username: username),
      ),
    );
  } else {
    prefs.setString('pendingProfileUsername', username);
  }
}

void navigateToPlaylist(String playlistId) {
  navigatorKey.currentState?.push(
    MaterialPageRoute(
      builder: (context) => PlaylistDetail(playlistId: playlistId),
    ),
  );
}

// Simplified preferences for storing pending deep link
// Improved preferences for storing pending deep links
class SimplePreferences {
  static String? _pendingAudioRoomId;
  static String? _pendingBlendUsername;
  static String? _pendingProfileUsername;
  static String? _pendingAudioRoomIdForView; // New field for joinaudioroom

  String? getString(String key) {
    switch (key) {
      case 'pendingAudioRoomId':
        return _pendingAudioRoomId;
      case 'pendingBlendUsername':
        return _pendingBlendUsername;
      case 'pendingProfileUsername':
        return _pendingProfileUsername;
      case 'pendingAudioRoomIdForView':
        return _pendingAudioRoomIdForView;
      default:
        return null;
    }
  }

  void setString(String key, String value) {
    switch (key) {
      case 'pendingAudioRoomId':
        _pendingAudioRoomId = value;
        break;
      case 'pendingBlendUsername':
        _pendingBlendUsername = value;
        break;
      case 'pendingProfileUsername':
        _pendingProfileUsername = value;
        break;
      case 'pendingAudioRoomIdForView':
        _pendingAudioRoomIdForView = value;
        break;
    }
  }

  void remove(String key) {
    switch (key) {
      case 'pendingAudioRoomId':
        _pendingAudioRoomId = null;
        break;
      case 'pendingBlendUsername':
        _pendingBlendUsername = null;
        break;
      case 'pendingProfileUsername':
        _pendingProfileUsername = null;
        break;
      case 'pendingAudioRoomIdForView':
        _pendingAudioRoomIdForView = null;
        break;
    }
  }

  bool hasAnyPendingDeepLink() {
    return _pendingAudioRoomId != null ||
        _pendingBlendUsername != null ||
        _pendingProfileUsername != null ||
        _pendingAudioRoomIdForView != null;
  }
}

final SimplePreferences prefs = SimplePreferences();

class MyApp extends StatefulWidget {
  static FirebaseAnalytics analytics = FirebaseAnalytics.instance;
  static FirebaseAnalyticsObserver observer = FirebaseAnalyticsObserver(
    analytics: analytics,
  );
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // setUserOnlineStatusInPreferences(true); // Removed Firestore call
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      // setUserOnlineStatusInPreferences(false); // Removed Firestore call
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: [MyApp.observer],
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF3A1100),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white),
          bodySmall: TextStyle(color: Colors.white),
        ),
        appBarTheme: const AppBarTheme(
          color: Color(0xFF3A1100),
          titleTextStyle: TextStyle(color: Colors.white),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFFEC8136)),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Scaffold(
          body: Stack(children: [child ?? const SizedBox.shrink()]),
        );
      },
      home: FutureBuilder<Widget>(
        future: _getInitialScreen(), // Call the async method here
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            ); // Show loading indicator
          } else if (snapshot.hasError) {
            return const Center(child: Text('Error loading screen'));
          } else {
            return snapshot.data!;
          }
        },
      ),
      // Add onGenerateRoute to handle dynamic routes
    );
  }

  void handleDeepLinkForNonLoggedIn(Uri uri) {
    if (uri.scheme == 'websonix' && uri.host == 'joinaudio') {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        prefs.setString('pendingAudioRoomId', roomId);
      }
    } else if (uri.scheme == 'websonix' && uri.host == 'antakshari') {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        prefs.setString('pendingAudioRoomIdForView', roomId);
      }
    } else if (uri.scheme == 'websonix' && uri.host == 'joinblend') {
      final username = uri.queryParameters['username'];
      if (username != null) {
        prefs.setString('pendingBlendUsername', username);
      }
    } else if (uri.scheme == 'websonix' && uri.host == 'profile') {
      final username = uri.queryParameters['username'];
      if (username != null) {
        prefs.setString('pendingProfileUsername', username);
      }
    }
  }

  Future<Widget> _getInitialScreen() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;

    if (user == null) {
      final initialLink = await appLinks.getInitialLink();
      if (initialLink != null) {
        handleDeepLinkForNonLoggedIn(initialLink);
      }
      return SplashScreenForSignup();
    } else {
      await _authenticateWithStream(user);

      final initialLink = await appLinks.getInitialLink();
      if (initialLink != null) {
        return _getScreenFromLink(initialLink);
      } else {
        final pendingRoomId = prefs.getString('pendingAudioRoomId');
        if (pendingRoomId != null) {
          prefs.remove('pendingAudioRoomId');
          return AudioRoomScreen(initialRoomId: pendingRoomId);
        }
        final pendingRoomIdForView = prefs.getString(
          'pendingAudioRoomIdForView',
        );
        if (pendingRoomIdForView != null) {
          prefs.remove('pendingAudioRoomIdForView');
          return JoinAudioRoomLoadingScreen(roomId: pendingRoomIdForView);
        }
        final pendingBlendUsername = prefs.getString('pendingBlendUsername');
        if (pendingBlendUsername != null) {
          prefs.remove('pendingBlendUsername');
          return JoinBlendScreen(username: pendingBlendUsername);
        }
        final pendingProfileUsername = prefs.getString(
          'pendingProfileUsername',
        );
        if (pendingProfileUsername != null) {
          prefs.remove('pendingProfileUsername');
          return SharedProfileView(username: pendingProfileUsername);
        }
        return SplashScreenForUser();
      }
    }
  }

  // Helper function to map URI to the corresponding screen
  Widget _getScreenFromLink(Uri uri) {
    if (uri.scheme == 'websonix' && uri.host == 'joinaudio') {
      final roomId = uri.queryParameters['roomId'];
      return AudioRoomScreen(initialRoomId: roomId!);
    } else if (uri.scheme == 'websonix' && uri.host == 'antakshari') {
      final roomId = uri.queryParameters['roomId'];
      return JoinAudioRoomLoadingScreen(roomId: roomId!);
    } else if (uri.scheme == 'websonix' && uri.host == 'joinblend') {
      final username = uri.queryParameters['username'];
      return JoinBlendScreen(username: username!);
    } else if (uri.scheme == 'websonix' && uri.host == 'profile') {
      final username = uri.queryParameters['username'];
      return SharedProfileView(username: username!);
    }
    return TabsScreen();
  }

  Future<void> _authenticateWithStream(
    firebase_auth.User user, {
    String role = 'host',
  }) async {
    String userId = user.uid;
    String userName = user.displayName ?? 'Test User';

    // Generate a valid custom JWT
    final customToken = StreamTokenService.generateStreamToken(
      userId: userId,
      apiKey: '4qn5ju5appyz',
      apiSecret:
          'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27',
      role: role,
    );

    // Initialize Stream Video client using constructor
    try {
      final client = stream_video.StreamVideo(
        '4qn5ju5appyz',
        user: stream_video.User(
          info: stream_video.UserInfo(name: userName, id: userId, role: role),
        ),
        userToken: customToken,
      );
      print(
        'Initialized Stream Video as user: $userName (ID: $userId, Role: $role)',
      );
    } catch (e) {
      print('Error initializing Stream Video: $e');
      rethrow; // Rethrow to handle in _getInitialScreen if needed
    }
  }

  // New method to refresh token with a specific role
  Future<void> refreshStreamToken(
    String userId,
    String userName,
    String role,
  ) async {
    final customToken = StreamTokenService.generateStreamToken(
      userId: userId,
      apiKey: '4qn5ju5appyz',
      apiSecret:
          'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27',
      role: role,
    );

    final client = stream_video.StreamVideo.instance;
    // Disconnect and reinitialize to apply new token
    await client.disconnect();
    stream_video.StreamVideo(
      '4qn5ju5appyz',
      user: stream_video.User(
        info: stream_video.UserInfo(name: userName, id: userId, role: role),
      ),
      userToken: customToken,
    );
    print(
      'Refreshed Stream Video token for user: $userName (ID: $userId, Role: $role)',
    );
  }
}

// Custom token service
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();
  print(
      'COSMOSDB_BASE_URL:  [32m${dotenv.env['COSMOSDB_BASE_URL']} [0m'); // Debug print
  await Firebase.initializeApp(
    name: "WebSoniX-ji",
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final audioHandler = await AudioService.init(
    builder: () => AudioPlayerHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.yourcompany.websonix.audio',
      androidNotificationChannelName: 'WebSoniX Music',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  final playlistManager = PlaylistManager();

  // Initialize deep link handling early
  setupDeepLinkHandling();

  // Initialize online status service
  OnlineStatusService().initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => MusicPlayerProvider(audioHandler),
        ),
        Provider.value(value: playlistManager),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => NftProvider()),
        ChangeNotifierProvider(create: (_) => PlaylistProvider()),
        ChangeNotifierProvider(create: (_) => LikedSongsProvider()),
        ChangeNotifierProvider(create: (_) => ArtistProvider()),
      ],
      child: const MyApp(),
    ),
  );
}
