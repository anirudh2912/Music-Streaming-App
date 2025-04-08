import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:websonix/pages/login/signup.dart';
import 'package:websonix/pages/reward/becomesuperfan.dart';
import 'package:websonix/pages/reward/reward.dart';
import 'package:websonix/pages/reward/superartist.dart';

class Customdrawer extends StatelessWidget {
  const Customdrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
        child: Container(
            color: Color(0xFF140A20),
            child: ListView(
              padding: EdgeInsets.only(top: 40),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "Harshavardhan",
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                        Text(
                          "View Profile",
                          style: TextStyle(fontSize: 16, color: Colors.white70),
                        ),
                      ],
                    ),
                    // Pushes the profile image to the right
                    SizedBox(
                      width: 10,
                    ),
                    CircleAvatar(
                      radius: 25,
                      backgroundImage: AssetImage(
                          "assets/profile.png"), // Your profile image
                    ),
                  ],
                ),
                SizedBox(height: 10), // Spacing before divider
                Divider(color: Colors.grey, thickness: 1), // Horizontal line

                ListTile(
                  title: Text("User Activity",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700)),
                ),
                ListTile(
                  title: Text("Listening History",
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w500)),
                  onTap: () {},
                ),
                ListTile(
                  title: Text("Recents",
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w500)),
                  onTap: () {},
                ),
                ListTile(
                  title: Text("Super Fan",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700)),
                ),
                ListTile(
                  title: Text("Become a Super Fan",
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w500)),
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(
                          builder: (context) => BecomesuperfanPage(),
                        ));
                  },
                ),
                ListTile(
                  title: Text("Your Super Artists",
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w500)),
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SuperartistPage(),
                        ));
                  },
                ),
                ListTile(
                  title: Text("Rewards",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700)),
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RewardPage(),
                        ));
                  },
                ),
                ListTile(
                  title: Text("New Release",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700)),
                  onTap: () {},
                ),
                ListTile(
                  title: Text("Settings",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700)),
                  onTap: () {},
                ),
                ListTile(
                  title: Text("Logout",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700)),
                  onTap: () async {
                    final FirebaseAuth _auth = FirebaseAuth.instance;
                    await _auth.signOut();
                    Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SignupPage(),
                        ));
                  },
                ),
              ],
            )));
  }
}
