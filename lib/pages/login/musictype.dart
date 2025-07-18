import 'package:flutter/material.dart';
import 'package:websonix/pages/login/singer.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class MusictypePage extends StatefulWidget {
  final String email;
  final String userId; // Add userId parameter

  const MusictypePage({
    super.key,
    required this.email,
    required this.userId, // Add userId parameter
  });

  @override
  State<MusictypePage> createState() => _MusictypePageState();
}

class _MusictypePageState extends State<MusictypePage> {
  List<int> selectedGenres = [];
  final List<String> genres = [
    "Pop",
    "Rock",
    "Hip-Hop",
    "Jazz",
    "Classical",
    "Country",
    "Reggae",
    "Electronic",
    "Bollywood",
    "K-Pop",
    "Latin",
    "Afrobeats",
  ];

  @override
  void initState() {
    super.initState();
    // Check for existing preferences
    _loadExistingPreferences();
  }

  Future<void> _loadExistingPreferences() async {
    try {
      final cosmos = CosmosRestService(); // Use .env config
      print(
          '[DEBUG] Fetching preferences for id: \'${widget.userId}\' from preferences collection');
      final prefs = await cosmos.find('preferences', {'id': widget.userId});
      print('[DEBUG] Query result for preferences: ' + prefs.toString());
      if (prefs.isNotEmpty && prefs.first.containsKey('selectedGenres')) {
        List<dynamic> savedGenres = prefs.first['selectedGenres'];
        setState(() {
          selectedGenres = savedGenres
              .map((genre) => genres.indexOf(genre.toString()))
              .where((index) => index != -1)
              .toList();
        });
      }
    } catch (e) {
      print('[DEBUG] Error loading preferences: $e');
    }
  }

  Future<void> _savePreferences() async {
    if (selectedGenres.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select at least 5 music types")),
      );
      return;
    }
    try {
      final cosmos = CosmosRestService();
      print('[PREFERENCES] Saving preferences for id: ${widget.userId}');
      final prefsData = {
        'id': widget.userId,
        'selectedGenres': selectedGenres.map((index) => genres[index]).toList(),
        'email': widget.email,
      };
      // Always upsert (update or insert)
      await cosmos.updateOne('preferences', widget.userId, prefsData,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["${widget.userId}"]'
          });
      print('[PREFERENCES] Save successful.');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SingerPage(
            email: widget.email,
            userId: widget.userId,
          ),
        ),
      );
    } catch (e) {
      print('[PREFERENCES] Preferences save failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Preferences save failed: $e")),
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
                "Choose at least 5 Music Types",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 20),
              GridView.builder(
                itemCount: genres.length,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(), // Disable scrolling
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final bool isSelected = selectedGenres.contains(index);

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          selectedGenres.remove(index);
                        } else {
                          selectedGenres.add(index);
                        }
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.all(8),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage("lib/assets/hindi music.png"),
                          fit: BoxFit.cover,
                          colorFilter: isSelected
                              ? ColorFilter.mode(Colors.black.withOpacity(0.5),
                                  BlendMode.darken)
                              : null,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        genres[index],
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: 20),
              Center(
                child: ElevatedButton(
                  onPressed:
                      selectedGenres.length >= 5 ? _savePreferences : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedGenres.length >= 5
                        ? Color(0xFFE817BB)
                        : Colors.grey,
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 12),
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
