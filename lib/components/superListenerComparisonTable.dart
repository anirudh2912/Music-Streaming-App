import 'package:flutter/material.dart';

class ComparisonTable extends StatelessWidget {
  const ComparisonTable({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Table(
      
      border: TableBorder(
      top: BorderSide(color: Colors.white70),
      bottom: BorderSide(color: Colors.white70),
      horizontalInside: BorderSide(color: Colors.white70),
    ),
    columnWidths: {
      0: FlexColumnWidth(1),
      1: FlexColumnWidth(1),
      2: FlexColumnWidth(1),
    },
    children: [
      // Table Header
      TableRow(
            // decoration: BoxDecoration(color: Colors.purple),
            children: [
    Padding(
      padding: EdgeInsets.all(8),
      child: Text("What you'll get", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
    ),
    Padding(
      padding: EdgeInsets.all(8),
      child: Text("Free Plan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold,  fontSize: 16)),
    ),
    Padding(
      padding: EdgeInsets.all(8),
      child: Text("Super Plan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
    ),
            ],
      ),
      
      // Table Rows
            
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Music Library", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Curated Playlists", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Ad-Free Experienxce", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.close_rounded, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Audio Quality", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Standard", style: TextStyle(color: Colors.white,  fontSize: 16)),
            
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("High Quality", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Exclusive Releases", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.close_rounded, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Live Event Priority", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.close_rounded, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Offline Listening", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.close_rounded, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("NFT Ownership", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.close_rounded, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline,color: Colors.white,),
      ),
    ],
            ),
            TableRow(
    children: [
      Padding(
        padding: EdgeInsets.all(8),
        child: Text("Family Plan", style: TextStyle(color: Colors.white,  fontSize: 16)),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.close_rounded, color: Colors.white),
      ),
      Padding(
        padding: EdgeInsets.all(8),
        child: Icon(Icons.check_circle_outline, color: Colors.white),
      ),
    ],        ),
    ],
            );
  }
}
