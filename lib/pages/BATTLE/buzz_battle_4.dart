import 'package:flutter/material.dart';

class BuzzBattle4 extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFB0B0B0),
      body: Column(
        children: [
          // Purple header with timer and viewers
          Container(
            color: Color(0xFF6C2EB7),
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: Color(0xFFB0B0B0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('05:00', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 16)),
                ),
                Row(
                  children: [
                    Icon(Icons.remove_red_eye, color: Colors.white, size: 20),
                    SizedBox(width: 6),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              CircleAvatar(radius: 22, backgroundImage: AssetImage('lib/assets/avatar1.png')),
                              SizedBox(width: 14),
                              Text('Artist A', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18, color: Colors.black)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              CircleAvatar(radius: 22, backgroundImage: AssetImage('lib/assets/avatar2.png')),
                              SizedBox(width: 14),
                              Text('Artist B', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18, color: Colors.black)),
                            ],
                          ),
                        ),
                      ],
                    ),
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
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Text(
                'Votes open soon',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 