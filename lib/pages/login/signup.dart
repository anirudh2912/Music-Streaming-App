import 'package:flutter/material.dart';
import 'package:websonix/pages/login/profile.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // img
              SizedBox(
                height: 83,
              ),
              Stack(children: [
                Image.asset(
                  'lib/assets/signup.png',
                  width: 269,
                  height: 268,
                ),
                Positioned(
                  top: 159,
                  left: 75,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFFE817BB),
                    child: Icon(Icons.play_arrow,color: Colors.white,),
                  )
                )
              ]),
              SizedBox(
                height: 25,
              ),
              Text(
                "Your Favourite Artist",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 31),
              ),
              Text(
                "ONLY on WebSoniX",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 21.92),
              ),
              SizedBox(
                height: 47,
              ),
              SizedBox(
                height: 46,
                width: 176,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProfileScreen(),
                        ));
                  },
                  style: ElevatedButton.styleFrom(
                      padding:
                          EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      backgroundColor: Color(0xFFE817BB)),
                  child: Center(
                    child: Text(
                      "SIGN UP FREE",
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: Colors.white),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 27,
              ),
              Container(
                width: 293,
                height: 46,
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white,
                    ),
                    borderRadius: BorderRadius.circular(23)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Image.asset(
                      "lib/assets/Facebook.png",
                      width: 27.6,
                      height: 27.6,
                    ),
                    Text(
                      "Continue with facebook",
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: Colors.white),
                    )
                  ],
                ),
              ),
              SizedBox(
                height: 47,
              ),
              Divider(
                color: Color(0xFF656565),
                thickness: 1,
                indent: 72.5,
                endIndent: 72.5,
              ),
              SizedBox(
                height: 10,
              ),
              Container(
                width: 105,
                height: 46,
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white,
                    ),
                    borderRadius: BorderRadius.circular(23)),
                child: Center(
                    child: Text(
                  "LOG IN",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600),
                )),
              )
            ],
          ),
        ),
      ),
    );
  }
}
