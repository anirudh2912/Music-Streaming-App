import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:websonix/pages/reward/reward.common.dart';
import 'package:websonix/pages/reward/reward.superfan.dart';
import 'package:websonix/pages/reward/shops_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class RewardPage extends StatefulWidget {
  const RewardPage({super.key});

  @override
  State<RewardPage> createState() => _RewardPageState();
}

class _RewardPageState extends State<RewardPage> {
  final user = FirebaseAuth.instance.currentUser;
  String selectedSection = "Common"; // Default section

  @override
  Widget build(BuildContext context) {
    // MediaQuery for responsive layout
    final screenSize = MediaQuery.of(context).size;
    final double buttonWidth =
        (screenSize.width - 50) / 3; // Adjusted for 3 buttons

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
            width: 110,
            height: 40,
            margin: EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'lib/assets/coin_logo_white bg 1.png',
                    width: 20,
                    height: 20,
                  ),
                  SizedBox(width: 4),
                  FutureBuilder<Map<String, dynamic>?>(
                    future: (() async {
                      final cosmos = CosmosRestService();
                      final result = await cosmos.queryCosmos(
                        url: '/coins/${Uri.encodeComponent(user!.email!)}',
                        method: 'GET',
                      );
                      if (result is Map<String, dynamic>?) {
                        return result;
                      } else if (result is Map<String, dynamic>) {
                        return result;
                      } else if (result is List && result.isNotEmpty) {
                        return Map<String, dynamic>.from(result.first);
                      }
                      return null;
                    })(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data == null) {
                        return Text("0",
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15));
                      }
                      int coins = 0;
                      if (snapshot.data is Map<String, dynamic> &&
                          snapshot.data!.containsKey('coins')) {
                        coins = snapshot.data!['coins'] ?? 0;
                      }
                      return Text(
                        "$coins",
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15),
                      );
                    },
                  ),
                  SizedBox(width: 4),
                  // Image.asset(
                  //   'lib/assets/coin_logo_white bg 1.png',
                  //   width: 20,
                  //   height: 20,
                  // ),
                  // Icon(
                  //   Icons.monetization_on,
                  //   color: Colors.deepOrange,
                  //   size: 20,
                  // ),
                  Image.asset(
                    'lib/assets/coin2.png',
                    height: 20,
                  ),
                  SizedBox(width: 4),
                  // Fetching the user's document to get the uid
                  FutureBuilder<Map<String, dynamic>?>(
                    future: (() async {
                      final cosmos = CosmosRestService();
                      final result = await cosmos.queryCosmos(
                        url: '/users?uid=${user!.uid}',
                        method: 'GET',
                      );
                      if (result is List && result.isNotEmpty) {
                        return Map<String, dynamic>.from(result.first);
                      } else if (result is Map<String, dynamic>) {
                        return result;
                      }
                      return null;
                    })(),
                    builder: (context, userSnapshot) {
                      if (!userSnapshot.hasData || userSnapshot.data == null) {
                        return Text("0",
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15));
                      }
                      final userData = userSnapshot.data;
                      int exclusiveCoins = 0;
                      if (userData is Map<String, dynamic> &&
                          userData.containsKey('exclusive_coins')) {
                        exclusiveCoins = userData['exclusive_coins'] ?? 0;
                      }
                      return Text(
                        "$exclusiveCoins",
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        // Making the screen scrollable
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
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildToggleButton(
                      "Common", selectedSection == "Common", buttonWidth),
                  _buildToggleButton(
                      "SuperFan", selectedSection == "SuperFan", buttonWidth),
                  _buildToggleButton(
                      "Shop", selectedSection == "Shop", buttonWidth),
                ],
              ),
              SizedBox(height: 15),
              _getSelectedSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleButton(String title, bool isActive, double width) {
    return SizedBox(
      width: width,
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
            selectedSection = title;
          });
        },
        child: Text(title),
      ),
    );
  }

  Widget _getSelectedSection() {
    switch (selectedSection) {
      case "Common":
        return Common();
      case "SuperFan":
        return Superfan();
      case "Shop":
        return ShopsScreen(); // Navigate to the Shop screen
      default:
        return Common();
    }
  }
}
