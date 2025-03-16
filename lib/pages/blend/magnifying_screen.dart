import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:websonix/pages/blend/blend_success_screen.dart';

class MagnifyingScreen extends StatelessWidget {
  final double matchPercentage;
  final String senderUsername;
  final String currentUserEmail;

  const MagnifyingScreen({
    super.key,
    required this.matchPercentage,
    required this.senderUsername,
    required this.currentUserEmail,
  });

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 5), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => BlendSuccessScreen(
              senderUsername: senderUsername,
              currentUserEmail: currentUserEmail,
            ),
          ),
        );
      });
    });

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              matchPercentage > 85
                  ? "You have an amazing connection!"
                  : matchPercentage >= 45 && matchPercentage <= 65
                      ? "You two meet right in the middle"
                      : "You might have different tastes",
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Color(0xFFE817BB),
              ),
            ),
            const SizedBox(height: 20),
            _MagnifyingProgressIndicator(
              percentage: matchPercentage,
              screenWidth: MediaQuery.of(context).size.width,
              screenHeight: MediaQuery.of(context).size.height,
            ),
          ],
        ),
      ),
    );
  }
}

class _MagnifyingProgressIndicator extends StatelessWidget {
  final double percentage;
  final double screenWidth;
  final double screenHeight;

  const _MagnifyingProgressIndicator({
    required this.percentage,
    required this.screenWidth,
    required this.screenHeight,
  });

  @override
  Widget build(BuildContext context) {
    final double imageSize = screenWidth * 0.4;
    final double textSize = screenWidth * 0.045;
    final double topPosition = imageSize * 0.275;
    final double rightPosition = imageSize * 0.281;

    return Stack(
      alignment: Alignment.center,
      children: [
        Image.asset(
          "lib/assets/magnify.png",
          width: imageSize,
          height: imageSize,
        ),
        Positioned(
          top: topPosition,
          right: rightPosition,
          child: Text(
            "$percentage%",
            style: TextStyle(
              fontSize: textSize,
              fontWeight: FontWeight.bold,
              color: Color(0xFFE817BB),
            ),
          ),
        ),
      ],
    );
  }
}

class MagnifyingGlassPainter extends CustomPainter {
  final double progress;

  MagnifyingGlassPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint handlePaint = Paint()
      ..color = const Color(0xFF561FD7)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 3.2;

    final double angle = 45 * (pi / 180);
    final handleStart = Offset(
      center.dx + (radius + 8) * cos(angle),
      center.dy + (radius + 8) * sin(angle),
    );

    final handleEnd = Offset(
      center.dx + (radius + 38) * cos(angle),
      center.dy + (radius + 38) * sin(angle),
    );

    canvas.drawLine(handleStart, handleEnd, handlePaint);

    final Paint outerCirclePaint = Paint()
      ..color = const Color(0xFFE817BB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;

    final Paint progressPaint = Paint()
      ..color = const Color(0xFFE817BB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final Paint purpleSegmentPaint = Paint()
      ..color = const Color(0xFF561FD7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final double segmentStartAngle = 220 * (pi / 180);
    final double segmentSweepAngle = 40 * (pi / 180);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      segmentStartAngle,
      segmentSweepAngle,
      false,
      purpleSegmentPaint,
    );

    canvas.drawCircle(center, radius, outerCirclePaint);

    final startAngle = -90 * (pi / 180);
    final sweepAngle = progress * 2 * pi;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
