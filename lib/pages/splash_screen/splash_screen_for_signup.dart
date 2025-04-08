import 'package:flutter/material.dart';
import 'package:websonix/pages/login/signup.dart';
import 'package:permission_handler/permission_handler.dart';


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
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
  Color(0xFF0A0612),
              Color(0xFF1A0A2E),
              Color(0xFF2D1152),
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
                      Image.asset(
                        'lib/assets/logo.png',
                        width: 180,
                        height: 180,
                      ),
                      const SizedBox(height: 30),
                      // Replace text with an image
                      Image.asset(
                        'lib/assets/websonix.png', // Path to your text image
                        width: 200, // Adjust width as needed
                        height: 60, // Adjust height as needed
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