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
  bool isLoading = true;
  bool prefExists = false;

  final List<String> artists = [
    "Artist 1","Artist 2","Artist 3","Artist 4","Artist 5",
    "Artist 6","Artist 7","Artist 8","Artist 9","Artist 10",
    "Artist 11","Artist 12","Artist 13","Artist 14","See More",
  ];

  @override
  void initState() {
    super.initState();
    _fetchPreferences();
  }

  Future<void> _fetchPreferences() async {
    try {
      final cosmos = CosmosRestService();
      final documentId = widget.userId;

      print('[PREFERENCES] Fetching preferences for id: $documentId');

      final prefsDoc = await cosmos.findOne(
        'preferences',
        documentId,
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$documentId"]'
        },
      );

      print('[PREFERENCES] Fetch result: $prefsDoc');

      // Document exists if we get a valid response without error codes
      if (prefsDoc != null &&
          !prefsDoc.containsKey('code') &&
          !prefsDoc.containsKey('message') &&
          prefsDoc.containsKey('id')) {
        prefExists = true;
        final List<dynamic>? saved = prefsDoc['selectedArtists'];
        if (saved != null) {
          selectedArtists = saved
              .map((name) => artists.indexOf(name as String))
              .where((i) => i >= 0)
              .cast<int>()
              .toList();
        }
        print('[PREFERENCES] Found existing preferences with ${selectedArtists.length} artists');
      } else {
        prefExists = false;
        print('[PREFERENCES] No existing preferences - will create new document');
      }
    } catch (e) {
      print('[PREFERENCES] Error fetching preferences: $e');
      prefExists = false;
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _saveSelectedArtists() async {
    if (selectedArtists.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select at least 5 artists")),
      );
      return;
    }

    final names = selectedArtists.map((i) => artists[i]).toList();
    final documentId = widget.userId;
    final now = DateTime.now().toIso8601String();

    try {
      final cosmos = CosmosRestService();

      print('[PREFERENCES] Saving preferences for id: $documentId');
      print('[PREFERENCES] prefExists: $prefExists');
      print('[PREFERENCES] Will use: ${prefExists ? "UPDATE" : "INSERT"}');

      if (prefExists) {
        // Document exists - UPDATE it
        print('[PREFERENCES] UPDATING existing preferences');
        await cosmos.updateOne(
          'preferences',
          documentId,
          {
            r'$set': {
              'selectedArtists': names,
              'updatedAt': now,
            }
          },
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$documentId"]'
          },
        );
        print('[PREFERENCES] UPDATE completed successfully');
      } else {
        // Document doesn't exist - CREATE it
        print('[PREFERENCES] INSERTING new preferences document');
        await cosmos.insertOne(
          'preferences',
          {
            'id': documentId,
            'userId': widget.userId,
            'email': widget.email,
            'selectedArtists': names,
            'createdAt': now,
            'updatedAt': now,
          },
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$documentId"]'
          },
        );
        print('[PREFERENCES] INSERT completed successfully');
      }

      // Navigate to homepage
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TabsScreen()),
      );

    } catch (e) {
      print('[PREFERENCES] Save operation failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to save preferences. Please try again."),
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
                'Loading preferences...',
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
                "Choose your Favorite Artists",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w600),
              ),
              // Debug info
              Container(
                margin: EdgeInsets.only(top: 10),
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: prefExists ? Colors.blue.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: prefExists ? Colors.blue : Colors.green),
                ),
                child: Text(
                  prefExists ? 'Updating existing preferences' : 'Creating new preferences',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
              SizedBox(height: 10),
              Text(
                "Select at least 5 artists (${selectedArtists.length} selected)",
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              SizedBox(height: 20),
              GridView.builder(
                itemCount: artists.length,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisExtent: 130,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                ),
                itemBuilder: (ctx, i) {
                  final isSel = selectedArtists.contains(i);
                  return GestureDetector(
                    onTap: () => setState(() {
                      if (isSel) {
                        selectedArtists.remove(i);
                      } else if (selectedArtists.length < 15) {
                        selectedArtists.add(i);
                      }
                    }),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: isSel
                              ? Color(0xFFE817BB).withOpacity(0.3)
                              : Colors.grey.withOpacity(0.3),
                          foregroundImage: AssetImage("lib/assets/hindi music.png"),
                          child: isSel
                              ? Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xFFE817BB).withOpacity(0.7),
                                  ),
                                  child: Center(
                                    child: Icon(Icons.check, color: Colors.white, size: 30),
                                  ),
                                )
                              : null,
                        ),
                        SizedBox(height: 8),
                        Text(
                          artists[i],
                          style: TextStyle(
                            color: isSel ? Color(0xFFE817BB) : Colors.white,
                            fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
              SizedBox(height: 20),
              selectedArtists.length >= 5
                  ? Center(
                      child: ElevatedButton(
                        onPressed: _saveSelectedArtists,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFEC8136),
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
      ),
    );
  }
}
