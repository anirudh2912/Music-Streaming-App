import 'package:flutter/material.dart';
import 'buzz_waiting_screen.dart';

class BuzzButton extends StatelessWidget {
  const BuzzButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFB2AD4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
              builder: (context) =>
                  BuzzWaitingScreen(matchedUserId: 'dummyId')),
        );
      },
      child: const Text('Buzz', style: TextStyle(color: Colors.white)),
    );
  }
}
