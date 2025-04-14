import 'package:flutter/material.dart';
import 'package:scratcher/scratcher.dart';

class ScratchCardScreen extends StatefulWidget {
  final int cardIndex;
  final VoidCallback onRewardClaimed;

  const ScratchCardScreen({
    super.key, 
    required this.cardIndex,
    required this.onRewardClaimed,
  });

  @override
  _ScratchCardScreenState createState() => _ScratchCardScreenState();
}

class _ScratchCardScreenState extends State<ScratchCardScreen> {
  double _scratchProgress = 0.0;
  bool _isScratched = false;

  // Different reward amounts based on the card index
  final List<String> rewardAmounts = ['₹50', '₹100', '₹75', '₹200', '₹150', '₹25', '₹300', '₹125'];

  @override
  Widget build(BuildContext context) {
    String rewardAmount = rewardAmounts[widget.cardIndex % rewardAmounts.length];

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
            Text(
              "Scratch to reveal your reward!",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87),
            ),
            SizedBox(height: 20),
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
                    Text("🎉 $rewardAmount Cashback!",
                        style: TextStyle(
                            color: Colors.black,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    SizedBox(height: 15),
                    Text(
                      "Congratulations!",
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: _isScratched ? widget.onRewardClaimed : null,
                  style: ButtonStyle(
                    backgroundColor: MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.disabled)) {
                        return Colors.grey;
                      }
                      return Colors.orange;
                    }),
                  ),
                  child: Text(
                    "Claim Reward",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (!_isScratched && _scratchProgress > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  "Keep scratching to reveal your reward!",
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}