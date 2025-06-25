import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:websonix/components/pollwidget.dart';
import 'package:websonix/pages/live_rooms/gifts_screen.dart';
import 'package:websonix/pages/live_rooms/superchat_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:stream_video/stream_video.dart';

// Gift model
class SentGift {
  final String senderName;
  final String icon;
  final int coins;
  final String avatarText;
  final Color avatarColor;

  SentGift({
    required this.senderName,
    required this.icon,
    required this.coins,
    required this.avatarText,
    required this.avatarColor,
  });
}

// Chat message model
class ChatMessage {
  final String username;
  final String message;
  final List<String> emojis;
  final bool isSuperchat;
  final double? superchatAmount;
  final Timestamp? timestamp;

  ChatMessage({
    required this.username,
    required this.message,
    this.emojis = const [],
    this.isSuperchat = false,
    this.superchatAmount,
    this.timestamp,
  });
}

// Superchat model
class Superchat {
  final String username;
  final String message;
  final double amount;
  final String avatarText;
  final Color avatarColor;

  Superchat({
    required this.username,
    required this.message,
    required this.amount,
    required this.avatarText,
    required this.avatarColor,
  });
}

// Gift model
class Gift {
  final String icon;
  final int coins;

  Gift({required this.icon, required this.coins});
}

class LiveStreamScreen extends StatefulWidget {
  final stream_video.Call call;
  final bool isHost;

