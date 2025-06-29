import 'package:flutter/material.dart';

class BuzzVoteScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6C2EB7), Color(0xFF2D1152)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: 80),
            Text(
              'Vote for winner',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Voting is open for 10 min',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 32),
            Text(
              'Choose your Favorite artist.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 32),
            _voteOption('Artist A', 'lib/assets/avatar5.png', true),
            SizedBox(height: 18),
            _voteOption('Artist B', 'lib/assets/avatar6.png', false),
            SizedBox(height: 40),
            Container(
              width: 260,
              height: 48,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFFF3EDB),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Done',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _voteOption(String name, String img, bool selected) {
    return Container(
      width: 320,
      height: 64,
      decoration: BoxDecoration(
        color: selected ? Color(0xFFFFC6F7) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? Color(0xFFFF3EDB) : Colors.transparent, width: 2),
      ),
      child: Row(
        children: [
          SizedBox(width: 18),
          CircleAvatar(radius: 24, backgroundImage: AssetImage(img)),
          SizedBox(width: 18),
          Text(
            name,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
} 