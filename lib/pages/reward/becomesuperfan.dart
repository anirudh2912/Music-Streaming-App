import 'package:flutter/material.dart';
import 'package:websonix/components/customdrawer.dart';
import 'package:websonix/pages/buy_superfan/superfandescription.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/pages/artist_details.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BecomesuperfanPage extends StatefulWidget {
  const BecomesuperfanPage({super.key});

  @override
  State<BecomesuperfanPage> createState() => _BecomesuperfanPageState();
}

class _BecomesuperfanPageState extends State<BecomesuperfanPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int? selectedArtistIndex;
  List<_ArtistDisplayData> artists = [];
  bool isLoading = true;
  List<String> userSuperfanIds = [];
  late CosmosRestService cosmosRestService;

  @override
  void initState() {
    super.initState();
    cosmosRestService = CosmosRestService();
    _fetchUserSuperfansAndArtists();
  }

  Future<void> _fetchUserSuperfansAndArtists() async {
    setState(() { isLoading = true; });
    // Fetch user superfans from Cosmos DB
    final user = await FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        // First, try to get from the superfans collection (more complete data)
        try {
          final superfanDoc = await cosmosRestService.findOne('superfans', user.uid);
          if (superfanDoc != null && superfanDoc['artistIds'] != null) {
            var artistIdsRaw = superfanDoc['artistIds'] ?? [];
            userSuperfanIds = List<String>.from((artistIdsRaw as List).where((id) => id != null));
            print('=== DEBUG: Superfans collection data ===');
            print('User ID: ${user.uid}');
            print('Artist IDs from superfans collection: $userSuperfanIds');
            print('========================================');
          }
        } catch (e) {
          print('Error fetching from superfans collection: $e');
        }
        
        // Fallback to users collection if superfans collection doesn't have data
        if (userSuperfanIds.isEmpty) {
          final userDoc = await cosmosRestService.findOne('users', user.uid);
          var superfansRaw = userDoc?['superfans'] ?? [];
          userSuperfanIds = List<String>.from((superfansRaw as List).where((id) => id != null));
          print('=== DEBUG: User superfans from Cosmos (fallback) ===');
          print('User ID: ${user.uid}');
          print('Raw superfans: $superfansRaw');
          print('Filtered superfans: $userSuperfanIds');
          print('========================================');
        }
      } catch (e) {
        print('Error fetching user superfans from Cosmos: $e');
        userSuperfanIds = [];
      }
    }
    // Fetch all artists as before
    await _fetchArtistsFromNFTsAndProfiles();
  }

  Future<void> _fetchArtistsFromNFTsAndProfiles() async {
    try {
      // Step 1: Get all NFTs from Cosmos DB
      final nftsSnapshot = await cosmosRestService.find('nfts');
      // Step 2: Extract unique individual artist names (case-insensitive)
      final Set<String> usernames = {};
      for (final doc in nftsSnapshot) {
        String? username = doc['username'] ?? doc['artist'] ?? doc['artist_name'] ?? doc['properties']?['artist_name'] ?? doc['metadata']?['properties']?['artist_name'];
        if (username != null && username.isNotEmpty) {
          // Split by comma and trim each name
          username.split(',').map((name) => name.trim()).forEach((name) {
            if (name.isNotEmpty) {
              print('Extracted individual artist: "' + name + '"');
              usernames.add(name);
            }
          });
        } else {
          print('No artist username found in NFT doc: ' + doc['id']);
        }
      }
      print('Unique usernames extracted: ' + usernames.join(', '));
      
      // Step 3: Fetch all artist docs from Cosmos DB and build a map of lowercased usernames to artist data
      final artistsSnapshot = await cosmosRestService.find('artists');
      final Map<String, Map<String, dynamic>> artistMap = {};
      
      print('=== DEBUG: Artist Data from Cosmos ===');
      for (final doc in artistsSnapshot) {
        String? uname = doc['username'];
        if (uname != null && uname.isNotEmpty) {
          artistMap[uname.toLowerCase()] = {...doc, 'id': doc['id']};
          print('Artist: ${doc['username']} (ID: ${doc['id']})');
        }
      }
      print('Total artists found: ${artistsSnapshot.length}');
      print('Artists with usernames: ${artistMap.length}');
      print('=====================================');
      
      // Step 4: For each NFT username, find a case-insensitive match in artistMap
      List<_ArtistDisplayData> fetchedArtists = [];
      for (final username in usernames) {
        final artistData = artistMap[username.toLowerCase()];
        if (artistData != null) {
          fetchedArtists.add(_ArtistDisplayData(
            name: artistData['stageName'] ?? artistData['name'] ?? username,
            image: artistData['profilePicture'],
            docId: artistData['id'],
            artistData: artistData,
          ));
        } else {
          // Fallback: use username only
          fetchedArtists.add(_ArtistDisplayData(
            name: username,
            image: null,
            docId: username,
            artistData: {'username': username},
          ));
        }
      }
      print('Artists to be shown in grid: ' + fetchedArtists.map((a) => a.name).join(', '));
      
      // FIXED: Filter by artist document ID instead of username
      print('=== DEBUG: Filtering Process ===');
      List<_ArtistDisplayData> filteredArtists = fetchedArtists.where((artist) {
        // Get the artist document ID to match against superfans array
        String artistDocId = artist.docId;
        
        // Check if this artist is already in user's superfans
        bool isAlreadySuperfan = userSuperfanIds.contains(artistDocId);
        
        print('Checking artist: "${artist.name}"');
        print('  - Artist username: ${artist.artistData['username']}');
        print('  - Artist name: ${artist.name}');
        print('  - Artist ID: $artistDocId');
        print('  - Is in superfans: $isAlreadySuperfan');
        print('  - Will show in becomesuperfan: ${!isAlreadySuperfan}');
        print('  ---');
        
        // Only show artists whose document ID is NOT in userSuperfanIds
        return !isAlreadySuperfan;
      }).toList();
      
      print('Filtered artists (not subscribed): ' + filteredArtists.map((a) => a.name).join(', '));
      print('User superfans: ' + userSuperfanIds.join(', '));
      print('===============================');
      
      setState(() {
        artists = filteredArtists;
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

  void selectArtist(int index) {
    setState(() {
      selectedArtistIndex = index;
    });
  }

  Future<void> navigateToArtistDetails() async {
    if (selectedArtistIndex != null) {
      final artist = artists[selectedArtistIndex!];
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ArtistDetails(
            artistName: artist.name,
            artistImage: artist.image ?? '',
            artistData: artist.artistData,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select an artist first'),
          backgroundColor: Colors.red,
        ),
      );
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
                'lib/assets/logo_without bg.png',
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
                        text: 'Become a ',
                        style: TextStyle(fontSize: 25, color: Colors.white, fontWeight: FontWeight.w600),
                        children: <TextSpan>[
                          TextSpan(
                            text: 'SuperFan',
                            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600, color: Colors.yellow),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 10),
                    Text('Subscribe to your Favourite Artist & \nget exclusive contents in being a ', style: TextStyle(fontSize: 18, color: Colors.white)),
                    Text('SuperFan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.yellow)),
                    SizedBox(height: 20),
                    Text('Select your Favorite Artist', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Colors.white)),
                    SizedBox(height: 10),
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Your Favorite Artist', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 20)),
                          GridView.builder(
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: artists.length,
                            shrinkWrap: true,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                mainAxisExtent: 140, mainAxisSpacing: 5, crossAxisSpacing: 5, crossAxisCount: 3),
                            itemBuilder: (BuildContext context, int index) {
                              final artist = artists[index];
                              bool isSelected = selectedArtistIndex == index;
                              // Robust null/type checks for image and name
                              String displayName = (artist.name != null && artist.name is String && (artist.name as String).isNotEmpty)
                                  ? artist.name as String
                                  : '?';
                              String? img = (artist.image != null && artist.image is String && (artist.image as String).isNotEmpty)
                                  ? artist.image as String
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
                                onTap: () => selectArtist(index),
                                child: Container(
                                  child: Column(
                                    children: [
                                      Container(
                                        decoration: isSelected
                                            ? BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(color: Colors.yellow, width: 3),
                                              )
                                            : null,
                                        child: img != null
                                            ? CircleAvatar(
                                                radius: isSelected ? 47 : 50,
                                                backgroundImage: avatarImage,
                                              )
                                            : CircleAvatar(
                                                radius: isSelected ? 47 : 50,
                                                backgroundColor: Colors.purple[200],
                                                child: Text(
                                                  displayName[0].toUpperCase(),
                                                  style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                      ),
                                      SizedBox(height: 5),
                                      Container(
                                        width: double.infinity,
                                        child: Text(
                                          displayName,
                                          style: TextStyle(color: isSelected ? Colors.yellow : Colors.white, fontSize: 12),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Text('Artist', style: TextStyle(color: Colors.grey, fontSize: 10)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          SizedBox(height: 20),
                          Center(
                            child: Container(
                                width: 331,
                                height: 44,
                                decoration: BoxDecoration(
                                    borderRadius: BorderRadiusDirectional.circular(44),
                                    gradient: LinearGradient(colors: [
                                      Color.fromRGBO(54, 33, 90, 1),
                                      Color.fromRGBO(116, 71, 192, 1)
                                    ])),
                                child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent),
                                    onPressed: navigateToArtistDetails,
                                    child: Center(
                                      child: Text(
                                        "Continue",
                                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
                                      ),
                                    ))),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ArtistDisplayData {
  final String name;
  final String? image;
  final String docId;
  final Map<String, dynamic> artistData;
  _ArtistDisplayData({required this.name, this.image, required this.docId, required this.artistData});
}
