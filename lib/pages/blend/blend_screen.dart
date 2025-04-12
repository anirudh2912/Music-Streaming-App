import 'package:flutter/material.dart';
import 'package:websonix/components/profile_avatar.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

class BlendScreen extends StatefulWidget {
  const BlendScreen({super.key});

  @override
  State<BlendScreen> createState() => _BlendScreenState();
}

class _BlendScreenState extends State<BlendScreen> {
  String? _inviteLink;

  @override
  void initState() {
    super.initState();
    _prepareInviteLink();
    // Automatically generate and copy the invite link when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _generateInviteLink(context);
    });
  }

    void _prepareInviteLink() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.email)
          .get()
          .then((doc) {
        if (doc.exists) {
          String username = doc['username'];
          _inviteLink = 'http://www.wbs.com/joinblend?username=$username';
          setState(() {}); // Store the link for later use
        }
      });
    }
  }

   void _showInviteDialog(BuildContext context) {
    // If link isn't ready yet, prepare it
    if (_inviteLink == null) {
      _prepareInviteLink();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Preparing invite link...')),
      );
      return;
    }

     
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Your Invite Link'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Share this link to invite friends to your blend:'),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _inviteLink!,
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.copy, color: Colors.pink[300]),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _inviteLink!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Link copied to clipboard!')),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: Text('Close'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text('Share'),
              onPressed: () {
                // You could add share functionality here
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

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
                        letter: "+",
                        color: Colors.grey,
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
                "Invite friends to",
                style: TextStyle(
                  fontSize: 30,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                "Blend",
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
                onTap: () => _showInviteDialog(context),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.pink[300],
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Text(
                    "Invite",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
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

void _generateInviteLink(BuildContext context) {
  final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    FirebaseFirestore.instance
        .collection('users')
        .doc(user.email)
        .get()
        .then((doc) {
      if (doc.exists) {
        String username = doc['username'];
        final inviteLink = 'http://www.wbs.com/joinblend?username=$username';
        
        // Show dialog instead of directly copying to clipboard
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Your Invite Link'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Share this link to invite friends to your blend:'),
                  SizedBox(height: 16),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            inviteLink,
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.copy, color: Colors.pink[300]),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: inviteLink));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Link copied to clipboard!')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: Text('Close'),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: Text('Share'),
                  onPressed: () {
                    // You could add share functionality here using a package like share_plus
                    Navigator.of(context).pop();
                  },
                ),
              ],
            );
          },
        );
      }
    });
  }
}
}
