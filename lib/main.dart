import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
// import 'package:websonix/pages/becomesuperfan.dart';
import 'package:websonix/pages/login/signup.dart';
// import 'package:websonix/pages/login/superlistner.dart';
// import 'package:websonix/pages/reward.dart';
// import 'package:websonix/pages/superListenerScreen.dart';
// import 'package:websonix/pages/superartist.dart';
// import 'package:websonix/pages/superfan.dart';
import 'pages/homepage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'pages/tabs2.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'package:app_links/app_links.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:provider/provider.dart';
import 'providers/music_player_provider.dart';
import 'components/music_player_bar.dart';
import 'pages/tabs2.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    name: "Websonix",
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => MusicPlayerProvider(),
      child: const MyApp(),
    ),
  );

  // Listen for incoming links
  final appLinks = AppLinks();
  appLinks.uriLinkStream.listen((Uri? uri) {
    if (uri != null && uri.pathSegments.contains('joinblend')) {
      String? username = uri.queryParameters['username'];
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (context) => JoinBlendScreen(username: username),
        ),
      );
    }
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'WebSoniX',
      theme: ThemeData(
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
        scaffoldBackgroundColor: const Color(0xFF140A20),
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
      home: const TabsScreen(),
      // home: MusicApp(),
    );
  }
}

// Navigator.push(context, MaterialPageRoute(builder: (context) => PlaylistScreen()));
