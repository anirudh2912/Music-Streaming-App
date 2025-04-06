import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

  final user = FirebaseAuth.instance.currentUser;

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
          GestureDetector(
            onTap: () {
              CoinsController.updateUserCoins(10);
            },
            child: Container(
              width: 78,
              height: 40,
              margin: EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset("lib/assets/coin.png"),
                  SizedBox(
                    width: 5,
                  ),
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('coins')
                        .doc(user!.email)
                        .snapshots(), // 🔥 Real-time listener
                    builder: (context, snapshot) {
                      int new_time = CoinsController.fetchTotalTime();
                      int old_time = snapshot.data!['totaltime'];

                      CoinsController.updateUserCoins(
                          (new_time - old_time) ~/ 100);
                      CoinsController.updatetime(new_time);
                      int coins = snapshot.data!['coins'] ?? 0;
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Text(
                          "Loading...",
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 15),
                        );
                      }

                      if (!snapshot.hasData || !snapshot.data!.exists) {
                        return Text(
                          "0", // Default to 0 if no data found
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 15),
                        );
                      }

                      return Text(
                        "$coins",
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15),
                      );
                    },
                  )
                ],
              ),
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

class CoinsController {
  static void initializeUserCoins() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      print("No user is logged in.");
      return;
    }

    DocumentReference coinRef =
        FirebaseFirestore.instance.collection('coins').doc(user.email);

    DocumentSnapshot snapshot = await coinRef.get();
    if (!snapshot.exists) {
      await coinRef.set({
        'coins': 0, // Initialize coins to 0
        'totaltime': 0,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
      print("Coins initialized to 0 for ${user.email}");
    } else {
      print("Coins document already exists for ${user.email}");
    }
  }

  static void updateUserCoins(int coinsToAdd) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      print("No user is logged in.");
      return;
    }

    DocumentReference coinRef =
        FirebaseFirestore.instance.collection('coins').doc(user.email);

    FirebaseFirestore.instance.runTransaction((transaction) async {
      DocumentSnapshot snapshot = await transaction.get(coinRef);
      if (snapshot.exists) {
        int currentCoins = snapshot['coins'] ?? 0;
        transaction.update(coinRef, {
          'coins': currentCoins + coinsToAdd,
        });
      } else {
        // If the document doesn't exist, create a new one
        transaction.set(coinRef, {
          'coins': coinsToAdd, // Set initial coins
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  static dynamic fetchTotalTime() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      print("No user is logged in.");
      return;
    }

    DocumentReference time = FirebaseFirestore.instance
        .collection('userListeningStats')
        .doc(user.email);

    DocumentSnapshot snapshot = await time.get();
    if (snapshot.exists) {
      Map<String, dynamic> userData = snapshot.data() as Map<String, dynamic>;
      return userData['totalListeningTime'];
    } else {}
  }

  static void updatetime(int time) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      print("No user is logged in.");
      return;
    }

    DocumentReference coinRef =
        FirebaseFirestore.instance.collection('coins').doc(user.email);

    FirebaseFirestore.instance.runTransaction((transaction) async {
      DocumentSnapshot snapshot = await transaction.get(coinRef);
      if (snapshot.exists) {
        transaction.update(coinRef, {
          'totaltime': time,
        });
      } else {
        // If the document doesn't exist, create a new one
        transaction.set(coinRef, {
          'totaltime': time, // Set initial coins
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
