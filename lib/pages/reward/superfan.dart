import 'package:flutter/material.dart';
import 'package:websonix/components/customdrawer.dart';

class SuperfanPage extends StatefulWidget {
  const SuperfanPage({super.key});

  @override
  State<SuperfanPage> createState() => _SuperfanPageState();
}

class _SuperfanPageState extends State<SuperfanPage> {
  List<String> text = [
    "Exclusive Content",
    "Live in Concert",
    "Special Performance",
    "Club Invite"
  ];
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      endDrawer: Customdrawer(),
      appBar: AppBar(
        leadingWidth: 150,
        toolbarHeight: 70,
        backgroundColor: Color(0xFF140A20),
        leading: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
          child: Row(
            children: [
              Image.asset(
                'lib/assets/logo_without bg.png',
                fit: BoxFit.fitHeight, // Replace with your actual logo path
                // height: 30,
              ),
              Image.asset(
                'lib/assets/websonix.png',
                fit: BoxFit.contain, // Replace with your actual logo path
                height: 14,
              ),
            ],
          ),
        ),
        actions: [
          Text(
            'Premium',
            style: TextStyle(color: Colors.white),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: IconButton(
              icon: Icon(Icons.person, color: Colors.white),
              onPressed: () {
            _scaffoldKey.currentState?.openEndDrawer(); 
            print("prssed");
          },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // aunty singer

              Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SizedBox(
                          width: 100,
                          height: 100,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(160),
                            child: Image(
                                fit: BoxFit.contain,
                                image: AssetImage("lib/assets/singer.jpeg")),
                          )),
                      Positioned(
                        top: -2,
                        left: 22,
                        child: Transform.rotate(
                          angle: -30 * 3.14 / 180,
                          child: Image.asset(
                            "lib/assets/Crown.png",
                            width: 20,
                            height: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        "Aunty Singer",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(Icons.verified, color: Colors.blue, size: 18),
                          SizedBox(width: 5),
                          Text(
                            "Verified Artist",
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  )
                ],
              ),

              SizedBox(
                height: 25,
              ),
              // exclusive content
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
                        return Container(
                            margin: EdgeInsets.only(right: 12),
                            width: 100,
                            // height: 180,
                            decoration: BoxDecoration(
                                backgroundBlendMode: BlendMode.overlay,
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(15)),
                            child: Image.asset("lib/assets/Crown.png"));
                      })),
              SizedBox(
                height: 25,
              ),
              // Subscription Offerings Title
              Text(
                "Subscription Offerings",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              // Bullet Points
              Padding(
                padding: const EdgeInsets.only(left: 71.0),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: text.length,
                  itemBuilder: (context, index) {
                    return _buildBulletPoint(text[index].toString());
                  },
                ),
              ),

              SizedBox(height: 20),

              // Subscribe Button Text
              Center(
                child: Text(
                  "Subscribe to Aunty Singer",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.yellow,
                  ),
                ),
              ),

              SizedBox(height: 5),

              // Pricing Text
              Center(
                child: Text(
                  "\$49.00 Monthly . Cancel anytime",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
              ),
              SizedBox(
                height: 25,
              ),
              // button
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
                            "Buy Now",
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

Widget _buildBulletPoint(String text) {
  return Padding(
    padding: EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        Text(
          "• ",
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        Text(
          text,
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      ],
    ),
  );
}
