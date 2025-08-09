import 'package:flutter/material.dart';
import 'dart:async';
import 'buzz_battle_home.dart';

class BuzzVoteThankYou extends StatefulWidget {
  final String artistId;
  const BuzzVoteThankYou({Key? key, required this.artistId}) : super(key: key);

  @override
  State<BuzzVoteThankYou> createState() => _BuzzVoteThankYouState();
}

class _BuzzVoteThankYouState extends State<BuzzVoteThankYou> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => BuzzBattleHome(artistId: widget.artistId)),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Thanks for voting',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Your vote goes to your\nfavourite artist',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 40),
              Text(
                '👍',
                style: TextStyle(fontSize: 70),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 