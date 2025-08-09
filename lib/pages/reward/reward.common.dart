import 'package:flutter/material.dart';
import 'package:websonix/pages/reward/scratchcard.dart';

class Common extends StatefulWidget {
  const Common({super.key});

  @override
  State<Common> createState() => _CommonState();
}

class _CommonState extends State<Common> {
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

Widget _card() {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 11, vertical: 20),
    width: 165,
    margin: EdgeInsets.only(right: 15),
    decoration: BoxDecoration(
        border:
            Border(bottom: BorderSide(color: Color.fromRGBO(0, 0, 0, 0.25))),
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(colors: [
          Color(0xffC7F0F2),
          Color(0xffC3E9F6),
          Color(0xffBDDFF8),
          Color(0xffBBD4F9),
        ])),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Get 100\ncoins FREE!",
              style: TextStyle(
                color: Colors.black,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            Image.asset(
              "lib/assets/pot.png",
            )
          ],
        ),
        SizedBox(
          height: 5,
        ),
        Text(
          "Refer a Friend to\nearn sonic coins",
          style: TextStyle(
              color: Color.fromRGBO(0, 0, 0, 0.66),
              fontSize: 8,
              fontWeight: FontWeight.w600),
        ),
        SizedBox(
          height: 5,
        ),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
              style: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(Colors.black)),
              onPressed: () {},
              child: Text(
                "REFER NOW",
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 10),
              )),
        )
      ],
    ),
  );
}

Widget _scratchCard(BuildContext context, int cardIndex, Function(int) onClaimed) {
  return GestureDetector(
    onTap: () {
      _showScratchCardDialog(context, cardIndex, onClaimed);
    },
    child: Container(
      width: 160,
      margin: EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border:
              Border(bottom: BorderSide(color: Color.fromRGBO(0, 0, 0, 0.25))),
          gradient: LinearGradient(colors: [
            Color.fromRGBO(192, 215, 255, 1),
            Color.fromRGBO(201, 215, 255, 1),
            Color.fromRGBO(223, 213, 248, 1),
            Color.fromRGBO(246, 213, 244, 1),
          ])),
      child: Center(
        child: Text(
          "Scratch here",
          style: TextStyle(
              color: Color.fromRGBO(0, 0, 0, 0.33),
              fontSize: 15,
              fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
}

Widget _claimedScratchCard(int cardIndex) {
  // Different reward amounts based on the card index
  final rewardAmounts = ['₹50', '₹100', '₹75', '₹200', '₹150', '₹25', '₹300', '₹125'];
  final rewardAmount = rewardAmounts[cardIndex % rewardAmounts.length];

  return Container(
    width: 160,
    margin: EdgeInsets.only(right: 10),
    decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border(bottom: BorderSide(color: Color.fromRGBO(0, 0, 0, 0.25))),
        gradient: LinearGradient(colors: [
          Color.fromRGBO(255, 223, 186, 1), // Warmer colors for claimed rewards
          Color.fromRGBO(255, 202, 149, 1),
          Color.fromRGBO(255, 183, 119, 1),
          Color.fromRGBO(255, 167, 92, 1),
        ])),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.check_circle, color: Colors.green, size: 40),
        SizedBox(height: 10),
        Text(
          "$rewardAmount Claimed!",
          style: TextStyle(
              color: Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.w700),
        ),
        Text(
          "Cashback",
          style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
              fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );
}

void _showScratchCardDialog(BuildContext context, int cardIndex, Function(int) onClaimed) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        backgroundColor: Colors.transparent,
        child: ScratchCardScreen(
          cardIndex: cardIndex,
          onRewardClaimed: () {
            onClaimed(cardIndex);
            Navigator.pop(context);
          },
        ),
      );
    },
  );
}