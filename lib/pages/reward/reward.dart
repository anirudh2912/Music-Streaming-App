import 'package:flutter/material.dart';
import 'package:websonix/pages/reward/reward.common.dart';
import 'package:websonix/pages/reward/reward.superfan.dart';

class RewardPage extends StatefulWidget {
  const RewardPage({super.key});

  @override
  State<RewardPage> createState() => _RewardPageState();
}

class _RewardPageState extends State<RewardPage> {
  bool isSuperFan = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          "Rewards                                                                                                    ",
          style: TextStyle(
              color: Colors.white, fontSize: 30, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: Icon(
              Icons.arrow_back,
              color: Colors.white,
            )),
        actions: [
          Container(
            width: 78,
            height: 40,
            margin: EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset("lib/assets/Coins.png"),
                SizedBox(
                  width: 5,
                ),
                Text("90",style: TextStyle(fontWeight:FontWeight.w600 ,fontSize:15 ),)
              ],
            ),
          )
        ],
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
              SizedBox(
                height: 20,
              ),
              Row(
                children: [
                  _buildToggleButton("Common", !isSuperFan),
                  _buildToggleButton("SuperFan", isSuperFan),
                ],
              ),
              SizedBox(height: 15),

              // Content Changes Based on Selection
              isSuperFan ? Superfan() : Common(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleButton(String title, bool isActive) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5.0),
      child: SizedBox(
        width: 140,
        height: 36,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
              padding: EdgeInsets.all(0),
              backgroundColor: isActive ? Colors.white : Colors.transparent,
              foregroundColor: isActive ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              side: BorderSide(color: Colors.white)),
          onPressed: () {
            setState(() {
              isSuperFan = (title == "SuperFan");
            });
          },
          child: Text(title,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        ),
      ),
    );
  }
}
