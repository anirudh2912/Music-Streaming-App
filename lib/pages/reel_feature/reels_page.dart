import 'package:flutter/material.dart';
import 'package:websonix/pages/reel_feature/reel_item.dart';
import 'package:websonix/pages/reel_feature/reel_model.dart';


class ReelsPage extends StatefulWidget {
  final List<ReelModel> reels;
  final int initialIndex;

  const ReelsPage({super.key, required this.reels, this.initialIndex = 0});

  @override
  _ReelsPageState createState() => _ReelsPageState();
}

class _ReelsPageState extends State<ReelsPage> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical, // Scroll vertically for reels
        itemCount: widget.reels.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          return ReelItem(videoPath: widget.reels[index].videoPath);
        },
      ),
    );
  }
}
