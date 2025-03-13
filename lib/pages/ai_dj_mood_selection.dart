
import 'package:flutter/material.dart';
import 'package:websonix/components/mood_selection.dart';
import 'package:websonix/pages/ai_dj_prompt.dart';

class MoodDJScreen extends StatefulWidget {
  @override
  _MoodDJScreenState createState() => _MoodDJScreenState();
}

class _MoodDJScreenState extends State<MoodDJScreen> {
  final List<Map<String, dynamic>> moods = [
    {'emoji': '😊', 'color': Colors.yellow},
    {'emoji': '😃', 'color': Colors.green},
    {'emoji': '😔', 'color': Colors.blue},
    {'emoji': '😑', 'color': Colors.purple},
    {'emoji': '😣', 'color': Colors.red},
  ];

  String? selectedMood;

  final List<Map<String, String>> songs = List.generate(
    5,
    (index) => {
      'title': 'On My Way',
      'artist': 'Alan Walker, Sabrina Carpenter, Farruko',
    },
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Select your mood",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row(
            //   mainAxisAlignment: MainAxisAlignment.spaceAround,
            //   children: moods.map((mood) {
            //     return GestureDetector(
            //       onTap: () {
            //         setState(() {
            //           selectedMood = mood['emoji'];
            //         });
            //       },
            //       child: Container(
            //         decoration: BoxDecoration(
            //           color: selectedMood == mood['emoji'] ? Colors.pink[200] : Colors.transparent,
            //           borderRadius: BorderRadius.circular(10),
            //         ),
            //         padding: EdgeInsets.all(8),
            //         child: Text(
            //           mood['emoji']!,
            //           style: TextStyle(fontSize: 30),
            //         ),
            //       ),
            //     );
            //   }).toList(),
            // ),

            MoodSelector(),
            SizedBox(height: 20),
            
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(context,
                    MaterialPageRoute(builder: (context) => MoodDJPromptScreen()));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                ),
                child: Text(
                  'Create DJ',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ),

            SizedBox(height: 20),
                        Text(
              "Sad DJ",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: songs.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    leading: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    title: Text(
                      songs[index]['title']!,
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    subtitle: Text(songs[index]['artist']!,style: TextStyle(color: Colors.grey[400]),),
                    trailing: Icon(Icons.play_arrow, color: Colors.blue, size: 30),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}


