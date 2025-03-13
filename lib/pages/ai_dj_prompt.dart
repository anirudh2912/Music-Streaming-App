import 'package:flutter/material.dart';
import 'package:websonix/pages/ai_dj_player.dart';

class MoodDJPromptScreen extends StatefulWidget {
  @override
  _MoodDJPromptScreenState createState() => _MoodDJPromptScreenState();
}

class _MoodDJPromptScreenState extends State<MoodDJPromptScreen> {
  final TextEditingController _moodController = TextEditingController();

  final List<String> suggestedMoods = [
    "Feeling nostalgic on a rainy evening",
    "Reminiscing about old memories on a quiet night"
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Tell your mood",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            Color(0xff36215A), Color(0xff7447C0)
          ])
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 16.0, right: 16, bottom: 8, top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SizedBox(height: 40),
              // Row(
              //   children: [
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.pinkAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.album, color: Colors.black, size: 40),
                  ),
                  SizedBox(height: 10),
                  // Expanded(
                  //   child:
                    Text(
                      "Hi Ray! Tell me your mood, DJ will be ready .......",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                    ),
                  // ),
              //   ],
              // ),
              SizedBox(height: 20),
              Text(
                "Suggested.....",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              Column(
                children: suggestedMoods
                    .map((mood) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _moodController.text = mood;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                            ),
                            child: Text(
                              '“$mood”',
                              style: TextStyle(color: Colors.white,
                                  fontStyle: FontStyle.italic, fontSize: 16),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              Spacer(),
              TextField(
                controller: _moodController,
                decoration: InputDecoration(
                  hintText: "Your Music, Your Mood........",
                  hintStyle: TextStyle(color: Colors.white),
                  border: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white),
                    borderRadius: BorderRadius.circular(30),
                  
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.send, color: Colors.pinkAccent,),
                    onPressed: () {
                      // Handle send action
                      Navigator.push(context,
                      MaterialPageRoute(builder: (context) => AiDjMusicPlayer()));
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


