import 'package:flutter/material.dart';
import 'package:websonix/join_audio_room_loading.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:websonix/pages/jam/jam_centra.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/pages/shared_profile_view.dart';
import 'package:websonix/services/simple_preferences.dart'; // Adjust the path as necessary

class SplashScreenForUser extends StatefulWidget {
  const SplashScreenForUser({super.key});

  @override
  State<SplashScreenForUser> createState() => _SplashScreenForUserState();
}

class _SplashScreenForUserState extends State<SplashScreenForUser>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _controller.forward();

    Future.delayed(const Duration(seconds: 3), () {
      _navigateToNextScreen();
    });
  }

  void _navigateToNextScreen() {
    final pendingRoomId = prefs.getString('pendingAudioRoomId');
    final pendingRoomIdForView = prefs.getString('pendingAudioRoomIdForView');
    final pendingBlendUsername = prefs.getString('pendingBlendUsername');
    final pendingProfileUsername = prefs.getString('pendingProfileUsername');

    if (pendingRoomId != null) {
      prefs.remove('pendingAudioRoomId');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AudioRoomScreen(initialRoomId: pendingRoomId),
        ),
      );
    } else if (pendingRoomIdForView != null) {
      prefs.remove('pendingAudioRoomIdForView');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              JoinAudioRoomLoadingScreen(roomId: pendingRoomIdForView),
        ),
      );
    } else if (pendingBlendUsername != null) {
      prefs.remove('pendingBlendUsername');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => JoinBlendScreen(username: pendingBlendUsername),
        ),
      );
    } else if (pendingProfileUsername != null) {
      prefs.remove('pendingProfileUsername');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              SharedProfileView(username: pendingProfileUsername),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => TabsScreen()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100),
              Color(0xFF000000),
            ],
          ),
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Opacity(
                opacity: _opacityAnimation.value,
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          // Logo tap animation - scale up
                          setState(() {
                            _controller.reset();
                            _controller.forward();
                          });
                        },
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _scaleAnimation.value,
                              child: Image.asset(
                                'lib/assets/logo_without bg.png',
                                width: 180,
                                height: 180,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 30),
                      Text(
                        'tuneix',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
