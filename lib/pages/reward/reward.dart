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
  final user = FirebaseAuth.instance.currentUser;
  bool isSuperFan = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          "Rewards",
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: Colors.white),
        ),
        actions: [
          Container(
            width: 78,
            height: 40,
            margin: EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('coins')
                    .doc(user!.email)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || !snapshot.data!.exists) {
                    return Text("0",
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15));
                  }

                  int newTime = CoinsController.fetchTotalTimeLocal(snapshot.data!);
                  int oldTime = snapshot.data!['totaltime'] ?? 0;
                  int coins = (newTime ~/ 100);

                  if (newTime != oldTime) {
                    CoinsController.updateCoinsAndTime(newTime, coins);
                  }

                  return Text(
                    "$coins",
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: Padding(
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
            SizedBox(height: 20),
            Row(
              children: [
                _buildToggleButton("Common", !isSuperFan),
                _buildToggleButton("SuperFan", isSuperFan),
              ],
            ),
            SizedBox(height: 15),
            Expanded(
              child: isSuperFan ? Superfan() : Common(),
            ),
          ],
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
            side: BorderSide(color: Colors.white),
          ),
          onPressed: () {
            setState(() {
              isSuperFan = (title == "SuperFan");
            });
          },
          child: Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
          ),
        ),
      ),
    );
  }
}

class CoinsController {
  static Future<void> initializeUserCoins() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;

    final coinRef = FirebaseFirestore.instance.collection('coins').doc(user.email);
    final snapshot = await coinRef.get();

    if (!snapshot.exists) {
      await coinRef.set({
        'coins': 0,
        'totaltime': 0,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    }
  }

  static int fetchTotalTimeLocal(DocumentSnapshot snapshot) {
    try {
      return snapshot['listeningTime'] ??
          snapshot['totalListeningTime'] ??
          0;
    } catch (e) {
      return 0;
    }
  }

  static void updateCoinsAndTime(int time, int coins) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;

    final coinRef = FirebaseFirestore.instance.collection('coins').doc(user.email);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(coinRef);

      if (snapshot.exists) {
        transaction.update(coinRef, {
          'coins': coins,
          'totaltime': time,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(coinRef, {
          'coins': coins,
          'totaltime': time,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
