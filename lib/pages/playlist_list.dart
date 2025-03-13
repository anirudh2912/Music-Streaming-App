import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:websonix/pages/create_playlist.dart';

class PlayListAddScreen extends StatefulWidget {
  @override
  _PlayListAddScreenState createState() => _PlayListAddScreenState();
}

class _PlayListAddScreenState extends State<PlayListAddScreen> {
  void navigateToCreatePlaylist(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CreatePlaylist()),
    );

    if (result == "Playlist Created") {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating, // Makes it float above UI
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16), // Adjust radius as needed
          ),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check,
                color: Colors.greenAccent,
              ),
              SizedBox(
                width: 10,
              ),
              Text(
                "Your playlist is succesfully created!",
                style: TextStyle(color: Colors.black),
              ),
            ],
          ),
          backgroundColor: Colors.white,
          duration: Duration(seconds: 2),
        ),
      );
      // Fluttertoast.showToast(msg: 'playlist created successfully',);
    }
  }

  List<bool> isSelected = [false, false, false, false, false];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0D021E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {},
        ),
        // title:
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('lib/assets/add_to_play.png',
                          height: 24), // Replace with your asset
                      SizedBox(width: 8),
                      Text("Make Playlist",
                          style: TextStyle(color: Colors.white, fontSize: 22)),
                    ],
                  ),
                  SizedBox(
                    height: 10,
                  ),
                  ElevatedButton(
                    onPressed: () {
                      navigateToCreatePlaylist(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xff532BD7),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text(
                      "Add Playlist",
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            Text("Saved", style: TextStyle(color: Colors.white, fontSize: 16)),
            ListTile(
              leading: Container(
                width: 50,
                height: 50,
                color: Colors.white,
              ),
              title: Text("Liked Song", style: TextStyle(color: Colors.white)),
              trailing: Checkbox(
                  value: isSelected[0],
                  onChanged: (value) {
                    setState(() {
                      isSelected[0] = value!;
                    });
                  }),
            ),
            SizedBox(height: 10),
            Text("Your Playlist",
                style: TextStyle(color: Colors.white, fontSize: 16)),
            Expanded(
              child: ListView.builder(
                itemCount: 4,
                itemBuilder: (context, index) {
                  return ListTile(
                    leading: Container(
                      width: 50,
                      height: 50,
                      color: Colors.grey,
                    ),
                    title: Text("On My Way",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text("Alan Walker, Sabrina Carpenter, Farruko",
                        style: TextStyle(color: Colors.grey)),
                    trailing: Checkbox(
                        value: isSelected[index + 1],
                        onChanged: (value) {
                          setState(() {
                            isSelected[index + 1] = value!;
                          });
                        }),
                  );
                },
              ),
            ),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  padding: EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                ),
                child: Text("Done",
                    style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
