import 'package:flutter/material.dart';
import 'package:websonix/pages/login/signup.dart';
import 'package:permission_handler/permission_handler.dart';

// Classes needed for deep links
import 'package:websonix/pages/jam/jam_centra.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/pages/shared_profile_view.dart';

class SplashScreenForSignup extends StatefulWidget {
  const SplashScreenForSignup({super.key});

  @override
  State<SplashScreenForSignup> createState() => _SplashScreenForSignupState();
}

class _SplashScreenForSignupState extends State<SplashScreenForSignup> with SingleTickerProviderStateMixin {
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

    // Wait until widget is fully built before requesting permission
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestNotificationPermission();
    });

    Future.delayed(const Duration(seconds: 3), () {
      // Check for pending deep links before navigating
      // Note: For signup screen, we should still navigate to signup even if there's a pending link
      // as the user needs to authenticate first
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => SignupPage()),
      );
    });
  }

  void _requestNotificationPermission() async {
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      final result = await Permission.notification.request();
      if (result.isGranted) {
        print('✅ Notification permission granted');
      } else {
        print('❌ Notification permission denied');
      }
    } else {
      print('✅ Notification permission already granted');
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
                      // Logo from assets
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
                                'lib/assets/logo_white bg 1.png',
                                width: 180,
                                height: 180,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 30),
                      // Replace text with an image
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