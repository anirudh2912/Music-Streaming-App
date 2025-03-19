import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:websonix/pages/splash_screen/splash_screen_for_signup.dart';
import 'package:websonix/pages/splash_screen/splash_screen_for_user.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart';
import 'providers/music_player_provider.dart';
import 'pages/login/signup.dart';
import 'pages/homepage.dart';
import 'pages/tabs2.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app_links/app_links.dart';
import 'package:websonix/services/stream_token_service.dart';
import 'package:websonix/components/music_player_bar.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
// Custom token service
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => MusicPlayerProvider(),
      child: const MyApp(),
    ),
  );

  // Listen for incoming links (if needed)
  final appLinks = AppLinks();
  appLinks.uriLinkStream.listen((Uri? uri) {
    // Handle deep links here if necessary.
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'WebSoniX',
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
                  // Debugging: Print to check how many times this is called
                  print("MusicPlayerProvider rebuild called");
                  if (musicPlayer.currentSongName != null) {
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

  Future<Widget> _getInitialScreen() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;

    if (user == null) {
      // User is not logged in, show signup screen
      return const SplashScreenForSignup();
    } else {
      // User is logged in, authenticate with Stream Video
      await _authenticateWithStream(user);
      // Navigate to Tabs2 after login
      return SplashScreenForUser(); // Pass the user's email to Tabs2
    }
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
