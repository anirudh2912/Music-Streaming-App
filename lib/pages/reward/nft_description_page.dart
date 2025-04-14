import 'package:flutter/material.dart';
import 'package:readmore/readmore.dart';
import 'package:websonix/pages/buy_superfan/superfan_payment_screen.dart';
import 'package:websonix/pages/reward/nft_payment_screen.dart';

class NftDescriptionPage extends StatefulWidget {
  const NftDescriptionPage({super.key});

  @override
  State<NftDescriptionPage> createState() => _NftDescriptionPagePageState();
}

class _NftDescriptionPagePageState extends State<NftDescriptionPage> {
  List<String> text = [
    "Exclusive Content",
    "Live in Concert",
    "Special Performance",
    "Club Invite"
  ];
  bool isLiked = false;

  @override
  Widget build(BuildContext context) {
    // MediaQuery to get screen dimensions
    final Size screenSize = MediaQuery.of(context).size;

    // Calculate image size based on screen width
    // Making it responsive but with a maximum size
    final double imageSize =
        screenSize.width < 600 ? screenSize.width * 0.7 : 250.0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          "NFT Collection",
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Colors.white,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            height: imageSize,
                            width: imageSize,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              image: DecorationImage(
                                image: AssetImage("lib/assets/nft/dazed.png"),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 10,
                        ),
                        Text(
                          "Crookie Pass",
                          style: TextStyle(
                            fontSize: screenSize.width < 400 ? 18 : 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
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
                      Icon(Icons.reply, color: Colors.white),
                      SizedBox(
                        height: 40,
                      )
                    ],
                  )
                ],
              ),
              SizedBox(height: 5),
              Text(
                "Description",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              ReadMoreText(
                'The user interface of the app is quite interactive. I was able to navigate and make purchases seamlessly.Great job!',
                trimLines: 2,
                trimMode: TrimMode.Line,
                trimExpandedText: ' Less',
                trimCollapsedText: 'More',
                moreStyle: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white),
                lessStyle: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 10),
              Text(
                "Perks of holding this Collection",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.only(left: 10.0),
                child: ListView.builder(
                  physics: NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: text.length,
                  itemBuilder: (context, index) {
                    return _buildBulletPoint(text[index].toString());
                  },
                ),
              ),
              SizedBox(height: 20),
              Container(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NftPaymentScreen(
                            nftName: "Crookie Pass",
                            collectionName: "Dazed",
                            deliveryDate: "24th October 2025",
                            deliveryTime: "12:00 PM",
                            price: 34,
                            image: "lib/assets/nft/dazed.png",
                          ),
                        ));
                  },
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color.fromRGBO(192, 215, 255, 1),
                          Color.fromRGBO(201, 215, 255, 1),
                          Color.fromRGBO(223, 213, 248, 1),
                          Color.fromRGBO(246, 213, 244, 1),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(
                        vertical: screenSize.height * 0.015,
                        horizontal: screenSize.width * 0.05,
                      ),
                      child: Text(
                        "Get it Now",
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: screenSize.width < 400 ? 16 : 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Text(
            "• ",
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
