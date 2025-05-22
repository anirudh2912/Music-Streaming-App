import 'package:flutter/material.dart';
import 'package:websonix/components/artist_bio.dart';
import 'package:websonix/components/artist_crowdfunding.dart';
import 'package:provider/provider.dart';
import 'package:websonix/pages/buy_superfan/superfandescription.dart';
import 'package:websonix/providers/music_player_provider.dart';

class ArtistDetails extends StatefulWidget {
  final String artistName;
  final String artistImage;
  final Map<String, dynamic> artistData; // Keep this for future use

  const ArtistDetails({
    Key? key,
    required this.artistName,
    required this.artistImage,
    required this.artistData,
  }) : super(key: key);

  @override
  _ArtistDetailsState createState() => _ArtistDetailsState();
}

class _ArtistDetailsState extends State<ArtistDetails> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.artistName),
      ),
      body: Consumer<MusicPlayerProvider>(
        builder: (context, musicPlayer, child) {
          return SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 10.0,
              right: 10.0,
              top: 10.0,
              bottom: musicPlayer.currentSongName != null ? 90.0 : 10.0,
            ),
            child: Column(
              children: [
                // Row for Profile Image and Artist Name
                Row(
                  children: [
                    // Profile Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(50), // Circular image
                      child: Image.network(
                        widget.artistImage, // Use the artist image passed
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 80,
                            height: 80,
                            color: Colors.grey,
                            child: const Icon(Icons.error),
                          );
                        },
                      ),
                    ),
                    SizedBox(width: 12), // Spacing

                    // Artist Name
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Artist", // Add the "Artist" label
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            widget.artistName, // Use the artist name passed
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.verified,
                                  color: Colors.blue, size: 18),
                              SizedBox(width: 5),
                              Text(
                                "Verified Artist", // Add the "Verified Artist" label
                                style: TextStyle(
                                    color: Colors.white, fontSize: 14),
                              ),
                            ],
                          ),
                          SizedBox(height: 5), // Spacing
                          Row(
                            children: [
                              _buildButton("Tip Now", Icons.attach_money),
                              SizedBox(width: 8),
                              GestureDetector(
                                onTap :() {
                                 Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => SuperfandescriptionPage(image: widget.artistImage,),
                                  ), );
                                },
                                child: _buildButton("SuperFan", null)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20), // Spacing

                // Tabs for Bio and Crowdfunding
                Row(
                  children: [
                    _buildTab("Bio", 0),
                    const SizedBox(width: 16),
                    _buildTab("Crowdfunding", 1),
                    const SizedBox(width: 16),
                    _buildTab("Community", 2),
                  ],
                ),
                const SizedBox(height: 10),

                // Content Section
                if(selectedIndex == 0)
                    ArtistBio(
                        artistData: widget.artistData),
                if(selectedIndex == 1)         // Pass artistData here
                    ArtistCrowdfunding(),
                if(selectedIndex == 2)         // Pass artistData here
                    SongAnnouncementCard(),

              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTab(String text, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedIndex = index;
        });
      },
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white70,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          decoration: selectedIndex == index
              ? TextDecoration.underline
              : TextDecoration.none,
          decorationColor: Colors.white,
          decorationThickness: 2,
        ),
      ),
    );
  }

  Widget _buildButton(String text, IconData? icon) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.purple,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 16),
            SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
                color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  
}



class SongAnnouncementCard extends StatefulWidget {
  const SongAnnouncementCard({super.key});

  @override
  State<SongAnnouncementCard> createState() => _SongAnnouncementCardState();
}

class _SongAnnouncementCardState extends State<SongAnnouncementCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      color: const Color(0xFF25114D),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          // Header: Title & Time
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  "New Song is releasing Soon",
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  "12 hr ago",
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),

          // Song Image (tappable to expand/collapse)
          GestureDetector(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Image.asset(
              'lib/assets/dragons.jpg', // replace with your image path
              fit: BoxFit.cover,
              height: 200, // 🔧 Change image height here
              width: double.infinity,
            ),
          ),

          // Expanded Section (Comments + Input)
          AnimatedCrossFade(
            crossFadeState:
                _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                // Comments Title
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: const [
                      Text(
                        'Comments',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(width: 8),
                      Text(
                        '13.5k | 800 reacts',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      )
                    ],
                  ),
                ),

                // 🔧 Comment Card - Duplicate this for more comments
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        radius: 20,
                        backgroundImage: AssetImage('assets/user.jpg'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Alex Morgan',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            const Text(
                              '2m ago',
                              style: TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Just discovered this amazing track! What do you think?',
                              style: TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: const [
                                Icon(Icons.favorite_border, size: 18, color: Colors.white70),
                                SizedBox(width: 6),
                                Text('24', style: TextStyle(color: Colors.white)),
                                SizedBox(width: 16),
                                Icon(Icons.mode_comment_outlined, size: 18, color: Colors.white70),
                                SizedBox(width: 6),
                                Text('4', style: TextStyle(color: Colors.white)),
                                SizedBox(width: 16),
                                Icon(Icons.share, size: 18, color: Colors.white70),
                              ],
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        radius: 20,
                        backgroundImage: AssetImage('assets/user.jpg'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Alex Morgan',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            const Text(
                              '2m ago',
                              style: TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Just discovered this amazing track! What do you think?',
                              style: TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: const [
                                Icon(Icons.favorite_border, size: 18, color: Colors.white70),
                                SizedBox(width: 6),
                                Text('24', style: TextStyle(color: Colors.white)),
                                SizedBox(width: 16),
                                Icon(Icons.mode_comment_outlined, size: 18, color: Colors.white70),
                                SizedBox(width: 6),
                                Text('4', style: TextStyle(color: Colors.white)),
                                SizedBox(width: 16),
                                Icon(Icons.share, size: 18, color: Colors.white70),
                              ],
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Message Input Field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Write your message',
                              border: InputBorder.none,
                              hintStyle: TextStyle(color: Colors.purple),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(Icons.send, color: Colors.purple),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.purple),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
