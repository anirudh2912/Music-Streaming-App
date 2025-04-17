import 'package:flutter/material.dart';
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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app_links/app_links.dart';
import 'package:websonix/services/stream_token_service.dart';
import 'package:websonix/components/music_player_bar.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_analytics/observer.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/services/notification_service.dart';
import 'package:audio_service/audio_service.dart';
import 'package:websonix/pages/jam/jam_centra.dart';
import 'package:websonix/pages/shared_profile_view.dart';
import 'package:websonix/providers/playlist_manager.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Custom token service
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => MusicPlayerProvider(audioHandler)),
        Provider.value(value: playlistManager),
      ],
      child: const MyApp(),
    ),
  );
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
  
  const MusicPlayerWrapper({Key? key, required this.child}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          child, // Your main screen content
          
          // Position the MusicPlayerBar at the bottom
          Positioned(
            left: 16,
            right: 16,
            bottom: 60,
            child: Consumer<MusicPlayerProvider>(
              builder: (context, musicPlayer, _) {
                // Only show the player bar if a song is set
                if (musicPlayer.currentSongName != null &&
                    musicPlayer.currentArtistName != null &&
                    musicPlayer.currentImageUrl != null &&
                    musicPlayer.currentMusicFileUrl != null) {
                  return MusicPlayerBar(
                    songName: musicPlayer.currentSongName!,
                    artistName: musicPlayer.currentArtistName!,
                    imageUrl: musicPlayer.currentImageUrl!,
                    musicFileUrl: musicPlayer.currentMusicFileUrl!,
                    audioPlayer: musicPlayer.audioPlayer,
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Handle deep links
void handleDeepLink(Uri uri) {
  // Prevent multiple simultaneous handling of the same link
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
    // Handle http/https links
    else if ((uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host == 'www.wbs.com') {
      if (uri.path.startsWith('/joinaudio')) {
        final roomId = uri.queryParameters['roomId'];
        if (roomId != null) {
          navigateToAudioRoom(roomId);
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
    // Reset flag after a delay to prevent issues with rapid clicks
    Future.delayed(Duration(milliseconds: 500), () {
      _isHandlingDeepLink = false;
    });
  }
}

// Navigate to audio room
void navigateToAudioRoom(String roomId) {
  // Check if user is logged in
  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    // User is logged in, navigate to audio room
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => AudioRoomScreen(initialRoomId: roomId),
      ),
    );
  } else {
    // User needs to log in first - will handle the deep link after login
    // Store the roomId for later use
    prefs.setString('pendingAudioRoomId', roomId);
    // Navigate to login (handled in _getInitialScreen)
  }
}

// Add this new function to navigate to blend profile
void navigateToBlendProfile(String username) {
  // Check if user is logged in
  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    // User is logged in, navigate to shared profile
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => SharedProfileView(username: username),
      ),
    );
  } else {
    // User needs to log in first
    prefs.setString('pendingBlendUsername', username);
    // Will navigate after login
  }
}

// Add a new function to navigate to user profile
void navigateToUserProfile(String username) {
  // Check if user is logged in
  final user = firebase_auth.FirebaseAuth.instance.currentUser;
  if (user != null) {
    // User is logged in, navigate to shared profile
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => SharedProfileView(username: username),
      ),
    );
  } else {
    // User needs to log in first
    prefs.setString('pendingProfileUsername', username);
    // Will navigate after login
  }
}

// Simplified preferences for storing pending deep link
// Improved preferences for storing pending deep links
class SimplePreferences {
  static String? _pendingAudioRoomId;
  static String? _pendingBlendUsername;
  static String? _pendingProfileUsername;

  String? getString(String key) {
    switch (key) {
      case 'pendingAudioRoomId':
        return _pendingAudioRoomId;
      case 'pendingBlendUsername':
        return _pendingBlendUsername;
      case 'pendingProfileUsername':
        return _pendingProfileUsername;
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
    }
  }

  // Check if any pending deep link exists
  bool hasAnyPendingDeepLink() {
    return _pendingAudioRoomId != null ||
        _pendingBlendUsername != null ||
        _pendingProfileUsername != null;
  }
}

final SimplePreferences prefs = SimplePreferences();

class MyApp extends StatelessWidget {
  static FirebaseAnalytics analytics = FirebaseAnalytics.instance;
  static FirebaseAnalyticsObserver observer =
      FirebaseAnalyticsObserver(analytics: analytics);
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: [observer],
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF140A20),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white),
          bodySmall: TextStyle(color: Colors.white),
        ),
        appBarTheme: const AppBarTheme(
          color: Color(0xff140a20),
          titleTextStyle: TextStyle(color: Colors.white),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Scaffold(
          body: Stack(
            children: [
              child ?? const SizedBox.shrink(),
              Consumer<MusicPlayerProvider>(
                builder: (context, musicPlayer, _) {
                  // Only show the player bar if a song is set and properly initialized
                  if (musicPlayer.currentSongName != null &&
                      musicPlayer.currentArtistName != null &&
                      musicPlayer.currentImageUrl != null &&
                      musicPlayer.currentMusicFileUrl != null) {
                    return Positioned(
                      left: 16,
                      right: 16,
                      bottom: 60,
                      child: MusicPlayerBar(
                        songName: musicPlayer.currentSongName!,
                        artistName: musicPlayer.currentArtistName!,
                        imageUrl: musicPlayer.currentImageUrl!,
                        musicFileUrl: musicPlayer.currentMusicFileUrl!,
                        audioPlayer: musicPlayer.audioPlayer,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        );
      },
      home: FutureBuilder<Widget>(
        future: _getInitialScreen(), // Call the async method here
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator()); // Show loading indicator
          } else if (snapshot.hasError) {
            return const Center(child: Text('Error loading screen'));
          } else {
            return snapshot.data!; // Return the widget from the future
          }
        },
      ),
    );
  }

  void handleDeepLinkForNonLoggedIn(Uri uri) {
    if (uri.scheme == 'websonix' && uri.host == 'joinaudio') {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        prefs.setString('pendingAudioRoomId', roomId);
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
      // Handle initial deep link for non-logged-in users by storing it
      final initialLink = await appLinks.getInitialLink();
      if (initialLink != null) {
        handleDeepLinkForNonLoggedIn(initialLink);
      }
      return SplashScreenForSignup();
    } else {
      await _authenticateWithStream(user);

      // Check for initial deep link
      final initialLink = await appLinks.getInitialLink();
      if (initialLink != null) {
        // Directly return the screen based on the deep link
        return _getScreenFromLink(initialLink);
      } else {
        // Check for pending deep links stored in preferences
        final pendingRoomId = prefs.getString('pendingAudioRoomId');
        if (pendingRoomId != null) {
          prefs.remove('pendingAudioRoomId');
          return AudioRoomScreen(initialRoomId: pendingRoomId);
        }
        final pendingBlendUsername = prefs.getString('pendingBlendUsername');
        if (pendingBlendUsername != null) {
          prefs.remove('pendingBlendUsername');
          return JoinBlendScreen(username: pendingBlendUsername);
        }
        final pendingProfileUsername =
            prefs.getString('pendingProfileUsername');
        if (pendingProfileUsername != null) {
          prefs.remove('pendingProfileUsername');
          return SharedProfileView(username: pendingProfileUsername);
        }
        // No pending or initial deep links, show splash screen
        return SplashScreenForUser();
      }
    }
  }

// Helper function to map URI to the corresponding screen
Widget _getScreenFromLink(Uri uri) {
  if (uri.scheme == 'websonix' && uri.host == 'joinaudio') {
    final roomId = uri.queryParameters['roomId'];
    return AudioRoomScreen(initialRoomId: roomId!); // Use '!' to assert non-null
  } else if (uri.scheme == 'websonix' && uri.host == 'joinblend') {
    final username = uri.queryParameters['username'];
    return JoinBlendScreen(username: username!); // Use '!' to assert non-null
  } else if (uri.scheme == 'websonix' && uri.host == 'profile') {
    final username = uri.queryParameters['username'];
    return SharedProfileView(username: username!); // Use '!' to assert non-null
  }
  // Add other cases as needed, default to home
  return TabsScreen();
}

  Future<void> _authenticateWithStream(firebase_auth.User user) async {
    String userId = user.uid;
    String userName = user.displayName ?? 'Test User';

    // Generate a valid custom JWT using your API secret.
    final customToken = StreamTokenService.generateStreamToken(
      userId: userId,
      apiKey: '4qn5ju5appyz',
      apiSecret:
          'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27',
    );

    // Initialize the Stream Video client using the custom token.
    final client = stream_video.StreamVideo(
      '4qn5ju5appyz', // Your API key.
      user: stream_video.User(
        info: stream_video.UserInfo(
          name: userName,
          id: userId,
          role: 'user',
        ),
      ),
      userToken: customToken,
    );

    print('Authenticated with Stream Video as user: $userName (ID: $userId)');
  }
}
