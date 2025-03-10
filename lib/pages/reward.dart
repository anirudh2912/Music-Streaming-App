import 'package:flutter/material.dart';

class RewardPage extends StatefulWidget {
  const RewardPage({super.key});

  @override
  State<RewardPage> createState() => _RewardPageState();
}

class _RewardPageState extends State<RewardPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text("Rewards",style: TextStyle(color: Colors.white,fontSize: 30,fontWeight: FontWeight.w600),),
        leading: IconButton(onPressed: (){Navigator.pop(context);}, icon: Icon(Icons.arrow_back,color: Colors.white,)),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SearchBar(
                hintText: "Search here",
                leading: Icon(Icons.search),
                backgroundColor: WidgetStatePropertyAll(
                  Color.fromRGBO(255, 255, 255, 0.5),
                ),
                
              ),
              Text(
                "Scratch Coupons & Get a Reward",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700),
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
                        return _scratchCard();
                      })),
              Text(
                "Earn a reward today",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700),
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
              Text(
                "Claimed Rewards",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700),
              ),
              SizedBox(
                  height: 153,
                  // width: 800, // Adjust height as needed
                  child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap:
                          true, // Allows ListView to be constrained inside a Column
                      physics: BouncingScrollPhysics(),
                      itemCount: 8,
                      itemBuilder: (context, index) {
                        return _scratchCard();
                      })),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _card() {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 11, vertical: 20),
    width: 160,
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
          children: [
            Text(
              "Get 100\ncoins FREE!",
              style: TextStyle(
                color: Colors.black,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            Image.asset("lib/assets/pot.png")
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

Widget _scratchCard() {
  return Container(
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
  );
}
