import 'package:flutter/material.dart';

class ViewPlaylistFromPrompt extends StatefulWidget {
  const ViewPlaylistFromPrompt({super.key});

  @override
  State<ViewPlaylistFromPrompt> createState() => _ViewPlaylistFromPromptState();
}

class _ViewPlaylistFromPromptState extends State<ViewPlaylistFromPrompt> {
  bool _showRateUsCard = true;

  void _hideRateUsCard() {
    setState(() {
      _showRateUsCard = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Color.fromARGB(255, 28, 15, 50),
        body: Column(
          children: [
            // Back button at top left
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ),

            // Main Song Card
            Container(
              width: double.infinity,
              height: 200, // Reduced height to match image
              color: Color.fromARGB(255, 28, 15, 50), // Same as background
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'lib/assets/chaleya.png',
                    width: 150,
                    height: 193,
                  ),
                  Positioned(
                    right: 15,
                    bottom: 0,
                    child: CircleAvatar(
                      backgroundColor: Colors.deepPurple,
                      radius: 25,
                      child: Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView.builder(
                itemCount: 5,
                padding: EdgeInsets.zero,
                itemExtent: 52,
                itemBuilder: (context, index) {
                  return Container(
                    padding: EdgeInsets.zero,
                    margin: EdgeInsets.zero,
                    child: Row(
                      children: [
                        SizedBox(width: 8),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: Colors.grey[300],
                          ),
                        ),
                        SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'On My Way',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500),
                            ),
                            SizedBox(height: 1),
                            Text(
                              'Alan Walker, Sabrina Carpenter, Farruko',
                              style:
                                  TextStyle(color: Colors.white70, fontSize: 9),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Rate Us section - only show if _showRateUsCard is true
            if (_showRateUsCard)
              Container(
                margin: EdgeInsets.only(left: 16, right: 16, bottom: 16),
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Text(
                          'Rate Us',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 10),
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey),
                            color: Colors.grey[100],
                          ),
                          child: Text(
                            'Do you like the playlist',
                            style:
                                TextStyle(color: Colors.black54, fontSize: 12),
                          ),
                        ),
                        SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ...List.generate(
                                5,
                                (index) => Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 4),
                                      child: Icon(
                                        Icons.star,
                                        size: 24,
                                        color: index < 3
                                            ? Colors.amber
                                            : Colors.grey[400],
                                      ),
                                    ))
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _hideRateUsCard,
                        child: Icon(
                          Icons.close,
                          size: 20,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
