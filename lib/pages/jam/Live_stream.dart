import 'package:flutter/material.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;

/// A widget that manages and displays a voice live stream.
class VoiceLiveStreamView extends StatefulWidget {
  final stream_video.Call livestreamCall;
  final String roomId;
  final bool isHost;
  final String? hostId;

  const VoiceLiveStreamView({
    Key? key,
    required this.livestreamCall,
    required this.roomId,
    required this.isHost,
    this.hostId,
  }) : super(key: key);

  @override
  _VoiceLiveStreamViewState createState() => _VoiceLiveStreamViewState();
}

class _VoiceLiveStreamViewState extends State<VoiceLiveStreamView> {
  @override
  void initState() {
    super.initState();
    _initializeCall();
  }

  /// Initializes the call by joining it and setting up necessary listeners.
  Future<void> _initializeCall() async {
    final result = await widget.livestreamCall.join();
    if (result.isSuccess) {
      if (widget.isHost) {
        await widget.livestreamCall.goLive();
      }
    } else {
      // Handle the error appropriately
      debugPrint('Failed to join call: ${result.toString()}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to join call: ${result.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isHost ? 'Hosting Live Stream' : 'Viewing Live Stream'),
      ),
      body: Center(
        child: Text(widget.isHost
            ? 'You are live now.'
            : 'You are viewing the live stream.'),
      ),
    );
  }

  @override
  void dispose() {
    widget.livestreamCall.leave();
    super.dispose();
  }
}
