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
  String selectedSection = "Shop"; // Default section moved to Shop
  
  // Add a key to force rebuild of coin balance
  Key _coinBalanceKey = UniqueKey();
  
  // Refresh coin balance by updating the key to force FutureBuilder rebuild
  void _refreshCoinBalance() {
    print('[DEBUG] Refreshing coin balance...');
    setState(() {
      _coinBalanceKey = UniqueKey();
    });
    print('[DEBUG] ✅ Coin balance key updated, FutureBuilder will rebuild');
  }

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
             width: 70,
             height: 35,
            margin: EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
                                                   child: Padding(
                padding: EdgeInsets.only(left: 12, right: 4),
               child: Row(
                 mainAxisAlignment: MainAxisAlignment.start,
                 children: [
                   Image.asset(
                     'lib/assets/coin2.png',
                     width: 16,
                     height: 16,
                   ),
                   SizedBox(width: 3),
                   FutureBuilder<Map<String, dynamic>?>(
                     key: _coinBalanceKey,
                     future: (() async {
                       final cosmos = CosmosRestService();
                       final users = await cosmos.find('users', {'uid': user!.uid});
                       final userDoc = users.isNotEmpty ? users.first : null;
                       return userDoc;
                     })(),
                     builder: (context, snapshot) {
                       if (!snapshot.hasData || snapshot.data == null) {
                         return Text("0",
                             style: TextStyle(
                                 fontWeight: FontWeight.w600, fontSize: 13));
                       }
                       int exclusiveCoins = 0;
                       if (snapshot.data is Map<String, dynamic> &&
                           snapshot.data!.containsKey('exclusive_coins')) {
                         exclusiveCoins = snapshot.data!['exclusive_coins'] ?? 0;
                       }
                       return Text(
                         "$exclusiveCoins",
                         style: TextStyle(
                             fontWeight: FontWeight.w600, fontSize: 13),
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
                      "Shop", selectedSection == "Shop", buttonWidth),
                  _buildToggleButton(
                      "Common", selectedSection == "Common", buttonWidth),
                  _buildToggleButton(
                      "SuperFan", selectedSection == "SuperFan", buttonWidth),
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
        return ShopsScreen(onCoinBalanceChanged: _refreshCoinBalance); // Pass refresh callback
      default:
        return Common();
    }
  }
}
