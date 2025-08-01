import 'package:flutter/material.dart';

class BuzzWinnerScreen extends StatelessWidget {
  final Map<String, dynamic> winnerData;
  const BuzzWinnerScreen({Key? key, required this.winnerData}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final name = winnerData['name'] ?? 'Winner';
    final profilePicture = winnerData['profilePicture'] ?? '';
    final votes = winnerData['votes'] ?? 0;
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
            SizedBox(height: 70),
            Icon(Icons.emoji_events, color: Color(0xFFFFD600), size: 54),
            SizedBox(height: 8),
            Text(
              'Winner',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
            ),
            SizedBox(height: 18),
            CircleAvatar(
              radius: 48,
              backgroundImage: profilePicture != '' ? NetworkImage(profilePicture) : AssetImage('lib/assets/avatar7.png') as ImageProvider,
            ),
            SizedBox(height: 16),
            Text(
              name,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              '$votes Votes',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _infoCard('Top Superchat', 'Sarah M.', '400', true),
                SizedBox(width: 18),
                _infoCard('Top Gifter', 'Mike R.', 'Premium Gift', false),
              ],
            ),
            SizedBox(height: 48),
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
                  'Next',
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

  Widget _infoCard(String title, String name, String value, bool isSuperchat) {
    return Container(
      width: 130,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: Color(0xFF3B235A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w400),
          ),
          SizedBox(height: 6),
          Text(
            name,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: isSuperchat ? Color(0xFFFFEB3B) : Color(0xFFB2FF59),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
} 