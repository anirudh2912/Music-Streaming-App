import 'package:flutter/material.dart';
import 'package:websonix/components/customdrawer.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/artist_details.dart'; // Added import for ArtistDetails

class _ArtistDisplayData {
  final String name;
  final String? image;
  final String docId;
  final Map<String, dynamic> artistData;
  _ArtistDisplayData({required this.name, this.image, required this.docId, required this.artistData});
}

class Yourartist extends StatefulWidget {
  const Yourartist({super.key});
  @override
  State<Yourartist> createState() => _YourartistState();
}

class _YourartistState extends State<Yourartist> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<_ArtistDisplayData> artists = [];
  bool isLoading = true;
  late CosmosRestService cosmosRestService;

  @override
  void initState() {
    super.initState();
    cosmosRestService = CosmosRestService();
    _fetchSuperfanArtists();
  }

  Future<void> _fetchSuperfanArtists() async {
    setState(() { isLoading = true; });
    final user = await FirebaseAuth.instance.currentUser;
    List<String> userSuperfanIds = [];
    if (user != null) {
      try {
        // First, try to get from the superfans collection (more complete data)
        try {
          final superfanDoc = await cosmosRestService.findOne('superfans', user.uid);
          if (superfanDoc != null && superfanDoc['artistIds'] != null) {
            var artistIdsRaw = superfanDoc['artistIds'] ?? [];
            userSuperfanIds = List<String>.from((artistIdsRaw as List).where((id) => id != null));
            print('=== DEBUG: Superartist - Superfans collection data ===');
            print('User ID: ${user.uid}');
            print('Artist IDs from superfans collection: $userSuperfanIds');
            print('=====================================================');
          }
        } catch (e) {
          print('Error fetching from superfans collection: $e');
        }
        
        // Fallback to users collection if superfans collection doesn't have data
        if (userSuperfanIds.isEmpty) {
          final userDoc = await cosmosRestService.findOne('users', user.uid);
          var superfansRaw = userDoc?['superfans'] ?? [];
          userSuperfanIds = List<String>.from((superfansRaw as List).where((id) => id != null));
          print('=== DEBUG: Superartist - User superfans from Cosmos (fallback) ===');
          print('User ID: ${user.uid}');
          print('Raw superfans: $superfansRaw');
          print('Filtered superfans: $userSuperfanIds');
          print('=====================================================');
        }
      } catch (e) {
        print('Error fetching user superfans from Cosmos: $e');
        userSuperfanIds = [];
      }
    }
    
    try {
      // Fetch artist profiles for these IDs from Cosmos DB
      final artistsSnapshot = await cosmosRestService.find('artists');
      List<_ArtistDisplayData> fetchedArtists = [];
      
      print('=== DEBUG: Superartist - Artist Data from Cosmos ===');
      print('Total artists in database: ${artistsSnapshot.length}');
      
      for (final doc in artistsSnapshot) {
        String? artistUsername = doc['username'];
        String artistDocId = doc['id'];
        print('Checking artist: "${artistUsername}" (ID: $artistDocId)');
        
        // FIXED: Check if this artist's document ID is in the user's superfans array
        bool isSuperfan = userSuperfanIds.contains(artistDocId);
        print('  - Artist ID: "$artistDocId"');
        print('  - User superfans: $userSuperfanIds');
        print('  - Is superfan: $isSuperfan');
        
        if (isSuperfan) {
          fetchedArtists.add(_ArtistDisplayData(
            name: doc['stageName'] ?? doc['name'] ?? doc['username'] ?? '',
            image: doc['profilePicture'],
            docId: doc['id'],
            artistData: {...doc, 'id': doc['id']}, // Ensure 'id' is set to Cosmos doc ID
          ));
          print('✓ FOUND superfan artist: $artistUsername (ID: $artistDocId)');
        } else {
          print('✗ NOT a superfan artist: $artistUsername (ID: $artistDocId)');
        }
      }
      
      print('Superfan artists found: ' + fetchedArtists.map((a) => a.name).join(', '));
      print('User superfans: ' + userSuperfanIds.join(', '));
      print('==================================================');
      
      setState(() {
        artists = fetchedArtists;
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching artists from Cosmos: $e');
      setState(() {
        artists = [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      endDrawer: Customdrawer(),
      appBar: AppBar(
        leadingWidth: 150,
        toolbarHeight: 70,
        backgroundColor: Color(0xFF140A20),
        leading: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
          child: Row(
            children: [
              Image.asset(
                'lib/assets/logo_white bg 1.png',
                fit: BoxFit.fitHeight, // Replace with your actual logo path
                // height: 30,
              ),
              Image.asset(
                'lib/assets/websonix.png',
                fit: BoxFit.contain, // Replace with your actual logo path
                height: 14,
              ),
            ],
          ),
        ),
        actions: [
          Text('Premium', style: TextStyle(color: Colors.white)),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: IconButton(
              icon: Icon(Icons.person, color: Colors.white),
              onPressed: () {
                _scaffoldKey.currentState?.openEndDrawer();
              },
            ),
          ),
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: 'Your ',
                        style: TextStyle(fontSize: 25, color: Colors.white, fontWeight: FontWeight.w600),
                        children: <TextSpan>[
                          TextSpan(
                            text: 'SuperArtist',
                            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600, color: Colors.yellow),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 10),
                    SizedBox(height: 20),
                    Text('Access your perks', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Colors.white)),
                    SizedBox(height: 10),
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Your Favorite Artist', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 20)),
                          SizedBox(height: 10),
                          GridView.builder(
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: artists.length,
                            shrinkWrap: true,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                mainAxisExtent: 120, mainAxisSpacing: 8, crossAxisSpacing: 8, crossAxisCount: 3),
                            itemBuilder: (BuildContext context, int index) {
                              final artist = artists[index];
                              String displayName = (artist.name.isNotEmpty) ? artist.name : '?';
                              String? img = (artist.image != null && artist.image is String && artist.image!.isNotEmpty)
                                  ? artist.image
                                  : null;
                              ImageProvider avatarImage;
                              if (img != null) {
                                if (img.startsWith('http')) {
                                  avatarImage = NetworkImage(img);
                                } else if (img.startsWith('ipfs://')) {
                                  avatarImage = NetworkImage(img.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/'));
                                } else {
                                  avatarImage = AssetImage('lib/assets/singer.jpeg');
                                }
                              } else {
                                avatarImage = AssetImage('lib/assets/singer.jpeg');
                              }
                              return GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ArtistDetails(
                                        artistName: artist.name,
                                        artistImage: artist.image ?? '',
                                        artistData: artist.artistData, // Now always includes 'id'
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 40,
                                        backgroundImage: avatarImage,
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        displayName,
                                        style: TextStyle(color: Colors.white, fontSize: 11),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Artist',
                                        style: TextStyle(color: Colors.grey, fontSize: 9),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                    SizedBox(height: 20), // Add bottom padding
                  ],
                ),
              ),
            ),
    );
  }
}
