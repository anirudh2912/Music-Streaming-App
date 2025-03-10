import 'package:flutter/material.dart';
import 'package:websonix/components/customdrawer.dart';
class BecomesuperfanPage extends StatelessWidget {
   BecomesuperfanPage({super.key});
final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text("SuperFan"),
        leading: IconButton(
          icon: Icon(Icons.menu),
          onPressed: () {
            _scaffoldKey.currentState?.openEndDrawer(); 
            print("prssed");
          },
        ),
      ),
      endDrawer:Customdrawer() ,
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 40),
              Text.rich(
                TextSpan(
                  text: 'Become a ',
                  style: TextStyle(fontSize: 24, color: Colors.white),
                  children: <TextSpan>[
                    TextSpan(
                      text: 'SuperFan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.yellow,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Subscribe to your Favourite Artist & \nget exclusive contents in being a ',
                style: TextStyle(fontSize: 14, color: Colors.white),
              ),
              Text(
                'SuperFan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.yellow,
                ),
              ),
              SizedBox(height: 20),
              Text(
                'Select your Favorite Artist',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
              SizedBox(
                  height: 120,
                  width: 500, // Adjust height as needed
                  child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap:
                          true, // Allows ListView to be constrained inside a Column
                      physics: BouncingScrollPhysics(),
                      itemCount: 8,
                      itemBuilder: (context, index) {
                        return Container(
                          margin: EdgeInsets.only(right: 20),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundImage:
                                    AssetImage('lib/assets/singer.jpeg'),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Salena',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12),
                              ),
                              Text(
                                'Artist',
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 10),
                              ),
                            ],
                          ),
                        );
                      })),



              GridView.builder(
                itemCount: 8,
                shrinkWrap: true,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    mainAxisExtent: 140,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                    crossAxisCount: 3),
                itemBuilder: (BuildContext context, int index) {
                  return Container(
                    
                    color: Colors.red,
                    // margin: EdgeInsets.only(right: 20),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundImage: AssetImage('lib/assets/singer.jpeg'),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Salena',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        Text(
                          'Artist',
                          style: TextStyle(color: Colors.grey, fontSize: 10),
                        ),
                      ],
                    ),
                  );
                },
              ),
              SizedBox(height: 20),
              Center(
                child: Container(
                    width: 331,
                    height: 44,
                    decoration: BoxDecoration(
                        borderRadius: BorderRadiusDirectional.circular(44),
                        gradient: LinearGradient(colors: [
                          Color.fromRGBO(54, 33, 90, 1),
                          Color.fromRGBO(116, 71, 192, 1)
                        ])),
                    child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent),
                        onPressed: () {},
                        child: Center(
                          child: Text(
                            "Continue",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w600),
                          ),
                        ))),
              )
            ],
          ),
        ),
      ),
    );
  }
}