  const LiveStreamScreen({
    super.key,
    required this.call,
    required this.isHost,
  });

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen> {
  String _currentView = 'main';
  bool _fullscreen = false;
  final TextEditingController _chatController = TextEditingController();
  final List<ChatMessage> _chatMessages = [];
  bool _isLoading = false;
  bool _isCoHost = false;
  final List<Map<String, dynamic>> _activeGiftAnimations = [];
  final List<SentGift> _activeSentGifts = [];
  final List<Superchat> _activeSuperchats = [];

  int _coinBalance = 200;
  final List<Gift> _gifts = [
    Gift(icon: '😍', coins: 5),
    Gift(icon: '🤘', coins: 5),
    Gift(icon: '❤️', coins: 5),
    Gift(icon: '🎤', coins: 5),
    Gift(icon: '👑', coins: 5),
    Gift(icon: '🏆', coins: 5),
    Gift(icon: '🎁', coins: 10),
    Gift(icon: '💎', coins: 20),
    Gift(icon: '🚀', coins: 50),
    Gift(icon: '🌟', coins: 100),
    Gift(icon: '🔥', coins: 200),
    Gift(icon: '💰', coins: 500),
  ];
  final TextEditingController _superchatController = TextEditingController();
  final TextEditingController _superchatAmountController =
      TextEditingController();
  bool _isTransitioningToCoHost = false;
  stream_video.Call? _currentCall;

  @override
  void initState() {
    super.initState();
    _currentCall = widget.call;
    if (!widget.isHost) {
      widget.call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.disabled(),
      );
      FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.call.callCid.id)
          .update({'viewerCount': FieldValue.increment(1)});
      FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.call.callCid.id)
          .snapshots()
          .listen((snapshot) {
        if (snapshot.exists && snapshot.data()?['isLive'] == false) {
          _leaveRoom();
          Navigator.pop(context);
        }
      });
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        FirebaseFirestore.instance
            .collection('live_rooms')
            .doc(widget.call.callCid.id)
            .collection('participants')
            .doc(user.uid)
            .snapshots()
            .listen((snapshot) async {
          if (snapshot.exists &&
              snapshot.data()?['role'] == 'host' &&
              !_isCoHost) {
            // Enable camera/mic and switch UI
            await widget.call.setCameraEnabled(enabled: true);
            await widget.call.setMicrophoneEnabled(enabled: true);
            setState(() {
              _isCoHost = true;
            });
            // Optionally, switch to host UI if you have a separate screen
            // Navigator.pushReplacement(context, MaterialPageRoute(
            //   builder: (context) => HostLiveStreamScreen(call: widget.call, isHost: true),
            // ));
          }
        });
      }
      FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.call.callCid.id)
          .collection('gifts')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .listen((snapshot) {
        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data() as Map<String, dynamic>;
            setState(() {
              _activeGiftAnimations.add({
                'icon': data['icon'] ?? '🎁',
                'key': UniqueKey(),
              });
              Future.delayed(const Duration(seconds: 5), () {
                setState(() {
                  _activeGiftAnimations
                      .removeWhere((anim) => anim['key'] == change.doc.id);
                });
              });
            });
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _chatController.dispose();
    _superchatController.dispose();
    _superchatAmountController.dispose();
    _leaveRoom();
    super.dispose();
  }

  Future<void> _sendJoinRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final existingRequest = await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.call.callCid.id)
        .collection('join_requests')
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .get();

    if (existingRequest.docs.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Join request already sent.')),
      );
      return;
    }

    await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.call.callCid.id)
        .collection('join_requests')
        .add({
      'userId': user.uid,
      'username': user.displayName ?? 'Anonymous',
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.call.callCid.id)
        .collection('participants')
        .doc(user.uid)
        .set({
      'userId': user.uid,
      'role': 'viewer',
      'active': true,
      'timestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Join request sent.')),
    );
  }

  Future<void> _enableCoHost() async {
    if (_isCoHost) {
      debugPrint('Already a co-host, skipping');
      return;
    }

    // Request permissions
    final cameraStatus = await Permission.camera.request();
    final micStatus = await Permission.microphone.request();
    if (cameraStatus.isDenied || micStatus.isDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Camera and microphone permissions are required.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _isTransitioningToCoHost = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser!;
      debugPrint('Co-host leaving current call: ${_currentCall?.callCid.id}');
      await _currentCall?.leave();
      await Future.delayed(const Duration(
          milliseconds: 500)); // Brief delay for resource cleanup

      final client = StreamVideo.instance;
      final rejoinCall = client.makeCall(
        callType: StreamCallType.liveStream(),
        id: widget.call.callCid.id,
      );

      // Configure WebRTC tracks
      rejoinCall.connectOptions = CallConnectOptions(
        camera: cameraStatus.isGranted
            ? TrackOption.enabled()
            : TrackOption.disabled(),
        microphone: micStatus.isGranted
            ? TrackOption.enabled()
            : TrackOption.disabled(),
      );

      // Auto-grant permissions
      rejoinCall.onPermissionRequest = (permissionRequest) {
        rejoinCall.grantPermissions(
          userId: permissionRequest.user.id,
          permissions: permissionRequest.permissions.toList(),
        );
      };

      // Rejoin the call
      final createResult = await rejoinCall.getOrCreate(
        members: [MemberRequest(userId: user.uid, role: 'host')],
      );
      if (!createResult.isSuccess) {
        throw Exception('Failed to get call: ${createResult.toString()}');
      }

      final joinResult = await rejoinCall.join();
      if (joinResult.isSuccess) {
        // Request and enable tracks
        await rejoinCall.requestPermissions(
            [CallPermission.sendVideo, CallPermission.sendAudio]);
        await rejoinCall.setCameraEnabled(enabled: cameraStatus.isGranted);
        await rejoinCall.setMicrophoneEnabled(enabled: micStatus.isGranted);

        // Update state with the new call instance
        setState(() {
          _isCoHost = true;
          _isLoading = false;
          _isTransitioningToCoHost = false;
          _currentCall = rejoinCall; // Update the active call
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You are now a co-host!')),
        );
      } else {
        throw Exception('Failed to join call: ${joinResult.toString()}');
      }
    } catch (e) {
      debugPrint('Error enabling co-host: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to enable co-host: $e')),
      );
      setState(() {
        _isLoading = false;
        _isTransitioningToCoHost = false;
      });
    }
  }

  Future<void> _leaveRoom() async {
    // Decrement viewer count for non-hosts
    if (!widget.isHost) {
      await FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.call.callCid.id)
          .update({'viewerCount': FieldValue.increment(-1)});
    }
    // Mark room as not live if host leaves
    if (widget.isHost) {
      await FirebaseFirestore.instance
          .collection('live_rooms')
          .doc(widget.call.callCid.id)
          .update({'isLive': false});
    }
    await widget.call.leave();
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<bool> _onWillPop() async {
    if (_fullscreen) {
      setState(() {
        _fullscreen = false;
        _currentView = 'main';
      });
      await SystemChrome.setPreferredOrientations(
          [DeviceOrientation.portraitUp]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      return false;
    } else {
      await _leaveRoom();
      return true;
    }
  }

  void _openSuperchatList() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SuperchatScreen(
          superchats: _activeSuperchats,
          onAddSuperchat: _showSuperchatDialog,
        ),
      ),
    );
  }

  void _openGiftsList() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GiftsScreen(
          gifts: _activeSentGifts,
          onSendGift: () {
            Navigator.pop(context);
            setState(() {
              _currentView = 'gift';
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final videoHeight = screenWidth * 0.75;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: false,
          body: _fullscreen
              ? _buildFullscreenLayout(MediaQuery.of(context).size)
              : Column(
                  children: [
                    Container(
                      width: screenWidth,
                      height: videoHeight,
                      color: Colors.black,
                      child: _buildVideoStream(),
                    ),
                    if (_currentView == 'chat')
                      Expanded(child: _buildChatOverlay()),
                    if (_currentView == 'gift')
                      Expanded(child: _buildGiftOverlay()),
                    if (_currentView == 'main') _buildStreamInfoSection(false),
                    if (_currentView == 'payment')
                      Expanded(child: _buildPaymentScreen()),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildVideoStream() {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        StreamBuilder<stream_video.CallState>(
          key: ValueKey(
              '${widget.call.callCid.id}-$_isCoHost-${DateTime.now().millisecondsSinceEpoch}'),
          stream: widget.call.state.asStream(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final callState = snapshot.data!;
            final participantsWithVideo = callState.callParticipants
                .where((p) => p.videoTrack != null)
                .toList();
            final allParticipants = callState.callParticipants;

            // Dynamic layout
            if (participantsWithVideo.isEmpty) {
              return const Center(
                child: Text('No video streams',
                    style: TextStyle(color: Colors.white)),
              );
            } else if (participantsWithVideo.length == 1) {
              final participant = participantsWithVideo.first;
              return Stack(
                fit: StackFit.expand,
                children: [
                  stream_video.StreamVideoRenderer(
                    call: widget.call,
                    videoTrackType: stream_video.SfuTrackType.video,
                    participant: participant,
                  ),
                  _buildParticipantOverlay(participant, allParticipants),
                ],
              );
            } else if (participantsWithVideo.length == 2) {
              return Row(
                children: participantsWithVideo.map((participant) {
                  return Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        stream_video.StreamVideoRenderer(
                          call: widget.call,
                          videoTrackType: stream_video.SfuTrackType.video,
                          participant: participant,
                        ),
                        _buildParticipantOverlay(participant, allParticipants),
                      ],
                    ),
                  );
                }).toList(),
              );
            } else {
              // More than 2: grid
              return GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.0,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: participantsWithVideo.length,
                itemBuilder: (context, index) {
                  final participant = participantsWithVideo[index];
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      stream_video.StreamVideoRenderer(
                        call: widget.call,
                        videoTrackType: stream_video.SfuTrackType.video,
                        participant: participant,
                      ),
                      _buildParticipantOverlay(participant, allParticipants),
                    ],
                  );
                },
              );
            }
          },
        ),
        // Landscape toggle button (for both host and viewer)
        Positioned(
          top: 12,
          right: 12,
          child: FloatingActionButton(
            mini: true,
            backgroundColor: Colors.black.withOpacity(0.7),
            child: Icon(_fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                color: Colors.white),
            onPressed: () async {
              setState(() {
                _fullscreen = !_fullscreen;
              });
              if (_fullscreen) {
                await SystemChrome.setPreferredOrientations([
                  DeviceOrientation.landscapeLeft,
                  DeviceOrientation.landscapeRight,
                ]);
                await SystemChrome.setEnabledSystemUIMode(
                    SystemUiMode.immersiveSticky);
              } else {
                await SystemChrome.setPreferredOrientations(
                    [DeviceOrientation.portraitUp]);
                await SystemChrome.setEnabledSystemUIMode(
                    SystemUiMode.edgeToEdge);
              }
            },
          ),
        ),
        if (!widget.isHost && !_isCoHost)
          Positioned(
            bottom: 12,
            right: 60,
            child: FloatingActionButton(
              onPressed: _sendJoinRequest,
              mini: true,
              backgroundColor: Colors.blue,
              child: const Icon(Icons.person_add, color: Colors.white),
            ),
          ),
      ],
    );
  }

  Widget _buildFullscreenLayout(Size screenSize) {
    final videoWidth =
        _currentView == 'main' ? screenSize.width : screenSize.width * 0.7;
    final chatWidth = screenSize.width * 0.3;

    return Stack(
      children: [
        Row(
          children: [
            Container(
              width: videoWidth,
              height: screenSize.height,
              color: Colors.black,
              child: _buildVideoStream(),
            ),
            if (_currentView == 'chat' || _currentView == 'gift')
              Container(
                width: chatWidth,
                height: screenSize.height,
                color: Colors.grey[900],
                child: _currentView == 'chat'
                    ? _buildChatOverlay(isFullscreen: true)
                    : _buildGiftOverlay(isFullscreen: true),
              ),
          ],
        ),
        if (_currentView == 'main')
          Positioned(
            top: 16,
            right: 16,
            child: IconButton(
              icon:
                  const Icon(Icons.chat_bubble, color: Colors.white, size: 28),
              onPressed: () {
                setState(() {
                  _currentView = 'chat';
                });
              },
            ),
          ),
      ],
    );
  }

  Widget _buildStreamInfoSection(bool full) {
    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Arijit Singh',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        side: const BorderSide(color: Colors.white),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                      child: const Text(
                        'Share',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Join Arijit Singh for an unforgettable live session filled with soulful melodies, personal stories ...',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildInteractionButton(
                      image: 'lib/assets/super_chat.png',
                      text: 'Superchat',
                      onTap: () => _openSuperchatList(),
                    ),
                    _buildInteractionButton(
                      image: 'lib/assets/chat.png',
                      text: 'Chat',
                      onTap: () {
                        setState(() {
                          _currentView =
                              _currentView == 'chat' ? 'main' : 'chat';
                        });
                      },
                    ),
                    _buildInteractionButton(
                      image: 'lib/assets/gift.png',
                      text: 'Gift',
                      onTap: () => _openGiftsList(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  height: full ? 150 : 250,
                  child: SingleChildScrollView(
                    child: PollWidget(
                      question: "Which song you like the most?",
                      options: [
                        PollOption(
                            label: "Option 1",
                            percentage: 0.47,
                            color: Colors.green),
                        PollOption(
                            label: "Option 2",
                            percentage: 0.63,
                            color: Colors.cyan),
                        PollOption(
                            label: "Option 3",
                            percentage: 0.48,
                            color: Colors.blue),
                        PollOption(
                            label: "Option 4",
                            percentage: 0.68,
                            color: Colors.purple),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.black,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    height: 45,
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatController,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Chat here',
                              hintStyle: TextStyle(color: Colors.grey),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_upward,
                              color: Colors.grey),
                          onPressed: _sendChatMessage,
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {},
                          child: Image.asset(
                            'lib/assets/smiley_sc.png',
                            width: 24,
                            height: 24,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _currentView =
                                  _currentView == 'gift' ? 'main' : 'gift';
                            });
                          },
                          child: Image.asset(
                            'lib/assets/gift.png',
                            width: 24,
                            height: 24,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatOverlay({bool isFullscreen = false}) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Live Chat',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.black, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      _currentView = 'main';
                    });
                  },
                ),
              ],
            ),
          ),
          Container(
            height: 32,
            color: Colors.white,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.only(left: 8),
                  child: const Text('💰', style: TextStyle(fontSize: 14)),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        ..._activeSuperchats.map((superchat) => Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: _buildCompactSuperchatBubble(
                                CircleAvatar(
                                  backgroundColor: superchat.avatarColor,
                                  radius: 10,
                                  child: Text(
                                    superchat.avatarText,
                                    style: const TextStyle(fontSize: 8),
                                  ),
                                ),
                                superchat.amount.toStringAsFixed(2),
                              ),
                            )),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _showSuperchatDialog,
                  child: Container(
                    margin: const EdgeInsets.only(left: 2),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.amber),
                    ),
                    child: const Icon(Icons.add, color: Colors.amber, size: 14),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          if (_activeSentGifts.isNotEmpty)
            Container(
              height: 48,
              color: Colors.white,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.only(left: 8),
                    child: const Text('🎁', style: TextStyle(fontSize: 16)),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: () {
                          final gifts = _activeSentGifts.toList();
                          gifts.sort((a, b) => a.coins.compareTo(b.coins));
                          return gifts
                              .map<Widget>((gift) => Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: _buildCompactGiftBubble(
                                      CircleAvatar(
                                        backgroundColor: gift.avatarColor,
                                        radius: 12,
                                        child: Text(
                                          gift.avatarText,
                                          style: const TextStyle(fontSize: 9),
                                        ),
                                      ),
                                      gift.icon,
                                      gift.coins.toString(),
                                    ),
                                  ))
                              .toList();
                        }(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_activeSuperchats.isNotEmpty || _activeSentGifts.isNotEmpty)
            const Divider(height: 1, thickness: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('live_rooms')
                  .doc(widget.call.callCid.id)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!.docs;
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: messages.length,
                  reverse: true,
                  itemBuilder: (context, index) {
                    final messageData =
                        messages[index].data() as Map<String, dynamic>;
                    final message = ChatMessage(
                      username: messageData['username'] ?? 'Anonymous',
                      message: messageData['message'],
                      isSuperchat: messageData['isSuperchat'] ?? false,
                      superchatAmount:
                          messageData['superchatAmount']?.toDouble(),
                      timestamp: messageData['timestamp'],
                    );
                    return message.isSuperchat
                        ? _buildSuperchatMessage(message)
                        : _buildChatMessage(message);
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.black,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatController,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Chat here',
                              hintStyle: TextStyle(color: Colors.grey),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 4),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_upward,
                              color: Colors.grey, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: _sendChatMessage,
                        ),
                        const SizedBox(width: 4),
                        CircleAvatar(
                          backgroundColor: Colors.amber,
                          radius: 14,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.emoji_emotions,
                                color: Colors.black, size: 14),
                            onPressed: () {},
                          ),
                        ),
                        const SizedBox(width: 6),
                        CircleAvatar(
                          backgroundColor: Colors.purple,
                          radius: 14,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.card_giftcard,
                                color: Colors.white, size: 14),
                            onPressed: () {
                              setState(() {
                                _currentView = 'gift';
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactSuperchatBubble(Widget avatar, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          avatar,
          const SizedBox(width: 2),
          Text(
            '\$$amount',
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactGiftBubble(Widget avatar, String icon, String coins) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.purple.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          avatar,
          const SizedBox(width: 2),
          Text(
            icon,
            style: const TextStyle(fontSize: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildGiftOverlay({bool isFullscreen = false}) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Send a Virtual Gift',
                  style: TextStyle(color: Colors.black, fontSize: 14),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '$_coinBalance',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 4),
                          Image.asset(
                            'lib/assets/coin.png',
                            width: 16,
                            height: 16,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_coinBalance == 0)
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _currentView = 'payment';
                          });
                        },
                        icon: const Icon(Icons.currency_exchange, size: 16),
                        label: const Text('Buy More'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[200],
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.85,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _gifts.length,
              itemBuilder: (context, index) {
                final gift = _gifts[index];
                return _buildGiftItem(gift);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pink,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 45),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              onPressed: () {
                setState(() {
                  _currentView = 'chat';
                });
              },
              child: const Text('CLOSE',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuperchatDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return SingleChildScrollView(
          child: AlertDialog(
            title:
                const Text('Send a Superchat', style: TextStyle(fontSize: 16)),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            content: SizedBox(
              width: double.minPositive,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _superchatController,
                    decoration: const InputDecoration(
                      hintText: 'Your special message',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _superchatAmountController,
                    decoration: const InputDecoration(
                      hintText: 'Amount (\$)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.attach_money),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  _sendSuperchat();
                  Navigator.pop(context);
                },
                child: const Text('Send'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _sendChatMessage() async {
    if (_chatController.text.trim().isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    final username = user?.displayName ?? 'Anonymous';

    await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.call.callCid.id)
        .collection('messages')
        .add({
      'username': username,
      'message': _chatController.text.trim(),
      'isSuperchat': false,
      'timestamp': FieldValue.serverTimestamp(),
    });

    setState(() {
      _chatController.clear();
    });
  }

  void _sendSuperchat() async {
    if (_superchatController.text.trim().isEmpty ||
        _superchatAmountController.text.trim().isEmpty) return;
    double? amount = double.tryParse(_superchatAmountController.text.trim());
    if (amount == null) return;
    final user = FirebaseAuth.instance.currentUser;
    final username = user?.displayName ?? 'Anonymous';
    final List<Color> avatarColors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.purple,
      Colors.orange,
      Colors.teal,
      Colors.pink,
      Colors.indigo
    ];
    final avatarColor =
        avatarColors[DateTime.now().millisecond % avatarColors.length];

    await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.call.callCid.id)
        .collection('messages')
        .add({
      'username': username,
      'message': _superchatController.text.trim(),
      'isSuperchat': true,
      'superchatAmount': amount,
      'timestamp': FieldValue.serverTimestamp(),
    });

    setState(() {
      _activeSuperchats.add(
        Superchat(
          username: username,
          message: _superchatController.text.trim(),
          amount: amount,
          avatarText: username[0].toUpperCase(),
          avatarColor: avatarColor,
        ),
      );
      if (_activeSuperchats.length > 10) {
        _activeSuperchats.removeAt(0);
      }
      _superchatController.clear();
      _superchatAmountController.clear();
      _currentView = 'chat';
    });
  }

  Widget _buildInteractionButton(
      {required String image,
      required VoidCallback onTap,
      required String text}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(image),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildChatMessage(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.blue,
            child: Text(message.username[0].toUpperCase()),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      message.username,
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (message.emojis.isNotEmpty) const SizedBox(width: 4),
                    ...message.emojis
                        .map((emoji) => Text(emoji,
                            style: const TextStyle(
                                fontSize: 16, color: Colors.black)))
                        .toList(),
                  ],
                ),
                Text(
                  message.message,
                  style: const TextStyle(color: Colors.black),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuperchatMessage(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[300],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.red,
                child: Text(message.username[0].toUpperCase()),
              ),
              const SizedBox(width: 8),
              Text(
                message.username,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '\$${message.superchatAmount!.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message.message,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildGiftItem(Gift gift) {
    return InkWell(
      onTap: () {
        if (_coinBalance < gift.coins) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Not enough coins! Buy more to continue.'),
              duration: Duration(seconds: 2),
            ),
          );
          return;
        }
        showDialog(
          context: context,
          builder: (context) {
            return AlertDialog(
                contentPadding: const EdgeInsets.all(16),
                backgroundColor: Colors.black,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      gift.icon,
                      style: const TextStyle(fontSize: 48),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${gift.coins} coins 🪙',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Send to your Artist',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(120, 36),
                      ),
                      onPressed: () async {
                        final user = FirebaseAuth.instance.currentUser;
                        final username = user?.displayName ?? 'Anonymous';
                        final List<Color> avatarColors = [
                          Colors.blue,
                          Colors.red,
                          Colors.green,
                          Colors.purple,
                          Colors.orange,
                          Colors.teal,
                          Colors.pink,
                          Colors.indigo
                        ];
                        final avatarColor = avatarColors[
                            DateTime.now().millisecond % avatarColors.length];

                        await FirebaseFirestore.instance
                            .collection('live_rooms')
                            .doc(widget.call.callCid.id)
                            .collection('gifts')
                            .add({
                          'senderName': username,
                          'icon': gift.icon,
                          'coins': gift.coins,
                          'avatarText': username[0].toUpperCase(),
                          'avatarColor': avatarColor.value,
                          'timestamp': FieldValue.serverTimestamp(),
                        });

                        setState(() {
                          _coinBalance -= gift.coins;
                          _activeSentGifts.add(
                            SentGift(
                              senderName: username,
                              icon: gift.icon,
                              coins: gift.coins,
                              avatarText: username[0].toUpperCase(),
                              avatarColor: avatarColor,
                            ),
                          );
                          if (_activeSentGifts.length > 10) {
                            _activeSentGifts.removeAt(0);
                          }
                          // Add to animations
                          _activeGiftAnimations.add({
                            'icon': gift.icon,
                            'key': UniqueKey(),
                            'timestamp': DateTime.now(),
                          });
                          // Remove after 5 seconds
                          Future.delayed(const Duration(seconds: 5), () {
                            setState(() {
                              _activeGiftAnimations.removeWhere((anim) =>
                                  anim['key'] ==
                                  _activeGiftAnimations.firstWhere(
                                      (a) => a['key'] == anim['key'])['key']);
                            });
                          });
                          _currentView = 'chat';
                        });
                        Navigator.of(context).pop();
                      },
                      child: const Text('Send'),
                    ),
                  ],
                ));
          },
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            gift.icon,
            style: const TextStyle(fontSize: 40),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${gift.coins} coins',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 4),
              Image.asset(
                'lib/assets/coin.png',
                width: 16,
                height: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentScreen() {
    return Container(
      decoration: const BoxDecoration(color: Colors.white),
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Your Coins Are Not Sufficient To Buy Sticker!",
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            const Text(
              "Buy Coins",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black),
            ),
            const SizedBox(height: 16),
            _buildCoinOfferCard(),
            const SizedBox(height: 10),
            const Text(
              "\$4 Saved",
              style: TextStyle(
                  color: Colors.pink,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
            const SizedBox(height: 10),
            _buildUPIOption(),
            const SizedBox(height: 10),
            const Text("UPI ID", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextFormField(
              style: const TextStyle(color: Colors.black),
              decoration: InputDecoration(
                hintText: "user@upihandle",
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "A UPI ID consists of your user ID and bank handle in the following format: user@upihandle",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _currentView = 'gift';
                    _coinBalance = 200;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                child: const Text(
                  "Complete Purchase",
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoinOfferCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Image.asset("lib/assets/coin_logo.png", height: 32),
          const SizedBox(width: 8),
          const Text("15",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          const Spacer(),
          const Text("\$4",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black)),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text(
                "\$8",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              SizedBox(height: 4),
              Chip(
                label: Text("50%off", style: TextStyle(color: Colors.white)),
                backgroundColor: Colors.red,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUPIOption() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.redAccent),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Image.asset("lib/assets/upi.png", height: 32),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("UPI app",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              Text("Pay securely using UPI app",
                  style: TextStyle(color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantOverlay(
    stream_video.CallParticipantState participant,
    List<stream_video.CallParticipantState> allParticipants,
  ) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isCurrentUser = participant.userId == currentUserId;
    final isVideoMissing = participant.videoTrack == null;

    // If video is missing, show reconnecting overlay and try to republish if current user
    if (isVideoMissing) {
      if (isCurrentUser) {
        // Try to republish
        widget.call.setCameraEnabled(enabled: true);
      }
      return Container(
        color: Colors.black.withOpacity(0.6),
        child: const Center(
          child: Text(
            'Reconnecting...',
            style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    // Otherwise, show name/role overlay
    return Positioned(
      bottom: 8,
      left: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          isCurrentUser
              ? (_isCoHost
                  ? 'Co-Host'
                  : widget.isHost
                      ? 'Host'
                      : 'You')
              : participant.userId,
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ),
    );
  }
}
