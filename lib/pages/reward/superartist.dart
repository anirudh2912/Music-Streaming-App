import 'package:flutter/material.dart';
import 'package:gradient_txt/gradient_text.dart';

class SuperartistPage extends StatefulWidget {
  const SuperartistPage({super.key});

  @override
  State<SuperartistPage> createState() => _SuperartistPageState();
}

class _SuperartistPageState extends State<SuperartistPage> {
  final List<Map<String, String>> artists = [
    {'name': 'Travis Scott', 'fans': '5.2M'},
    {'name': 'One Direction', 'fans': '8M'},
    {'name': 'A R Rahman', 'fans': '6M'},
    {'name': 'Arijit Singh', 'fans': '3.5M'},
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              SizedBox(height: 25,),
              Text(
                'My SuperArtists',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600),
              ),
              SizedBox(
                height: 25,
              ),
              ListView.builder(
                shrinkWrap: true,
                itemCount: artists.length,
                itemBuilder: (context, index) {
                  return Container(
                    margin: EdgeInsets.only(bottom: 17),
                    decoration: BoxDecoration(
                        border: Border(
                            bottom: BorderSide(
                                color: Color.fromRGBO(255, 255, 255, 0.25))),
                        borderRadius: BorderRadius.circular(15),
                        gradient: LinearGradient(colors: [
                          Color.fromRGBO(54, 33, 90, 1),
                          Color.fromRGBO(116, 71, 192, 1)
                        ])),
                    child: ListTile(
                      contentPadding: EdgeInsets.all(15),
                      title: Text(
                        '${artists[index]['name']} - ${artists[index]['fans']} fans',
                        style: TextStyle(
                            fontSize: 22,
                            color: Colors.white,
                            fontWeight: FontWeight.w700),
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color.fromRGBO(253, 182, 60, 1),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(10), // Rounded corners
                          ),
                        ),
                        onPressed: () {},
                        child: GradientText(
                            text: 'SuperFan',
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFD71944),
                                Color(0xFF5326C1),
                              ],
                            ),
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
