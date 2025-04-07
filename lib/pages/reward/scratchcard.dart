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
    return Material(
      borderRadius: BorderRadius.circular(15),
      color: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Scratcher(
              brushSize: 30,
              threshold: 40,
              color: Colors.grey.shade400, // This acts as the scratch layer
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
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.card_giftcard,
                        size: 50, color: Colors.orangeAccent),
                    SizedBox(height: 10),
                    Text("🎉 ₹100 Cashback!",
                        style: TextStyle(
                            color: Colors.black,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),
            if (_isScratched)
              ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text("Claim Reward"))
          ],
        ),
      ),
    );
  }
}
