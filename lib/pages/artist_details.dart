import 'package:flutter/material.dart';
import 'package:websonix/components/artist_bio.dart';
import 'package:websonix/components/artist_crowdfunding.dart';
import 'package:provider/provider.dart';
import 'package:websonix/pages/buy_superfan/superfandescription.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/pages/superfanscommunityscreen/sfcsscreen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'song_announcement_card.dart';

class ArtistDetails extends StatefulWidget {
  final String artistName; // stageName for display to users
  final String artistImage;
  final Map<String, dynamic> artistData; // Contains username, stageName, etc.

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
  bool isSuperFan = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkSuperFanStatus();
  }

  Future<void> _checkSuperFanStatus() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        
        if (userDoc.exists) {
          final superfans = List<String>.from(userDoc.data()?['superfans'] ?? []);
          final artistId = widget.artistData['username'] ?? '';
          setState(() {
            isSuperFan = superfans.contains(artistId);
            isLoading = false;
          });
        } else {
          setState(() {
            isSuperFan = false;
            isLoading = false;
          });
        }
      } else {
        setState(() {
          isSuperFan = false;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error checking SuperFan status: $e');
      setState(() {
        isSuperFan = false;
        isLoading = false;
      });
    }
  }

  void _handleSuperFanAction() {
    if (isSuperFan) {
      // Navigate to community screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SfcsScreen(artistId: widget.artistData['id'] ?? widget.artistData['username']),
        ),
      );
    } else {
      // Navigate to SuperFan description page
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SuperfandescriptionPage(
            image: widget.artistImage,
            artistName: widget.artistName,
            artistId: widget.artistData['username'] ?? '',
            artistData: widget.artistData,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.artistName), // Displays stageName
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
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: Image.network(
                        widget.artistImage,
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
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Artist",
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            widget.artistName, // Displays stageName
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
                                "Verified Artist",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 5),
                          Row(
                            children: [
                              _buildButton("Tip Now", Icons.attach_money),
                              SizedBox(width: 8),
                              GestureDetector(
                                onTap: _handleSuperFanAction,
                                child: _buildButton(
                                  isLoading 
                                    ? "Loading..." 
                                    : (isSuperFan ? "Already a SuperFan" : "SuperFan"), 
                                  null
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),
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
                if (selectedIndex == 0)
                  ArtistBio(artistData: widget.artistData),
                if (selectedIndex == 1) ArtistCrowdfunding(),
                if (selectedIndex == 2)
                  isSuperFan 
                    ? Center(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => SfcsScreen(artistId: widget.artistData['id'] ?? widget.artistData['username'])),
                            );
                          },
                          child: const Text(
                            'SFCS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.lock_outline, size: 48, color: Colors.purple),
                              SizedBox(height: 16),
                              Text(
                                "Become a SuperFan to access this community",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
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
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
