import 'package:flutter/material.dart';

class BuzzBattleHome extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: 24),
              // Profile Avatar
              CircleAvatar(
                radius: 48,
                backgroundImage: AssetImage('lib/assets/avatar8.png'),
              ),
              SizedBox(height: 10),
              Text(
                'Artist A',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 2),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: Color(0xFFF8E6F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Genre',
                  style: TextStyle(
                    color: Colors.pinkAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(height: 12),
              Container(
                width: 200,
                height: 38,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFFF3EDB),
                    shape: StadiumBorder(),
                    elevation: 0,
                  ),
                  child: Text(
                    'Rejoin Stream',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Live Battles',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10),
              // Live Battles Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    _battleCard(),
                    SizedBox(width: 12),
                    _battleCard(),
                  ],
                ),
              ),
              SizedBox(height: 18),
              // Artist Grid
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.8,
                  children: List.generate(4, (index) => _artistCard()),
                ),
              ),
              SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _battleCard() {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Color(0xFFB0B0B0), width: 2),
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(radius: 20, backgroundImage: AssetImage('lib/assets/avatar7.png')),
                SizedBox(width: 6),
                Text('Artist C', style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(width: 6),
                Text('vs', style: TextStyle(fontWeight: FontWeight.w400)),
                SizedBox(width: 6),
                Text('Artist C', style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(width: 6),
                CircleAvatar(radius: 20, backgroundImage: AssetImage('lib/assets/avatar7.png')),
              ],
            ),
            SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.remove_red_eye, size: 16, color: Colors.grey),
                SizedBox(width: 4),
                Text('3.1K', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 32,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFFF3EDB),
                  shape: StadiumBorder(),
                  elevation: 0,
                ),
                child: Text(
                  'Join Battle',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _artistCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: 12),
          CircleAvatar(radius: 32, backgroundImage: AssetImage('lib/assets/avatar7.png')),
          SizedBox(height: 8),
          Text('Artist C', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 2),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Color(0xFFF8E6F8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('Genre', style: TextStyle(color: Colors.pinkAccent, fontSize: 12)),
          ),
          SizedBox(height: 8),
          Container(
            width: 90,
            height: 28,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF3B82F6),
                shape: StadiumBorder(),
                elevation: 0,
              ),
              child: Text('Join Live', style: TextStyle(color: Colors.white, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
} 