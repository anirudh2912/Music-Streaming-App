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
              'lib/assets/logo_without bg.png',
              fit: BoxFit.fitHeight,
              height: 40,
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
