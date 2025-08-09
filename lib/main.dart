import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:just_audio/just_audio.dart';
import 'package:websonix/firebase_options.dart';
import 'package:flutter/services.dart';
import 'package:websonix/pages/login/signup.dart';
import 'package:websonix/pages/splash_screen/splash_screen_for_signup.dart';
import 'package:websonix/pages/splash_screen/splash_screen_for_user.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:provider/provider.dart';
import 'services/version_control_service.dart';
import 'package:app_links/app_links.dart';
import 'package:websonix/services/stream_token_service.dart';
import 'package:websonix/components/music_player_bar.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_analytics/observer.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/services/notification_service.dart';
import 'package:websonix/services/local_notification_service.dart';
import 'package:websonix/utils/notification_helper.dart';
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

// Global online status service with app lifecycle integration
class OnlineStatusService with WidgetsBindingObserver {
  static final OnlineStatusService _instance = OnlineStatusService._internal();
  factory OnlineStatusService() => _instance;
  OnlineStatusService._internal();

  String? _currentUserId;
  Timer? _heartbeatTimer;

  void initialize() {
    WidgetsBinding.instance.addObserver(this);

    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user != null) {
      _currentUserId = user.uid;
      setOnlineStatus(true); // MADE PUBLIC
      startHeartbeat(); // MADE PUBLIC
    }

    firebase_auth.FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _currentUserId = user.uid;
        setOnlineStatus(true);
        startHeartbeat();
      } else {
        setOnlineStatus(false);
        stopHeartbeat();
        _currentUserId = null;
      }
    });
  }

  void dispose() {
    setOnlineStatus(false);
    stopHeartbeat();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_currentUserId == null) return;

    if (state == AppLifecycleState.resumed) {
      setOnlineStatus(true);
      startHeartbeat();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      setOnlineStatus(false);
      stopHeartbeat();
    }
  }

  // MADE THESE METHODS PUBLIC
  void startHeartbeat() {
    stopHeartbeat();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      setOnlineStatus(true);
    });
  }

  void stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  Future<void> setOnlineStatus(bool isOnline) async {
    if (_currentUserId == null) return;

    try {
      final cosmos = CosmosRestService();
      await cosmos.updateOne(
        'users',
        _currentUserId!,
        {
          'online': isOnline,
          'lastActive': DateTime.now().toUtc().toIso8601String(),
        },
        extraHeaders: {
          'x-ms-partitionkey': '["$_currentUserId"]',
        },
      );
    } catch (e) {
      print('Error setting online status: $e');
    }
  }
}
// Global AppLinks instance for deep link handling
final AppLinks appLinks = AppLinks();
bool _isHandlingDeepLink = false;

void setupDeepLinkHandling() {
  appLinks.uriLinkStream.listen((Uri? uri) {
    if (uri != null) {
      handleDeepLink(uri);
    }
  });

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
          child,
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

void handleDeepLink(Uri uri) {
  if (_isHandlingDeepLink) return;
  _isHandlingDeepLink = true;

  try {
    if (uri.scheme == 'websonix' && uri.host == 'joinaudio') {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        navigateToAudioRoom(roomId);
      }
    } else if (uri.scheme == 'websonix' && uri.host == 'antakshari') {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        navigateToAudioRoomView(roomId);
      }
    } else if (uri.scheme == 'websonix' && uri.host == 'joinblend') {
      final username = uri.queryParameters['username'];
      if (username != null) {
        navigateToBlendProfile(username);
      }
    } else if (uri.scheme == 'websonix' && uri.host == 'profile') {
      final username = uri.queryParameters['username'];
      if (username != null) {
        navigateToUserProfile(username);
      }
    } else if (uri.scheme == 'websonix' && uri.host == 'playlist') {
      final playlistId = uri.queryParameters['playlistId'];
      if (playlistId != null) {
        navigateToPlaylist(playlistId);
      }
    } else if ((uri.scheme == 'http' || uri.scheme == 'https') &&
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
    Future.delayed(const Duration(milliseconds: 500), () {
      _isHandlingDeepLink = false;
    });
  }
}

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

