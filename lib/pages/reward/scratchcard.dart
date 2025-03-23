import 'package:flutter/material.dart';
import 'package:scratcher/scratcher.dart';

class ScratchCardScreen extends StatefulWidget {
  const ScratchCardScreen({super.key});

  @override
  _ScratchCardScreenState createState() => _ScratchCardScreenState();
}

class _ScratchCardScreenState extends State<ScratchCardScreen> {
  double _scratchProgress = 0.0;
  bool _isScratched = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Scratcher(
              
              brushSize: 30,
              threshold: 50,
              image: Image.asset("lib/assets/scratch.png"),
              onChange: (value) {
                setState(() {
                  _scratchProgress = value;
                });
              },
              onThreshold: () {
                setState(() {
                  _isScratched = true;
                });
              },
              child: Container(
                width: 250,
                height: 250,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.card_giftcard, size: 50, color: Colors.orange),
                    SizedBox(height: 10),
                    Text("₹100 Cashback!",
                        style: TextStyle(color: Colors.black,
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


}
