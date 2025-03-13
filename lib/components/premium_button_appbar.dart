
import 'package:flutter/material.dart';
import 'package:websonix/pages/login/superlistner.dart';
import 'package:websonix/pages/superListenerScreen.dart';

class PremiumButton extends StatelessWidget {
  const PremiumButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => SuperlistenerScreen()));
      }, // Define your action
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white, // Button color
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30), // Oval shape
        ),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Padding
      ),
      child: Text(
        'Premium',
        style: TextStyle(color: Colors.black, fontSize: 12),
      ),
    );
  }
}
