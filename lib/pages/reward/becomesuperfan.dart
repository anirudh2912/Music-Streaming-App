import 'package:flutter/material.dart';
import 'package:websonix/components/customdrawer.dart';
import 'package:websonix/pages/buy_superfan/superfandescription.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class BecomesuperfanPage extends StatefulWidget {
  const BecomesuperfanPage({super.key});

  @override
  State<BecomesuperfanPage> createState() => _BecomesuperfanPageState();
}

class _BecomesuperfanPageState extends State<BecomesuperfanPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int? selectedArtistIndex;

  // Example artist usernames for demo; replace with your real data source
  final List<String> artistUsernames = [
    'varunpadha',
    'salena_artist',
    'arijit',
    'taylor',
    'travis',
    'kendrick',
    'benny',
    'pritam'
  ];

  void selectArtist(int index) {
    setState(() {
      selectedArtistIndex = index;
    });
  }

  Future<void> navigateToArtistDetails() async {
    if (selectedArtistIndex != null) {
      String artistId = artistUsernames[selectedArtistIndex!];
      try {
        // Fetch artist data from CosmosRestService
        final cosmos = CosmosRestService();
        final artistData = await cosmos.queryCosmos(
          url: '/artists?username=${Uri.encodeComponent(artistId)}',
          method: 'GET',
        );
        final artist = (artistData is List && artistData.isNotEmpty)
            ? artistData.first
            : artistData;
        if (artist != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SuperfandescriptionPage(
                image: artist['profilePicture'] ?? 'lib/assets/singer.jpeg',
                artistName: artist['stageName'] ?? artistId,
                artistId: artistId,
                artistData: artist,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Artist data not found.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching artist data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      // Show message to select an artist first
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
          Text(
            'Premium',
            style: TextStyle(color: Colors.white),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: IconButton(
              icon: Icon(Icons.person, color: Colors.white),
              onPressed: () {
                _scaffoldKey.currentState?.openEndDrawer();
                print("pressed");
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Become a ',
                  style: TextStyle(
                      fontSize: 25,
                      color: Colors.white,
                      fontWeight: FontWeight.w600),
                  children: <TextSpan>[
                    TextSpan(
                      text: 'SuperFan',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w600,
                        color: Colors.yellow,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Subscribe to your Favourite Artist & \nget exclusive contents in being a ',
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
              Text(
                'SuperFan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.yellow,
                ),
              ),
              SizedBox(height: 20),
              Text(
                'Select your Favorite Artist',
                style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
              SizedBox(
                height: 10,
              ),
              Padding(
                padding: EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Your Favorite Artist",
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 20),
                    ),
                    SizedBox(
                        height: 140,
                        width: 500, // Adjust height as needed
                        child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            shrinkWrap: true,
                            physics: BouncingScrollPhysics(),
                            itemCount: 8,
                            itemBuilder: (context, index) {
                              bool isSelected = selectedArtistIndex == index;
                              return GestureDetector(
                                onTap: () => selectArtist(index),
                                child: Container(
                                  margin: EdgeInsets.only(right: 20),
                                  child: Column(
                                    children: [
                                      Container(
                                        decoration: isSelected
                                            ? BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.yellow,
                                                  width: 3,
                                                ),
                                              )
                                            : null,
                                        child: CircleAvatar(
                                          radius: isSelected ? 47 : 50,
                                          backgroundImage: AssetImage(
                                              'lib/assets/singer.jpeg'),
                                        ),
                                      ),
                                      SizedBox(height: 5),
                                      Text(
                                        'Salena',
                                        style: TextStyle(
                                            color: isSelected
                                                ? Colors.yellow
                                                : Colors.white,
                                            fontSize: 12),
                                      ),
                                      Text(
                                        'Artist',
                                        style: TextStyle(
                                            color: Colors.grey, fontSize: 10),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            })),
                    GridView.builder(
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: 8,
                      shrinkWrap: true,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          mainAxisExtent: 140,
                          mainAxisSpacing: 5,
                          crossAxisSpacing: 5,
                          crossAxisCount: 3),
                      itemBuilder: (BuildContext context, int index) {
                        // Offset the index by 8 to create a different set of indices
                        int actualIndex = index + 8;
                        bool isSelected = selectedArtistIndex == actualIndex;
                        return GestureDetector(
                          onTap: () => selectArtist(actualIndex),
                          child: Container(
                            child: Column(
                              children: [
                                Container(
                                  decoration: isSelected
                                      ? BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.yellow,
                                            width: 3,
                                          ),
                                        )
                                      : null,
                                  child: CircleAvatar(
                                    radius: isSelected ? 47 : 50,
                                    backgroundImage:
                                        AssetImage('lib/assets/singer.jpeg'),
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Salena',
                                  style: TextStyle(
                                      color: isSelected
                                          ? Colors.yellow
                                          : Colors.white,
                                      fontSize: 12),
                                ),
                                Text(
                                  'Artist',
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 10),
                                ),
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
                              borderRadius:
                                  BorderRadiusDirectional.circular(44),
                              gradient: LinearGradient(colors: [
                                Color.fromRGBO(54, 33, 90, 1),
                                Color.fromRGBO(116, 71, 192, 1)
                              ])),
                          child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent),
                              onPressed: navigateToArtistDetails,
                              child: Center(
                                child: Text(
                                  "Continue",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600),
                                ),
                              ))),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
