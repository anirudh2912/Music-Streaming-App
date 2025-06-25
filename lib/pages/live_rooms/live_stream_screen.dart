import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'pollwidget.dart';
import 'gifts_screen.dart';
import 'superchat_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:stream_video/stream_video.dart';
import '../../components/chat_input.dart';
import 'floating_gift_picker.dart';
import 'virtual_gift_screen.dart';
import 'dart:math';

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
  final bool isGift;
  final String? giftIcon;
  final DateTime? removalTimestamp;

  ChatMessage({
    required this.username,
    required this.message,
    this.emojis = const [],
    this.isSuperchat = false,
    this.superchatAmount,
    this.timestamp,
    this.isGift = false,
    this.giftIcon,
    this.removalTimestamp,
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

  const LiveStreamScreen({super.key, required this.call, required this.isHost});

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen>
    with TickerProviderStateMixin {
  String _currentView = 'main';
  bool _fullscreen = false;
  final TextEditingController _chatController = TextEditingController();
  final List<ChatMessage> _chatMessages = [];
  bool _isLoading = false;
  bool _isCoHost = false;
  bool _hasEditAccess = false;
  final List<Map<String, dynamic>> _activeGiftAnimations = [];
  final List<SentGift> _activeSentGifts = [];
  final List<Superchat> _activeSuperchats = [];

  int _coinBalance = 200;
  final List<Gift> _gifts = [
    Gift(icon: 'assets/giftpack/applause.png', coins: 5),
    Gift(icon: 'assets/giftpack/bird2.png', coins: 5),
    Gift(icon: 'assets/giftpack/bird.png', coins: 5),
    Gift(icon: 'assets/giftpack/coffeemug.png', coins: 5),
    Gift(icon: 'assets/giftpack/djremix.png', coins: 5),
    Gift(icon: 'assets/giftpack/guitarhead.png', coins: 5),
    Gift(icon: 'assets/giftpack/guitar.png', coins: 5),
    Gift(icon: 'assets/giftpack/headset.png', coins: 5),
    Gift(icon: 'assets/giftpack/heart.png', coins: 5),
    Gift(icon: 'assets/giftpack/jazz.png', coins: 5),
    Gift(icon: 'assets/giftpack/musicbee.png', coins: 5),
    Gift(icon: 'assets/giftpack/mic.png', coins: 5),
    Gift(icon: 'assets/giftpack/orchestra.png', coins: 5),
    Gift(icon: 'assets/giftpack/piano.png', coins: 5),
    Gift(icon: 'assets/giftpack/playmusic.png', coins: 5),
    Gift(icon: 'assets/giftpack/shark.png', coins: 5),
    Gift(icon: 'assets/giftpack/simphony.png', coins: 5),
    Gift(icon: 'assets/giftpack/singing.png', coins: 5),
    Gift(icon: 'assets/giftpack/violin.png', coins: 5),
    Gift(icon: 'assets/giftpack/skull.png', coins: 5),
    Gift(icon: 'assets/giftpack/sloth.png', coins: 5),
    Gift(icon: 'assets/giftpack/taperecorder.png', coins: 5),
    Gift(icon: 'assets/giftpack/gramaphone.png', coins: 5),
    Gift(icon: 'assets/giftpack/yo.png', coins: 5),
  ];
  final TextEditingController _superchatController = TextEditingController();
  final TextEditingController _superchatAmountController =
      TextEditingController();
  bool _isTransitioningToCoHost = false;
  stream_video.Call? _currentCall;
  bool _showEmojiPicker = false;
  final GlobalKey _stickerKey = GlobalKey();
  bool _showGiftPicker = false;
  final List<ChatMessage> _localTimedMessages = [];

  // Add a queue for floating gift animations
  final List<Map<String, dynamic>> _giftAnimationQueue = [];
  Map<String, dynamic>? _currentFloatingGift;

  @override
  void initState() {
    super.initState();
    _currentCall = widget.call;
    _checkEditAccess();
    if (!widget.isHost) {
      widget.call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.disabled(),
      );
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
                      _activeGiftAnimations.removeWhere(
                        (anim) => anim['key'] == change.doc.id,
                      );
                    });
                  });
                });
              }
            }
          });
    }
    // Start periodic cleanup for timed messages
    _startTimedMessageCleanup();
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

    final existingRequest =
        await FirebaseFirestore.instance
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

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Join request sent.')));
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
          content: Text('Camera and microphone permissions are required.'),
        ),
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
      await Future.delayed(
        const Duration(milliseconds: 500),
      ); // Brief delay for resource cleanup

      final client = StreamVideo.instance;
      final rejoinCall = client.makeCall(
        callType: StreamCallType.liveStream(),
        id: widget.call.callCid.id,
      );

      // Configure WebRTC tracks
      rejoinCall.connectOptions = CallConnectOptions(
        camera:
            cameraStatus.isGranted
                ? TrackOption.enabled()
                : TrackOption.disabled(),
        microphone:
            micStatus.isGranted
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
        await rejoinCall.requestPermissions([
          CallPermission.sendVideo,
          CallPermission.sendAudio,
        ]);
        await rejoinCall.setCameraEnabled(enabled: cameraStatus.isGranted);
        await rejoinCall.setMicrophoneEnabled(enabled: micStatus.isGranted);

        // Update state with the new call instance
        setState(() {
          _isCoHost = true;
          _isLoading = false;
          _isTransitioningToCoHost = false;
          _currentCall = rejoinCall; // Update the active call
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('You are now a co-host!')));
      } else {
        throw Exception('Failed to join call: ${joinResult.toString()}');
      }
    } catch (e) {
      debugPrint('Error enabling co-host: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to enable co-host: $e')));
      setState(() {
        _isLoading = false;
        _isTransitioningToCoHost = false;
      });
    }
  }

  Future<void> _leaveRoom() async {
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
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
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
        builder:
            (context) => SuperchatScreen(
              superchats: _activeSuperchats,
              onAddSuperchat: _showSuperchatDialog,
            ),
      ),
    );
  }

  void _openGiftsList() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (context) => GiftsScreen(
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
    if (_isTransitioningToCoHost) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return WillPopScope(
      onWillPop: _onWillPop,
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              // Background Video/Content
              Positioned.fill(
                child:
                    _fullscreen ? _buildFullscreenView() : _buildMainLayout(),
              ),

              // Remove old _activeGiftAnimations random floating icons
              // Only use the new floating animation:
              if (_currentFloatingGift != null)
                Positioned.fill(
                  child: _FloatingGiftAnimation(
                    icon: _currentFloatingGift!['icon'],
                  ),
                ),

              // Floating Gift Picker
              if (_showGiftPicker)
                Positioned.fill(
                  child: FloatingGiftPicker(
                    gifts: _gifts,
                    onGiftConfirmed: (gift) {
                      _sendGift(gift);
                      setState(() {
                        _showGiftPicker = false;
                      });
                    },
                    onDismiss: () {
                      setState(() {
                        _showGiftPicker = false;
                      });
                    },
                  ),
                ),

              // Fullscreen UI (e.g. controls) can be added here
              if (_fullscreen)
                Positioned(
                  top: 16,
                  right: 16,
                  child: IconButton(
                    icon: const Icon(
                      Icons.fullscreen_exit,
                      color: Colors.white,
                    ),
                    onPressed: _toggleFullscreen,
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
          ),
        ),
      ),
    );
  }

  Widget _buildMainLayout() {
    return Column(
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.width * (9 / 16),
          width: MediaQuery.of(context).size.width,
          child: _buildLiveVideo(),
        ),
        Expanded(
          child:
              _currentView == 'main'
                  ? _buildDefaultView(false)
                  : _buildChatOverlay(),
        ),
      ],
    );
  }

  Widget _buildFullscreenView() {
    return _buildLiveVideo();
  }

  Widget _buildLiveVideo() {
    return StreamBuilder<CallState>(
      stream: widget.call.state.asStream(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final callState = snapshot.data!;
        final participants = callState.callParticipants;
        final currentUserId = FirebaseAuth.instance.currentUser?.uid;

        // Show all participants with video except the current viewer
        final participantsWithVideo =
            participants.where((p) => p.videoTrack != null).toList();

        if (participantsWithVideo.isEmpty) {
          return Container(
            color: Colors.black,
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.videocam_off, color: Colors.white, size: 48),
                  SizedBox(height: 16),
                  Text(
                    'No video streams',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'The host or co-hosts may have disabled their camera',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        } else if (participantsWithVideo.length == 1) {
          final participant = participantsWithVideo.first;
          return stream_video.StreamVideoRenderer(
            call: widget.call,
            videoTrackType: stream_video.SfuTrackType.video,
            participant: participant,
          );
        } else if (participantsWithVideo.length == 2) {
          return Row(
            children:
                participantsWithVideo.map((participant) {
                  return Expanded(
                    child: stream_video.StreamVideoRenderer(
                      call: widget.call,
                      videoTrackType: stream_video.SfuTrackType.video,
                      participant: participant,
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
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: participantsWithVideo.length,
            itemBuilder: (context, index) {
              final participant = participantsWithVideo[index];
              return stream_video.StreamVideoRenderer(
                call: widget.call,
                videoTrackType: stream_video.SfuTrackType.video,
                participant: participant,
              );
            },
          );
        }
      },
    );
  }

  Widget _buildDefaultView(bool full) {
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
                          horizontal: 16,
                          vertical: 8,
                        ),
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
                      image: 'assets/superchat.png',
                      text: 'Superchat',
                      onTap: () => _openSuperchatList(),
                    ),
                    _buildInteractionButton(
                      image: 'assets/chat.png',
                      text: 'Chat',
                      onTap: () {
                        setState(() {
                          _currentView =
                              _currentView == 'chat' ? 'main' : 'chat';
                        });
                      },
                    ),
                    _buildInteractionButton(
                      image: '', // No image, will use emoji
                      text: 'Virtual Gifts',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder:
                                (context) => VirtualGiftScreen(
                                  roomId: widget.call.callCid.id,
                                  availableGifts: _gifts,
                                ),
                          ),
                        );
                      },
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
                          color: Colors.green,
                        ),
                        PollOption(
                          label: "Option 2",
                          percentage: 0.63,
                          color: Colors.cyan,
                        ),
                        PollOption(
                          label: "Option 3",
                          percentage: 0.48,
                          color: Colors.blue,
                        ),
                        PollOption(
                          label: "Option 4",
                          percentage: 0.68,
                          color: Colors.purple,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SafeArea(
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom,
                        ),
                        child: ChatInput(
                          controller: _chatController,
                          onSend: () => _sendChatMessage(),
                          onEmojiTap:
                              () => setState(
                                () => _showEmojiPicker = !_showEmojiPicker,
                              ),
                          onGiftTap:
                              () => setState(() => _showGiftPicker = true),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatOverlay({bool isFullscreen = false}) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            reverse: true,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
                maxHeight: constraints.maxHeight,
              ),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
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
                            icon: const Icon(
                              Icons.close,
                              color: Colors.black,
                              size: 20,
                            ),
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
                            child: const Text(
                              '💰',
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                          Flexible(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                vertical: 2,
                                horizontal: 4,
                              ),
                              child: Wrap(
                                spacing: 4,
                                children: [
                                  ..._activeSuperchats.map(
                                    (superchat) => _buildCompactSuperchatBubble(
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
                                  ),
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
                              child: const Icon(
                                Icons.add,
                                color: Colors.amber,
                                size: 14,
                              ),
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
                              child: const Text(
                                '🎁',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                            Flexible(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 6,
                                ),
                                child: Wrap(
                                  spacing: 8,
                                  children: () {
                                    final gifts = _activeSentGifts.toList();
                                    gifts.sort(
                                      (a, b) => a.coins.compareTo(b.coins),
                                    );
                                    return gifts
                                        .map<Widget>(
                                          (gift) => _buildCompactGiftBubble(
                                            CircleAvatar(
                                              backgroundColor: gift.avatarColor,
                                              radius: 12,
                                              child: Text(
                                                gift.avatarText,
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                ),
                                              ),
                                            ),
                                            gift.icon,
                                            gift.coins.toString(),
                                          ),
                                        )
                                        .toList();
                                  }(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_activeSuperchats.isNotEmpty ||
                        _activeSentGifts.isNotEmpty)
                      const Divider(height: 1, thickness: 1),
                    Flexible(
                      child: Container(
                        color: Colors.white,
                        child: StreamBuilder<QuerySnapshot>(
                          stream:
                              FirebaseFirestore.instance
                                  .collection('live_rooms')
                                  .doc(widget.call.callCid.id)
                                  .collection('messages')
                                  .orderBy('timestamp', descending: true)
                                  .snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            final now = DateTime.now();
                            // Firestore messages
                            final messages =
                                snapshot.data!.docs.map((doc) {
                                  final messageData =
                                      doc.data() as Map<String, dynamic>;
                                  return ChatMessage(
                                    username:
                                        messageData['username'] ?? 'Anonymous',
                                    message: messageData['message'] ?? '',
                                    emojis: List<String>.from(
                                      messageData['emojis'] ?? [],
                                    ),
                                    isSuperchat:
                                        messageData['isSuperchat'] ?? false,
                                    superchatAmount:
                                        messageData['superchatAmount']
                                            ?.toDouble(),
                                    timestamp: messageData['timestamp'],
                                    isGift: messageData['isGift'] ?? false,
                                    giftIcon: messageData['giftIcon'],
                                    removalTimestamp:
                                        messageData['removalTimestamp']
                                            ?.toDate(),
                                  );
                                }).toList();
                            // Local timed messages (not yet in Firestore)
                            final localMessages =
                                _localTimedMessages
                                    .where(
                                      (msg) =>
                                          msg.removalTimestamp == null ||
                                          msg.removalTimestamp!.isAfter(now),
                                    )
                                    .toList();
                            // Merge and filter out expired
                            final allMessages =
                                [...localMessages, ...messages]
                                    .where(
                                      (msg) =>
                                          msg.removalTimestamp == null ||
                                          msg.removalTimestamp!.isAfter(now),
                                    )
                                    .toList();
                            allMessages.sort((a, b) {
                              final aTime =
                                  a.timestamp?.toDate() ??
                                  a.removalTimestamp ??
                                  DateTime.now();
                              final bTime =
                                  b.timestamp?.toDate() ??
                                  b.removalTimestamp ??
                                  DateTime.now();
                              return bTime.compareTo(aTime);
                            });
                            return ListView.builder(
                              padding: const EdgeInsets.all(8),
                              itemCount: allMessages.length,
                              reverse: true,
                              itemBuilder: (context, index) {
                                final message = allMessages[index];
                                if (message.isGift &&
                                    message.giftIcon != null) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        _isAssetPath(message.giftIcon!)
                                            ? Image.asset(
                                              message.giftIcon!,
                                              width: 32,
                                              height: 32,
                                              errorBuilder:
                                                  (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => Icon(
                                                    Icons.card_giftcard,
                                                    color: Colors.purple,
                                                    size: 32,
                                                  ),
                                            )
                                            : Text(
                                              message.giftIcon!,
                                              style: const TextStyle(
                                                fontSize: 32,
                                              ),
                                            ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${message.username} sent a gift!',
                                          style: const TextStyle(
                                            color: Colors.purple,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                                if (message.isSuperchat) {
                                  return _buildSuperchatMessage(message);
                                }
                                return _buildChatMessage(message);
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom,
                        ),
                        child: ChatInput(
                          controller: _chatController,
                          onSend: () => _sendChatMessage(),
                          onEmojiTap:
                              () => setState(
                                () => _showEmojiPicker = !_showEmojiPicker,
                              ),
                          onGiftTap:
                              () => setState(() => _showGiftPicker = true),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
          _isAssetPath(icon)
              ? Image.asset(icon, width: 32, height: 32)
              : Text(icon, style: const TextStyle(fontSize: 32)),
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
                        horizontal: 8,
                        vertical: 4,
                      ),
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
                          const Icon(
                            Icons.monetization_on,
                            color: Colors.amber,
                            size: 16,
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
                            horizontal: 8,
                            vertical: 4,
                          ),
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
                childAspectRatio: 1.0,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _gifts.length,
              itemBuilder: (context, index) {
                final gift = _gifts[index];
                return _buildGiftItem(gift);
              },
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
            title: const Text(
              'Send a Superchat',
              style: TextStyle(fontSize: 16),
            ),
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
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
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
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
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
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

  void _sendChatMessage({String? message, bool isEmoji = false}) async {
    String textToSend = message ?? _chatController.text.trim();
    if (textToSend.isEmpty && !isEmoji) return;
    final user = FirebaseAuth.instance.currentUser;
    final username = user?.displayName ?? 'Anonymous';
    await FirebaseFirestore.instance
        .collection('live_rooms')
        .doc(widget.call.callCid.id)
        .collection('messages')
        .add({
          'username': username,
          'message': isEmoji ? '' : textToSend,
          'emojis': isEmoji ? [textToSend] : [],
          'isSuperchat': false,
          'timestamp': FieldValue.serverTimestamp(),
        });
    if (!isEmoji) {
      setState(() {
        _chatController.clear();
      });
    }
  }

  void _sendSuperchat() async {
    if (_superchatController.text.trim().isEmpty ||
        _superchatAmountController.text.trim().isEmpty)
      return;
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
      Colors.indigo,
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
      _localTimedMessages.add(
        ChatMessage(
          username: username,
          message: _superchatController.text.trim(),
          isSuperchat: true,
          superchatAmount: amount,
          removalTimestamp: DateTime.now().add(const Duration(seconds: 10)),
        ),
      );
    });
  }

  Widget _buildInteractionButton({
    required String image,
    required VoidCallback onTap,
    required String text,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(bottom: 4),
            child:
                image.isNotEmpty
                    ? Image.asset(image, fit: BoxFit.contain)
                    : const Center(
                      child: Text('🎁', style: TextStyle(fontSize: 24)),
                    ),
          ),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  bool _isAssetPath(String path) {
    return path.startsWith('assets/') || path.startsWith('lib/assets/');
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
          Flexible(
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
                    ...message.emojis.map((emoji) {
                      if (_isAssetPath(emoji)) {
                        return Image.asset(emoji, width: 20, height: 20);
                      }
                      return Text(
                        emoji,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black,
                        ),
                      );
                    }).toList(),
                  ],
                ),
                if (message.message != null &&
                    _isAssetPath(message.message) &&
                    message.message.endsWith('.png'))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Image.asset(message.message, width: 40, height: 40),
                  )
                else if (message.message != null && message.message.isNotEmpty)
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
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.amber,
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
                  color: Colors.deepOrange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(message.message, style: const TextStyle(color: Colors.black)),
        ],
      ),
    );
  }

  Widget _buildGiftItem(Gift gift) {
    final isAsset = gift.icon.endsWith('.png');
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
            return Dialog(
              backgroundColor: Colors.black,
              child: Container(
                padding: const EdgeInsets.all(16),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 6),
                        ],
                      ),
                      padding: EdgeInsets.all(12),
                      child:
                          isAsset
                              ? Image.asset(gift.icon, width: 64, height: 64)
                              : Text(
                                gift.icon,
                                style: const TextStyle(fontSize: 100),
                              ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${gift.coins}',
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.monetization_on,
                          color: Colors.amber,
                          size: 20,
                        ),
                      ],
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
                      onPressed: () {
                        _sendGift(gift);
                        Navigator.of(context).pop();
                      },
                      child: const Text('Send'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              padding: EdgeInsets.all(8),
              child: SizedBox(
                width: 56,
                height: 56,
                child: Image.asset(gift.icon, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${gift.coins}',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.monetization_on,
                  color: Colors.amber,
                  size: 16,
                ),
              ],
            ),
          ],
        ),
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
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 16),
            _buildCoinOfferCard(),
            const SizedBox(height: 10),
            const Text(
              "\$4 Saved",
              style: TextStyle(
                color: Colors.pink,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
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
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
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
                    borderRadius: BorderRadius.circular(30),
                  ),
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
          const Text(
            "15",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const Spacer(),
          const Text(
            "\$4",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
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
              Text(
                "UPI app",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              Text(
                "Pay securely using UPI app",
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _fullscreen = !_fullscreen);
    if (_fullscreen) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  Future<void> _checkEditAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final participantDoc =
        await FirebaseFirestore.instance
            .collection('live_rooms')
            .doc(widget.call.callCid.id)
            .collection('participants')
            .doc(user.uid)
            .get();

    if (participantDoc.exists) {
      setState(() {
        _hasEditAccess = participantDoc.data()?['hasEditAccess'] ?? false;
      });
    }
  }

  void _showNextFloatingGift() {
    if (_currentFloatingGift != null || _giftAnimationQueue.isEmpty) return;
    setState(() {
      _currentFloatingGift = _giftAnimationQueue.removeAt(0);
    });
    Future.delayed(const Duration(seconds: 3), () {
      setState(() {
        _currentFloatingGift = null;
      });
      // Show next in queue
      if (_giftAnimationQueue.isNotEmpty) {
        Future.delayed(
          const Duration(milliseconds: 300),
          _showNextFloatingGift,
        );
      }
    });
  }

  void _startTimedMessageCleanup() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      final now = DateTime.now();
      setState(() {
        _localTimedMessages.removeWhere(
          (msg) =>
              msg.removalTimestamp != null &&
              msg.removalTimestamp!.isBefore(now),
        );
      });
      return mounted;
    });
  }

  Future<void> _sendGift(Gift gift) async {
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
      Colors.indigo,
    ];
    final avatarColor =
        avatarColors[DateTime.now().millisecond % avatarColors.length];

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
      _localTimedMessages.add(
        ChatMessage(
          username: username,
          message: '',
          isGift: true,
          giftIcon: gift.icon,
          removalTimestamp: DateTime.now().add(const Duration(seconds: 10)),
        ),
      );
      _giftAnimationQueue.add({'icon': gift.icon, 'key': UniqueKey()});
      if (_currentFloatingGift == null) {
        _showNextFloatingGift();
      }
    });
  }
}

