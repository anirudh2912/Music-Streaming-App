import 'package:flutter/material.dart';
import 'package:websonix/pages/reward/nft_description_page.dart';

class Superfan extends StatefulWidget {
  const Superfan({super.key});

  @override
  State<Superfan> createState() => _SuperfanState();
}

class _SuperfanState extends State<Superfan> {
  bool isLiked = true;
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: Text(
              "NFT Collections",
              style: TextStyle(
                  color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.pink : Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      isLiked = !isLiked;
                    });
                  },
                ),
                Text(
                  "Liked",
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 18),
                )
              ],
            ),
          ),
          SizedBox(
            height: 10,
          ),
          SizedBox(
              height: 182,
              child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap:
                      true, // Allows ListView to be constrained inside a Column
                  physics: BouncingScrollPhysics(),
                  itemCount: 8,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: EdgeInsets.only(right: 15),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                              height: 160,
                              width: 160,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                image: DecorationImage(
                                  image: AssetImage("lib/assets/nft/crookie.png"),
                                  fit: BoxFit.cover,
                                ),
                              )),
                          Text("Crookie Pass")
                        ],
                      ),
                    );
                  })),
          SizedBox(
            height: 15,
          ),
          Text(
            "Buy NFT Collections",
            style: TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(
            height: 10,
          ),
          SizedBox(
              height: 215,
              width: 800, // Adjust height as needed
              child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap:
                      true, // Allows ListView to be constrained inside a Column
                  physics: BouncingScrollPhysics(),
                  itemCount: 8,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: EdgeInsets.only(right: 15),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                              height: 160,
                              width: 160,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                image: DecorationImage(
                                  image: AssetImage("lib/assets/nft/dazed.png"),
                                  fit: BoxFit.cover,
                                ),
                              )),
                          Text("Crookie Pass"),
                          SizedBox(
                              width: 160,
                              height: 33,
                              child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const NftDescriptionPage(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    "Buy  \$0.99",
                                    style: TextStyle(color: Colors.black),
                                  )))
                        ],
                      ),
                    );
                  })),
          SizedBox(
            height: 15,
          ),
          ListTile(
            leading: Text(
              "My Collections",
              style: TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            trailing: TextButton(
                onPressed: () {},
                child: Text(
                  "View all",
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white,
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500
                  ),
                )),
          ),
          SizedBox(
            height: 10,
          ),
          SizedBox(
              height: 182,
              // width: 800, // Adjust height as needed
              child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap:
                      true, // Allows ListView to be constrained inside a Column
                  physics: BouncingScrollPhysics(),
                  itemCount: 8,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: EdgeInsets.only(right: 15),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                              height: 160,
                              width: 160,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                image: DecorationImage(
                                  image: AssetImage("lib/assets/nft/crookie.png"),
                                  fit: BoxFit.cover,
                                ),
                              )),
                          Text("Crookie Pass")
                        ],
                      ),
                    );
                  })),
        ],
      ),
    );
  }
}