class SimplePreferences {
  static String? _pendingAudioRoomId;
  static String? _pendingBlendUsername;
  static String? _pendingProfileUsername;
  static String? _pendingAudioRoomIdForView;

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
  static FirebaseAnalyticsObserver observer =
      FirebaseAnalyticsObserver(analytics: analytics);
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final OnlineStatusService _onlineStatusService = OnlineStatusService();
    late VersionControlService _versionService;
  bool _isCheckingVersion = true;
  bool _appBlocked = false;
  Widget? _targetScreen;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _onlineStatusService.initialize();
    _versionService = VersionControlService(CosmosRestService());
    _checkVersionAndInitialize();
  }
Future<void> _checkVersionAndInitialize() async {
  try {
    _targetScreen = await _getInitialScreen();
    
    final versionCheck = await _versionService.checkVersion();
    
    // ADD THESE DEBUG PRINTS:
    print('[DEBUG] Version check result: $versionCheck');
    print('[DEBUG] Force update: ${versionCheck['forceUpdate']}');
    print('[DEBUG] Show grace period: ${versionCheck['showGracePeriod']}');
    
    if (versionCheck['forceUpdate'] == true) {
      print('[DEBUG] Triggering force update dialog');
      setState(() {
        _appBlocked = true;
        _isCheckingVersion = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showForceUpdateDialog(versionCheck);
      });
    } else if (versionCheck['showGracePeriod'] == true) {
      print('[DEBUG] Checking grace period');
      final isInGrace = await _versionService.isInGracePeriod();
      print('[DEBUG] Is in grace: $isInGrace');
      
      if (isInGrace) {
        setState(() => _isCheckingVersion = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showGracePeriodDialog(versionCheck);
        });
      } else {
        print('[DEBUG] Grace period expired, forcing update');
        setState(() {
          _appBlocked = true;
          _isCheckingVersion = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showForceUpdateDialog(versionCheck);
        });
      }
    } else {
      print('[DEBUG] Version is fine, continuing normally');
      setState(() => _isCheckingVersion = false);
    }
  } catch (e) {
    print('Version check failed: $e');
    setState(() => _isCheckingVersion = false);
  }
}