class FloatingEmojiPicker extends StatelessWidget {
  final List<String> emojis;
  final void Function(String) onEmojiSelected;
  final VoidCallback onDismiss;
  const FloatingEmojiPicker({
    required this.emojis,
    required this.onEmojiSelected,
    required this.onDismiss,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.translucent,
            child: Container(width: 60, height: 220, color: Colors.transparent),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children:
                  emojis
                      .map(
                        (emoji) => GestureDetector(
                          onTap: () => onEmojiSelected(emoji),
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingGiftAnimation extends StatelessWidget {
  final String icon;
  const _FloatingGiftAnimation({required this.icon});
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(seconds: 3),
      builder: (context, value, child) {
        final bottom =
            40.0 + (screenHeight * 0.2) * (1 - value); // move up 20% of screen
        final opacity =
            value < 0.1
                ? value * 10
                : value > 0.8
                ? 1 - (value - 0.8) * 5
                : 1.0;
        return Positioned(
          left: MediaQuery.of(context).size.width / 2 - 32,
          bottom: bottom,
          child: Opacity(
            opacity: opacity,
            child:
                icon.endsWith('.png')
                    ? Image.asset(
                      icon,
                      width: 64,
                      height: 64,
                      errorBuilder:
                          (c, e, s) => Icon(
                            Icons.card_giftcard,
                            color: Colors.purple,
                            size: 64,
                          ),
                    )
                    : Text(icon, style: const TextStyle(fontSize: 64)),
          ),
        );
      },
    );
  }
}
