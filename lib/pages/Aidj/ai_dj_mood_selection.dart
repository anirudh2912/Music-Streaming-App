import 'package:flutter/material.dart';
import 'package:websonix/components/mood_selection.dart';
import 'package:websonix/pages/Aidj/ai_dj_prompt.dart';

class MoodSelectionScreen extends StatefulWidget {
  const MoodSelectionScreen({super.key});

  @override
  _MoodSelectionScreenState createState() => _MoodSelectionScreenState();
}

class _MoodSelectionScreenState extends State<MoodSelectionScreen> {
  final List<Map<String, dynamic>> moods = [
    {'emoji': '😊', 'color': Colors.yellow},
    {'emoji': '😃', 'color': Colors.green},
    {'emoji': '😔', 'color': Colors.blue},
    {'emoji': '😑', 'color': Colors.purple},
    {'emoji': '😣', 'color': Colors.red},
  ];

  String? selectedMood;
  String? selectedSleepTime;

  final List<String> sleepTimeOptions = [
    '5 minutes',
    '10 minutes',
    '15 minutes',
    '30 minutes',
    '45 minutes',
    '60 minutes',
    'End of Track',
    'Turn off timer'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff36215A), Color(0xff7447C0)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Image.asset('lib/assets/dj.png')),
                SizedBox(height: 20),
                Center(
                  child: Text(
                    'AI DJ',
                    style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
                Center(
                  child: Text(
                    'Your mood your DJ',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                Center(
                  child: Text(
                    'Tell your mood and your favourite dj is set to play',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                ),
                SizedBox(height: 32),
                Text(
                  "Select your mood",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                MoodSelector(
                  onMoodSelected: (mood) {
                    setState(() {
                      selectedMood = mood;
                    });
                  },
                ),
                SizedBox(height: 32),
                Row(
                  children: [
                    Icon(Icons.access_time_rounded, color: Colors.pinkAccent),
                    SizedBox(width: 8),
                    Text(
                      "Select your sleep time",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Sleep time",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 8),
                      ...sleepTimeOptions
                          .map((time) => GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedSleepTime = time;
                                  });
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.white24,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    time,
                                    style: TextStyle(
                                      color: selectedSleepTime == time
                                          ? Colors.pinkAccent
                                          : Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ))
                          .toList(),
                    ],
                  ),
                ),
                SizedBox(height: 32),
                Center(
                  child: ElevatedButton(
                    onPressed: selectedMood != null && selectedSleepTime != null
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AIDJScreen(
                                  initialMood: selectedMood!,
                                  sleepTime: selectedSleepTime!,
                                ),
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pinkAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 60, vertical: 12),
                      minimumSize: Size(double.infinity, 50),
                    ),
                    child: Text(
                      'Got It',
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}