void _showForceUpdateDialog(Map<String, dynamic> versionInfo) {
  print('[DEBUG] Showing force update dialog with buttons');
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: const Color(0xFF3A1100),
        title: Row(
          children: [
            Icon(Icons.system_update, color: Colors.red),
            SizedBox(width: 8),
            Text('Update Required', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              versionInfo['message'] ?? 'Please update to continue',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 16),
            Text(
              'Current: ${versionInfo['currentVersion']}\nLatest: ${versionInfo['latestVersion']}',
              style: TextStyle(fontSize: 12, color: Colors.white60),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          // Two buttons side by side
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () {
                    print('[DEBUG] Exit app pressed');
                    SystemNavigator.pop();
                  },
                  child: Text('EXIT APP', style: TextStyle(color: Colors.white70)),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    print('[DEBUG] Update pressed: ${versionInfo['updateUrl']}');
                    _launchUpdate(versionInfo['updateUrl']);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEC8136),
                  ),
                  child: Text('UPDATE NOW', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void _showGracePeriodDialog(Map<String, dynamic> versionInfo) {
  final gracePeriodEnd = versionInfo['gracePeriodEnd'] as DateTime?;
  final daysLeft = gracePeriodEnd?.difference(DateTime.now()).inDays ?? 0;
  
  print('[DEBUG] Showing grace period dialog with buttons, days left: $daysLeft');
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF3A1100),
      title: Row(
        children: [
          Icon(Icons.warning, color: Colors.orange),
          SizedBox(width: 8),
          Text('Update Available', style: TextStyle(color: Colors.white)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            versionInfo['message'] ?? 'New version available',
            style: TextStyle(color: Colors.white70),
          ),
          if (daysLeft > 0) ...[
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '⚠️ You have $daysLeft days to update',
                style: TextStyle(color: Colors.orange, fontSize: 12),
              ),
            ),
          ],
          SizedBox(height: 12),
          Text(
            'Current: ${versionInfo['currentVersion']}\nLatest: ${versionInfo['latestVersion']}',
            style: TextStyle(fontSize: 12, color: Colors.white60),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        // Two buttons side by side
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () {
                  print('[DEBUG] Use current version pressed');
                  Navigator.of(context).pop();
                },
                child: Text('USE CURRENT', style: TextStyle(color: Colors.white70)),
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: () {
                  print('[DEBUG] Update pressed: ${versionInfo['updateUrl']}');
                  _launchUpdate(versionInfo['updateUrl']);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEC8136),
                ),
                child: Text('UPDATE NOW', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}


Future<void> _launchUpdate(String url) async {
  print('[DEBUG] Launching update URL: $url');
  try {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      print('[DEBUG] Can launch URL, opening...');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      print('[DEBUG] Cannot launch URL');
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to open app store. Please update manually.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  } catch (e) {
    print('[DEBUG] Error launching URL: $e');
  }
}


  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _onlineStatusService.dispose();
    super.dispose();
  }

@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  if (state == AppLifecycleState.resumed) {
    _onlineStatusService.setOnlineStatus(true);      
    _onlineStatusService.startHeartbeat();           
  } else if (state == AppLifecycleState.paused ||
      state == AppLifecycleState.inactive ||
      state == AppLifecycleState.detached) {
    _onlineStatusService.setOnlineStatus(false);     
    _onlineStatusService.stopHeartbeat();            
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFEC8136)),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Scaffold(
          body: Stack(children: [child ?? const SizedBox.shrink()]),
        );
      },
      home: _buildHomeScreen(), // CHANGED FROM FutureBuilder to this method
    );
  }

  // ADD THIS MISSING METHOD:
  Widget _buildHomeScreen() {
    if (_isCheckingVersion) {
      return Scaffold(
        backgroundColor: const Color(0xFF3A1100),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    CircularProgressIndicator(
                      color: const Color(0xFFEC8136),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Checking for updates...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Please wait',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_appBlocked) {
      return Scaffold(
        backgroundColor: const Color(0xFF3A1100),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(20),
                margin: EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Icon(Icons.block, size: 64, color: Colors.red),
                    SizedBox(height: 16),
                    Text(
                      '🚫 App Update Required',
                      style: TextStyle(
                        fontSize: 24, 
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'This version of Websonix is no longer supported.\nPlease update to continue using the app.',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show the target screen or fallback
    return _targetScreen ?? FutureBuilder<Widget>(
      future: _getInitialScreen(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: const Color(0xFF3A1100),
            body: Center(
              child: CircularProgressIndicator(color: const Color(0xFFEC8136)),
            ),
          );
        } else if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: const Color(0xFF3A1100),
            body: Center(
              child: Text('Error loading screen', style: TextStyle(color: Colors.white)),
            ),
          );
        } else {
          return snapshot.data!;
        }
      },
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

    final customToken = StreamTokenService.generateStreamToken(
      userId: userId,
      apiKey: '4qn5ju5appyz',
      apiSecret:
          'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27',
      role: role,
    );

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
      rethrow;
    }
  }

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
  // Initialize Flutter bindings
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: ".env");
  print('COSMOSDB_BASE_URL: ${dotenv.env['COSMOSDB_BASE_URL']}');

  // Initialize Firebase
  await Firebase.initializeApp(
    name: "WebSoniX-ji",
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize notification services
  final notificationHelper = NotificationHelper();
  await notificationHelper.initialize();

  // Initialize audio service
  final audioHandler = await AudioService.init(
    builder: () => AudioPlayerHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.websonix.app.audio',
      androidNotificationChannelName: 'Websonix Audio',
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
