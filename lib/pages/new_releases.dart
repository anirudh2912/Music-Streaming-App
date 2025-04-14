import 'package:flutter/material.dart';

class NewReleasesScreen extends StatefulWidget {
  const NewReleasesScreen({Key? key}) : super(key: key);

  @override
  State<NewReleasesScreen> createState() => _NewReleasesScreenState();
}

class _NewReleasesScreenState extends State<NewReleasesScreen> {
  String selectedFilter = 'Music'; // Default selected filter

  // Sample data for the new releases
  final List<Map<String, dynamic>> releases = [
    {
      'title': 'Dao Ulu Dao(From Shirman vs Shrimati)',
      'artist': 'Shreya Ghoshal, Papon, Indraadip, Dasgupta',
      'timeAgo': '12hr ago',
      'imageUrl': 'lib/assets/nature.png', 
    },
    {
      'title': 'Dao Ulu Dao(From Shirman vs Shrimati)',
      'artist': 'Shreya Ghoshal, Papon, Indraadip, Dasgupta',
      'timeAgo': '12hr ago',
      'imageUrl': 'lib/assets/nature.png',
    },
    {
      'title': 'Dao Ulu Dao(From Shirman vs Shrimati)',
      'artist': 'Shreya Ghoshal, Papon, Indraadip, Dasgupta',
      'timeAgo': '12hr ago',
      'imageUrl': 'lib/assets/nature.png',
    },
    {
      'title': 'Dao Ulu Dao(From Shirman vs Shrimati)',
      'artist': 'Shreya Ghoshal, Papon, Indraadip, Dasgupta',
      'timeAgo': '12hr ago',
      'imageUrl': 'lib/assets/nature.png',
    },
    {
      'title': 'Dao Ulu Dao(From Shirman vs Shrimati)',
      'artist': 'Shreya Ghoshal, Papon, Indraadip, Dasgupta',
      'timeAgo': '12hr ago',
      'imageUrl': 'lib/assets/nature.png',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 15, 9, 26), // Dark purple background
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 60,
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'New Release',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New Releases',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'The new releases from artist and shows and meetups.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    _buildFilterChip('Music'),
                    SizedBox(width: 10),
                    _buildFilterChip('Album'),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: releases.length,
              itemBuilder: (context, index) {
                return _buildReleaseItem(releases[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = selectedFilter == label;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = label;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildReleaseItem(Map<String, dynamic> release) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  release['imageUrl'],
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  // If you don't have the actual image, use a placeholder
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 64,
                      height: 64,
                      color: Colors.grey.shade800,
                      child: Icon(Icons.music_note, color: Colors.white),
                    );
                  },
                ),
              ),
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add,
                    size: 16,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      release['timeAgo'],
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                    Icon(
                      Icons.more_vert,
                      color: Colors.white60,
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  release['title'],
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2),
                Text(
                  release['artist'],
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.pink,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.play_arrow,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}