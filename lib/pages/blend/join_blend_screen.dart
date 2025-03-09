import 'package:flutter/material.dart';
import 'package:websonix/components/profile_avatar.dart';
import 'dart:math';

import 'package:websonix/pages/blend/magnifying_screen.dart';

class JoinBlendScreen extends StatelessWidget {
  const JoinBlendScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text("Create a Blend"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 170,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: ProfileAvatar(
                        letter: "A",
                        color: Colors.green,
                        radius: 50,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ProfileAvatar(
                        letter: "A",
                        color: Colors.yellow,
                        radius: 50,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Join This Blend",
                style: TextStyle(
                  fontSize: 30,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Blend gives you social recommendations based on the music tastes.",
                style: TextStyle(
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                  color: Colors.white,
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 20),
              Row(
                children: [
                  Icon(
                    Icons.play_arrow,
                    size: 30,
                    color: Colors.pink[300],
                  ),
                  SizedBox(
                      width: 8), // Add some spacing between the icon and text
                  Text(
                    "Invite up to 10 friends to a Blend",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15, // Match the font size to the icon size
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(
                    Icons.play_arrow,
                    size: 30,
                    color: Colors.pink[300],
                  ),
                  SizedBox(
                      width: 8), // Add some spacing between the icon and text
                  Flexible(
                    child: Text(
                      "Your friends will be able to add their friends",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15, // Match the font size to the icon size
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => MagnifyingScreen()));
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.pink[300],
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Text(
                    "Join",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Joined",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  height: 60,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: friends.length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: ProfileAvatarWithName(
                        title: friends[index],
                        color: getRandomColor(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color getRandomColor() {
    final Random random = Random();
    return Color.fromARGB(
      255,
      random.nextInt(256),
      random.nextInt(256),
      random.nextInt(256),
    );
  }
}

// Page 2, Next page is lib/pages/magnifying_screen.dart

class ProfileAvatarWithName extends StatelessWidget {
  final String title;
  final Color color;
  const ProfileAvatarWithName(
      {super.key, required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ProfileAvatar(letter: title[0], color: color, radius: 15),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 7,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

List<String> friends = [
  "Amit",
  "Pratyush",
  "Ayushman",
];
