import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class MoodSelector extends StatefulWidget {
  final Function(String) onMoodSelected; // Add the callback parameter

  MoodSelector({required this.onMoodSelected}); // Constructor with required callback

  @override
  _MoodSelectorState createState() => _MoodSelectorState();
}

class _MoodSelectorState extends State<MoodSelector> {
  int selectedIndex = 2; // Default selected mood

  final List<Map<String, dynamic>> moods = [
    {"name": "Happy", "image": "lib/assets/moods/happy.png"},
    {"name": "Happy", "image": "lib/assets/moods/vhappy.png"},
    {"name": "Neutral", "image": "lib/assets/moods/ok.png"},
    {"name": "Sad", "image": "lib/assets/moods/sad.png"},
    {"name": "Angry", "image": "lib/assets/moods/vsad.png"},
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: screenWidth,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(moods.length, (index) {
                  bool isSelected = index == selectedIndex;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedIndex = index;
                      });
                      widget.onMoodSelected(moods[index]["name"]); // Call the callback here
                    },
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      margin: EdgeInsets.symmetric(horizontal: 8),
                      width: isSelected ? 80 : 60,
                      height: isSelected ? 80 : 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        image: DecorationImage(
                          image: AssetImage(moods[index]["image"]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          SizedBox(height: 10),
          Text(
            moods[selectedIndex]["name"],
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
    );
  }
}