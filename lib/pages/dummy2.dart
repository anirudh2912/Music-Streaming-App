import 'package:flutter/material.dart';

class MusicQuiz2 extends StatefulWidget {
  const MusicQuiz2({super.key});

  @override
  State<MusicQuiz2> createState() => _MusicQuiz2State();
}

class _MusicQuiz2State extends State<MusicQuiz2> {
  int selectedButtonIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF140A20),
      appBar: AppBar(
        leadingWidth: 150,
        toolbarHeight: 70,
        backgroundColor: Color(0xFF140A20),
        leading: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
          child: Row(
            children: [
              Image.asset('lib/assets/logo_white bg 1.png', fit: BoxFit.fitHeight),
              Image.asset('lib/assets/websonix.png', fit: BoxFit.contain, height: 14),
            ],
          ),
        ),
        actions: [
          // PremiumButton(),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(Icons.person, color: Colors.white, size: 32),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: 40),
              Text(
                "WELCOME TO A WORLD OF MUSIC",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  "Lorem ipsum is a placeholder text commonly used in the design and typesetting industry.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 18),
                ),
              ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildToggleButton("Antakshari", 0),
                  SizedBox(width: 10),
                  _buildToggleButton("Quiz", 1),
                ],
              ),
              SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [Color(0xFF4B1E83), Color(0xFF5E3BA6)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border:
                                    Border.all(color: Colors.black, width: 2),
                              ),
                            ),
                            Text(
                              "50",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              left: 4,
                              child: Icon(Icons.circle,
                                  size: 6, color: Colors.black),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Icon(Icons.circle,
                                  size: 6, color: Colors.black),
                            ),
                          ],
                        ),
                        SizedBox(width: 12),
                        Text(
                          "Guess the song/artist",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        
                      ],
                    ),
                    Icon(
                      Icons.mic_off,
                      color: Color(0xFFFFC107),
                      size: 28,
                    ),
                  ],
                ),
              ),

              SizedBox(height: 10,),

              Text('Guess the song', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),),

              // Row containing Leaderboard & Recent Winners
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Leaderboard()),
                  SizedBox(width: 16), // Spacing between two lists
                  Expanded(child: RecentWinners()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleButton(String text, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedButtonIndex = index;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xff36215A), Color(0xff7447C0)]),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selectedButtonIndex == index ? Colors.white : Colors.transparent,
            width: 2,
          ),
        ),
        child: Text(text, style: TextStyle(color: Colors.white, fontSize: 16)),
      ),
    );
  }
}

// Leaderboard Widget
class Leaderboard extends StatelessWidget {
  const Leaderboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Color(0xFF3A1B65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(0xFF7D5AA7),
              borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
            ),
            child: Center(
              child: Text(
                "Leaderboard",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),
          SizedBox(
            height: 300,
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: 7,
              itemBuilder: (context, index) {
                return Container(
                  padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Color(0xFF240C42),
                    border: Border(bottom: BorderSide(color: Colors.white, width: 1)),
                  ),
                  child: Row(
                    children: [
                      Text("#0${index + 1}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                      SizedBox(width: 16),
                      CircleAvatar(radius: 18),
                      SizedBox(width: 16),
                      Text("User ${index + 1}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Recent Winners Widget
class RecentWinners extends StatelessWidget {
  const RecentWinners({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Color(0xFF3A1B65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(0xFF7D5AA7),
              borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
            ),
            child: Center(
              child: Text(
                "Chats",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),
          SizedBox(
            height: 300,
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: 7,
              itemBuilder: (context, index) {
                return Container(
                  padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Color(0xFF240C42),
                    border: Border(bottom: BorderSide(color: Colors.white, width: 1)),
                  ),
                  child: Row(
                    children: [
                      // Icon(Icons.emoji_events, color: Colors.amber, size: 24),
                      // SizedBox(width: 16),
                      CircleAvatar(radius: 18),
                      SizedBox(width: 16),
                      Column(
                        children: [
                          Text("User ${index + 1}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                          Text("message ${index + 1}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Container(height: 40,)
          Container(
  decoration: BoxDecoration(
    border: Border.all(color: Colors.white, width: 2),
    borderRadius: BorderRadius.circular(30),
    color: Color(0xFF3A1B65), // Background color
  ),
  padding: EdgeInsets.symmetric(horizontal: 16),
  child: Row(
    children: [
      Expanded(
        child: TextField(
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: "Send a Message",
            hintStyle: TextStyle(color: Colors.grey[400]),
          ),
        ),
      ),
      IconButton(
        icon: Icon(Icons.send, color: Colors.grey[400]),
        onPressed: () {
          // Handle send action
        },
      ),
    ],
  ),
)


        ],
      ),
    );
  }
}