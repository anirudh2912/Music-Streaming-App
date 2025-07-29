import 'package:flutter/material.dart';

import 'premium_button_appbar.dart';

class DefaultAppbar extends StatelessWidget {
  const DefaultAppbar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leadingWidth: 150,
      toolbarHeight: 70,
      backgroundColor: Color(0xFF140A20),
      leading: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
        child: Row(
          children: [
            Image.asset(
              'lib/assets/logo_white bg 1.png',
              fit: BoxFit.fitHeight, // Replace with your actual logo path
              // height: 30,
            ),
            Image.asset(
              'lib/assets/websonix.png',
              fit: BoxFit.contain, // Replace with your actual logo path
              height: 14,
            ),
          ],
        ),
      ),
      actions: [
        // Text('Premium', style: TextStyle(color: Colors.white, fontSize: 18),),
        PremiumButton(),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(
            Icons.person,
            color: Colors.white,
            size: 32,
          ),
        ),
      ],
    );
  }
}
