import 'package:flutter/material.dart';

class BuzzBattle2 extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final imageHeight = (screenHeight - 180) / 2; // leave space for header, bar, and buttons

    return Scaffold(
      backgroundColor: Color(0xFFB0B0B0),
      body: Column(
        children: [
          // Purple header with timer and viewers
          Container(
            color: Color(0xFF6C2EB7),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Color(0xFFB0B0B0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('05:00', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 16)),
                ),
                Row(
                  children: [
                    Icon(Icons.remove_red_eye, color: Colors.white, size: 18),
                    SizedBox(width: 4),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Color(0xFFB0B0B0),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('3.1K', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 16)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Artists
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: Colors.white,
                        child: Center(
                          child: Image.asset(
                            'lib/assets/avatar3.png',
                            fit: BoxFit.contain,
                            height: imageHeight * 0.85,
                            width: screenWidth * 0.85,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Row(
                          children: [
                            CircleAvatar(radius: 16, backgroundImage: AssetImage('lib/assets/avatar3.png')),
                            SizedBox(width: 8),
                            Text('Artist A', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: Colors.black)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: Colors.white,
                        child: Center(
                          child: Image.asset(
                            'lib/assets/avatar4.png',
                            fit: BoxFit.contain,
                            height: imageHeight * 0.85,
                            width: screenWidth * 0.85,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Row(
                          children: [
                            CircleAvatar(radius: 16, backgroundImage: AssetImage('lib/assets/avatar4.png')),
                            SizedBox(width: 8),
                            Text('Artist B', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: Colors.black)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Bottom bar
          Container(
            color: Color(0xFF2D1152),
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.card_giftcard, color: Colors.purpleAccent, size: 28),
                Spacer(),
                Icon(Icons.share, color: Colors.white, size: 28),
                Spacer(),
                Icon(Icons.favorite, color: Colors.redAccent, size: 28),
              ],
            ),
          ),
          Container(
            color: Color(0xFF7EE6F5),
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                'Votes',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 