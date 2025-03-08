import 'package:flutter/material.dart';

class ArtistCrowdfunding extends StatelessWidget {
  const ArtistCrowdfunding({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            "SparkFund",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8),
      
          // Description with Read More
          RichText(
            text: TextSpan(
              style: TextStyle(color: Colors.white, fontSize: 16),
              children: [
                TextSpan(
                  text: "Fuel your dreams with SparkFund, a crowdfunding "
                      "platform that connects creators with ",
                ),
                TextSpan(
                  text: "Read More...",
                  style: TextStyle(
                    color: Colors.purpleAccent,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
      
          // Graph Image (Placeholder)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'lib/assets/graph.png', // Change to your actual asset image path
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(height: 16),
      
          // Graph Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _legendItem("Project 1", Colors.blue),
              _legendItem("Project 2", Colors.purple),
              _legendItem("Project 3", Colors.pinkAccent),
            ],
          ),
          SizedBox(height: 16),
      
          // Statistics Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statsItem("Amount Raised", "8%"),
              _statsItem("Depth Shares", "33%"),
              _statsItem("Numbers Packed", "83.02"),
            ],
          ),
          SizedBox(height: 16),
      
          // Support Now Button
          Text(
            "Support Now",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 16),
      
          // Progress Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: LinearProgressIndicator(
              value: 0.6,
              backgroundColor: Colors.white24,
              color: Colors.orange,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          SizedBox(height: 16),
      
          // Large Support Now Button
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.purple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                "Support Now",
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
    );
  }
}

Widget _legendItem(String text, Color color) {
  return Row(
    children: [
      Icon(Icons.circle, size: 12, color: color),
      SizedBox(width: 6),
      Text(text, style: TextStyle(color: Colors.white)),
    ],
  );
}


Widget _statsItem(String label, String value) {
  return Column(
    children: [
      Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          color: Colors.white,
          fontSize: 30,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
}
