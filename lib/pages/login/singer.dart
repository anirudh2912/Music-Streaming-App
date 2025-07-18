// singer.dart
import 'package:flutter/material.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class SingerPage extends StatefulWidget {
  final String email;
  final String userId;

  const SingerPage({
    super.key,
    required this.email,
    required this.userId,
  });

  @override
  State<SingerPage> createState() => _SingerPageState();
}

class _SingerPageState extends State<SingerPage> {
  List<int> selectedArtists = [];
  final List<String> artists = [
    "Artist 1",
    "Artist 2",
    "Artist 3",
    "Artist 4",
    "Artist 5",
    "Artist 6",
    "Artist 7",
    "Artist 8",
    "Artist 9",
    "Artist 10",
    "Artist 11",
    "Artist 12",
    "Artist 13",
    "Artist 14",
    "See More",
  ];

  Future<void> _saveSelectedArtists() async {
    try {
      final cosmos = CosmosRestService(); // Use .env config
      // Update the preferences document by id
      await cosmos.updateOne('preferences', widget.userId, {
        'selectedArtists':
            selectedArtists.map((index) => artists[index]).toList(),
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.userId}"]'
      });
      // After saving, check if both user and preferences exist, then go to homepage
      print(
          '[DEBUG] Fetching user for id: \'${widget.userId}\' from users collection');
      final user = await cosmos.findOne('users', widget.userId);
      print('[DEBUG] Query result for user: ' + user.toString());
      print(
          '[DEBUG] Fetching preferences for id: \'${widget.userId}\' from preferences collection');
      final prefs = await cosmos.findOne('preferences', widget.userId);
      print('[DEBUG] Query result for preferences: ' + prefs.toString());
      if (user != null && prefs != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const TabsScreen()),
        );
      } else {
        // fallback: just go to homepage
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const TabsScreen()),
        );
      }
    } catch (e) {
      print('[DEBUG] Error saving artists or fetching user/prefs: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saving artists failed: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 45),
              Text(
                "Choose your Favorite Artists",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 20),
              Container(
                height: MediaQuery.of(context).size.height,
                child: GridView.builder(
                  itemCount: artists.length,
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    mainAxisExtent: 130,
                    crossAxisCount: 3,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 20,
                  ),
                  itemBuilder: (BuildContext context, int index) {
                    final bool isSelected = selectedArtists.contains(index);

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          isSelected
                              ? selectedArtists.remove(index)
                              : selectedArtists.length < 15
                                  ? selectedArtists.add(index)
                                  : null;
                        });
                      },
                      child: Column(
                        children: [
                          CircleAvatar(
                            foregroundImage:
                                AssetImage("lib/assets/hindi music.png"),
                            radius: 50,
                            backgroundColor: isSelected
                                ? Colors.black.withOpacity(0.5)
                                : Colors.transparent,
                            child: isSelected
                                ? Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black.withOpacity(0.5),
                                    ),
                                    child: Center(
                                      child: Text(
                                        artists[index],
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          SizedBox(height: 8),
                          Text(
                            artists[index],
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 20),
              selectedArtists.length >= 5
                  ? Center(
                      child: ElevatedButton(
                        onPressed: _saveSelectedArtists,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFE817BB),
                          padding: EdgeInsets.symmetric(
                              horizontal: 40, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: Text(
                          "Continue",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  : SizedBox(),
            ],
          ),
        ),
      ),
    );
  }
}
