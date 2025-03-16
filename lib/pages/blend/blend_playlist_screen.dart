import 'package:flutter/material.dart';

class BlendPlaylistScreen extends StatelessWidget {
  const BlendPlaylistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 24, 8, 45),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 255, 255, 0),
        elevation: 0,
        toolbarHeight: 56, // Standard height
        leading: Container(
          margin: EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: MediaQuery.of(context).size.width,
            height: 120, // More compact height
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 255, 255, 0),
            ),
            child: Stack(
              fit: StackFit.expand, // Make stack fill the container
              alignment: Alignment.center,
              children: [
                // Background color for any potential gaps
                Container(color: const Color.fromARGB(255, 255, 255, 0)),

                // Image that stretches edge to edge
                Image.asset(
                  "lib/assets/blend_image.jpg",
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),

                // Centered text overlay
                Positioned(
                  top: 10,
                  child: Center(
                    child: const Text(
                      "Eliza + RB",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              "Your Blend Music For Eliza + RB",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.grey,
                  child: Icon(Icons.music_note, color: Colors.white),
                ),
                const SizedBox(width: 8),
                const Text(
                  "WebSoniX",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.share_outlined, color: Colors.white),
                  onPressed: () {},
                ),
                IconButton(
                  icon:
                      const Icon(Icons.download_outlined, color: Colors.white),
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  onPressed: () {},
                ),
                Spacer(),
                FloatingActionButton(
                  onPressed: () {},
                  shape: const CircleBorder(),
                  backgroundColor: Colors.blue,
                  mini: true,
                  child: const Icon(Icons.play_arrow, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(
                left: 10,
              ),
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
                        const SizedBox(width: 8),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Image.asset('lib/assets/arijit.jpg'),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text(
                              'Kasturi',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500),
                            ),
                            SizedBox(height: 1),
                            Text(
                              'Arijit singh, Pritam',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 9),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}