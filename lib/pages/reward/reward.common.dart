import 'package:flutter/material.dart';
import 'package:websonix/pages/reward/scratchcard.dart';

class Common extends StatefulWidget {
  const Common({super.key});

  @override
  State<Common> createState() => _CommonState();
}

class _CommonState extends State<Common> {
  // List to track which cards have been scratched and claimed
  List<int> claimedCardIndices = [];
  
  // Total number of cards
  final int totalCards = 8;

  void markCardAsClaimed(int index) {
    setState(() {
      if (!claimedCardIndices.contains(index)) {
        claimedCardIndices.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Calculate remaining cards (not claimed yet)
    List<int> availableCardIndices = List.generate(totalCards, (index) => index)
        .where((index) => !claimedCardIndices.contains(index))
        .toList();

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Scratch Coupons & Get a Reward",
            style: TextStyle(
                color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700),
          ),
          SizedBox(
            height: 10,
          ),
          SizedBox(
              height: 160,
              child: availableCardIndices.isEmpty
                  ? Center(
                      child: Text(
                        "No scratch cards available",
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap: true,
                      physics: BouncingScrollPhysics(),
                      itemCount: availableCardIndices.length,
                      itemBuilder: (context, index) {
                        return _scratchCard(
                          context,
                          availableCardIndices[index],
                          markCardAsClaimed,
                        );
                      })),
          SizedBox(
            height: 15,
          ),
          Text(
            "Earn a reward today",
            style: TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(
            height: 10,
          ),
          SizedBox(
              height: 180,
              width: 800, // Adjust height as needed
              child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap: true,
                  physics: BouncingScrollPhysics(),
                  itemCount: 8,
                  itemBuilder: (context, index) {
                    return _card();
                  })),
          SizedBox(
            height: 15,
          ),
          Text(
            "Claimed Rewards",
            style: TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(
            height: 10,
          ),
          SizedBox(
              height: 180,
              child: claimedCardIndices.isEmpty
                  ? Center(
                      child: Text(
                        "No rewards claimed yet",
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap: true,
                      physics: BouncingScrollPhysics(),
                      itemCount: claimedCardIndices.length,
                      itemBuilder: (context, index) {
                        return _claimedScratchCard(claimedCardIndices[index]);
                      })),
        ],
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