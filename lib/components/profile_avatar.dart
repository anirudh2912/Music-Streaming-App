import 'package:flutter/material.dart';

class ProfileAvatar extends StatelessWidget {
  final String letter;
  final Color color;
  final int radius;

  const ProfileAvatar({
    super.key,
    required this.letter,
    required this.color,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    double fontSize = radius * 1.4; // Adjust the multiplier as needed

    return CircleAvatar(
      backgroundColor: color,
      radius: radius.toDouble(),
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            color: Colors.black,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
