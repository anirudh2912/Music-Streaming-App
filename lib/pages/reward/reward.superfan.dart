import 'package:flutter/material.dart';
import 'package:websonix/pages/reward/nft_description_page.dart';

class Superfan extends StatefulWidget {
  const Superfan({super.key});

  @override
  State<Superfan> createState() => _SuperfanState();
}

class _SuperfanState extends State<Superfan> {
  bool isLiked = true;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Center(
        child: Text(
          'Coming soon!!!',
          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
