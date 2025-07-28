import 'package:flutter/material.dart';
import 'package:websonix/pages/login/singer.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class MusictypePage extends StatefulWidget {
  final String email;
  final String userId;

  const MusictypePage({
    super.key,
    required this.email,
    required this.userId,
  });

  @override
  State<MusictypePage> createState() => _MusictypePageState();
}

class _MusictypePageState extends State<MusictypePage> {
  List<int> selectedGenres = [];
  bool isLoading = true;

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
    _loadExistingPreferences();
  }

  Future<void> _loadExistingPreferences() async {
    try {
      final cosmos = CosmosRestService();
      final documentId = widget.userId;

      print('[MUSICTYPE] Loading existing preferences for id: $documentId');

      final prefsDoc = await cosmos.findOne(
        'preferences',
        documentId,
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$documentId"]'
        },
      );

      print('[MUSICTYPE] Preferences document: $prefsDoc');

      // Load existing selected genres if they exist
      if (prefsDoc != null && prefsDoc['selectedGenres'] != null) {
        final List<dynamic> savedGenres = prefsDoc['selectedGenres'];
        selectedGenres = savedGenres
            .map((genre) => genres.indexOf(genre.toString()))
            .where((index) => index != -1)
            .toList();
        print('[MUSICTYPE] Loaded ${selectedGenres.length} existing genres');
      } else {
        print('[MUSICTYPE] No existing genres found');
      }
    } catch (e) {
      print('[MUSICTYPE] Error loading preferences: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _savePreferences() async {
    if (selectedGenres.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select at least 5 music types")),
      );
      return;
    }

    final selectedGenreNames = selectedGenres.map((index) => genres[index]).toList();
    final documentId = widget.userId;
    final now = DateTime.now().toIso8601String();

    try {
      final cosmos = CosmosRestService();

      print('[MUSICTYPE] Updating preferences for id: $documentId');
      print('[MUSICTYPE] Selected genres: $selectedGenreNames');

      // Since document already exists, always use updateOne with $set
      await cosmos.updateOne(
        'preferences',
        documentId,
        {
          r'$set': {
            'selectedGenres': selectedGenreNames,
            'updatedAt': now,
          }
        },
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$documentId"]'
        },
      );

      print('[MUSICTYPE] Music preferences updated successfully');

      // Navigate to SingerPage
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SingerPage(
            email: widget.email,
            userId: widget.userId,
          ),
        ),
      );
    } catch (e) {
      print('[MUSICTYPE] Save failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to save music preferences. Please try again."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Color(0xFF1E102A),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 20),
              Text(
                'Loading music preferences...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100),
              Color(0xFF000000),
            ],
          ),
        ),
        child: SingleChildScrollView(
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
              SizedBox(height: 10),
              Text(
                "${selectedGenres.length} selected (need at least 5)",
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              SizedBox(height: 20),
              GridView.builder(
                itemCount: genres.length,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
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
                        border: isSelected
                            ? Border.all(color: Color(0xFFE817BB), width: 2)
                            : null,
                      ),
                      child: Text(
                        genres[index],
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Color(0xFFE817BB) : Colors.white),
                      ),
                    ),
                  );
                },
              ),
              SizedBox(height: 20),
              Center(
                child: ElevatedButton(
                  onPressed: selectedGenres.length >= 5 ? _savePreferences : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedGenres.length >= 5
                        ? Color(0xFFEC8136)
                        : Colors.grey,
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    selectedGenres.length >= 5
                        ? "Continue to Artists"
                        : "Select ${5 - selectedGenres.length} more",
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
      ),
    );
  }
}
