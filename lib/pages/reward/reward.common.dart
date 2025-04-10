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
              child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap:
                      true, // Allows ListView to be constrained inside a Column
                  physics: BouncingScrollPhysics(),
                  itemCount: 8,
                  itemBuilder: (context, index) {
                    return _scratchCard(context);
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
                  shrinkWrap:
                      true, // Allows ListView to be constrained inside a Column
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
              // width: 800, // Adjust height as needed
              child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap:
                      true, // Allows ListView to be constrained inside a Column
                  physics: BouncingScrollPhysics(),
                  itemCount: 8,
                  itemBuilder: (context, index) {
                    return _scratchCard(context);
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

Widget _scratchCard(context) {
  return GestureDetector(
    onTap: () {_showScratchCardDialog(context);},
          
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

void _showScratchCardDialog(context) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        backgroundColor: Colors.transparent,
        child: ScratchCardScreen(),
      );
    },
  );
}
