import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class ReelItem extends StatefulWidget {
  final String videoPath;
  const ReelItem({super.key, required this.videoPath});

  @override
  _ReelItemState createState() => _ReelItemState();
}

class _ReelItemState extends State<ReelItem> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    // Load video from assets
    _controller = VideoPlayerController.asset(widget.videoPath)
      ..initialize().then((_) {
        setState(() {});
        _controller.play(); // Start playing when loaded
        _controller.setLooping(true); // Loop the video
      });
  }

  @override
  void dispose() {
    _controller.dispose(); // Clean up controller when widget is removed
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _controller.value.isInitialized
        ? Stack(
            children: [
              SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              ),
              // Add overlay controls if needed
              Positioned(
                bottom: 20,
                left: 20,
                child: Text(
                  '🔥 Your Reel',
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
            ],
          )
        : const Center(child: CircularProgressIndicator());
  }
}
