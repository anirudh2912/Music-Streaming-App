import 'package:flutter/material.dart';
import 'package:websonix/components/profile_avatar.dart';
import 'dart:math';
import 'blend_success_screen.dart';
import 'package:websonix/pages/blend/magnifying_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/user_provider.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class JoinBlendScreen extends StatefulWidget {
  final String? username;

  const JoinBlendScreen({super.key, required this.username});

  @override
  _JoinBlendScreenState createState() => _JoinBlendScreenState();
}

class _JoinBlendScreenState extends State<JoinBlendScreen> {
  String senderEmail = '';
  double matchPercentage = 0.0; // Initialize match percentage
  bool isLoading = false; // Loading state
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    if (widget.username != null) {
      fetchSenderEmail();
    }
  }

  Future<void> fetchSenderEmail() async {
    final users =
        await _cosmosService.find('users', {'username': widget.username});
    if (users.isNotEmpty) {
      senderEmail = users.first['email'];
      matchPercentage = await calculateMatchPercentage(senderEmail);
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<double> calculateMatchPercentage(String email) async {
    await Future.delayed(Duration(seconds: 2));
    return 100.0;
  }

  void onJoinPressed() async {
    setState(() {
      isLoading = true;
    });
    await fetchSenderEmail();
    setState(() {
      isLoading = false;
    });
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MagnifyingScreen(
          matchPercentage: matchPercentage,
          senderUsername: widget.username ?? 'Unknown User',
          currentUserEmail: senderEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text("Create a Blend"),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: isLoading
                ? CircularProgressIndicator()
                : Column(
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
                              child: Builder(
                                builder: (context) {
                                  final userProvider =
                                      Provider.of<UserProvider>(context);
                                  final profileImage =
                                      userProvider.profileImage ?? '';
                                  final username = userProvider.username ?? '';
                                  if (profileImage.isNotEmpty) {
                                    return CircleAvatar(
                                      backgroundImage: NetworkImage(profileImage),
                                      radius: 50,
                                    );
                                  } else {
                                    return ProfileAvatar(
                                      letter: username.isNotEmpty
                                          ? username[0].toUpperCase()
                                          : "A",
                                      color: Colors.green,
                                      radius: 50,
                                    );
                                  }
                                },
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
                        "Join This Blend by ${widget.username}",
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
                            color: Color(0xFFEC8136),
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Invite up to 10 friends to a Blend",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.play_arrow,
                            size: 30,
                            color: Color(0xFFEC8136),
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              "Your friends will be able to add their friends",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: onJoinPressed,
                        child: Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                          decoration: BoxDecoration(
                            color: Color(0xFFEC8136),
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
