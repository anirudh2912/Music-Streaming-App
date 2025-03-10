import 'package:flutter/material.dart';

class SingerPage extends StatefulWidget {
  const SingerPage({super.key});

  @override
  State<SingerPage> createState() => _SingerPageState();
}

class _SingerPageState extends State<SingerPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 45,
              ),
              Text(
                "Choose your Favorite artist",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w600),
              ),
              SizedBox(
                height: 20,
              ),
              SizedBox(
                height: 41,
                child: SearchBar(
                  hintText: "Search here",
                  leading: Icon(Icons.search),
                  backgroundColor: WidgetStatePropertyAll(Colors.transparent),
                  side: WidgetStatePropertyAll(BorderSide(
                    color: Colors.white,
                  )),
                  shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11))),
                ),
              ),
              SizedBox(
                height: 25,
              ),
              GridView.builder(
                itemCount: 8,
                shrinkWrap: true,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    mainAxisExtent: 100,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 20,
                    crossAxisCount: 3),
                itemBuilder: (BuildContext context, int index) {
                  return index != 7
                      ? CircleAvatar(
                          foregroundImage:
                              AssetImage("lib/assets/hindi music.png"),
                          radius: 100,
                        )
                      : CircleAvatar(
                          backgroundColor: Color(0xFFE817BB),
                          child: Text(
                            "See More",
                            style: TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                                fontWeight: FontWeight.w600),
                          ),
                        );
                },
              ),
              SizedBox(
                height: 25,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
