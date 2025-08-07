import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stream_video/stream_video.dart'; // Correct import
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'agenda_modal.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'dart:async'; // Added for Timer
import 'package:uuid/uuid.dart';

// Chat message model
class ChatMessage {
  final String username;
  final String message;
  final List<String> emojis;
  final bool isSuperchat;
  final double? superchatAmount;
  final DateTime? timestamp;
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

class HostLiveStreamScreen extends StatefulWidget {
  final Call call;
  final bool isHost;

  const HostLiveStreamScreen({
    super.key,
    required this.call,
    required this.isHost,
  });

  @override
  State<HostLiveStreamScreen> createState() => _HostLiveStreamScreenState();
}

class _HostLiveStreamScreenState extends State<HostLiveStreamScreen> {
  final List<Map<String, dynamic>> _activeGiftAnimations = [];
  bool _fullscreen = false;
  String _currentView = 'main';
  final TextEditingController _chatController = TextEditingController();
  final List<ChatMessage> _chatMessages = [];
  String? _agendaText;
  final CosmosRestService _cosmosService = CosmosRestService();
  Timer? _messagePollingTimer; // Add message polling timer
  List<ChatMessage> _cachedMessages = []; // Cache for messages

  @override
  void initState() {
    super.initState();
    // Ensure host camera and microphone are enabled
    widget.call.connectOptions = CallConnectOptions(
      camera: TrackOption.enabled(),
      microphone: TrackOption.enabled(),
    );

    // Start message polling for real-time updates
    _startMessagePolling();

    // Listen for new gifts (polling every 3 seconds)
    Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final gifts =
          await _cosmosService.findOne('live_rooms', widget.call.callCid.id);
      if (gifts != null && gifts['gifts'] != null) {
        for (var data in List<Map<String, dynamic>>.from(gifts['gifts'])) {
          if (!_activeGiftAnimations.any((anim) => anim['key'] == data['id'])) {
            setState(() {
              _activeGiftAnimations.add({
                'icon': data['icon'] ?? '🎁',
                'key': data['id'],
              });
              Future.delayed(const Duration(seconds: 5), () {
                setState(() {
                  _activeGiftAnimations
                      .removeWhere((anim) => anim['key'] == data['id']);
                });
              });
            });
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _messagePollingTimer?.cancel(); // Cancel message polling timer
    _chatController.dispose();
    _leaveRoom();
    super.dispose();
  }

  // Start message polling for real-time updates
  void _startMessagePolling() {
    _messagePollingTimer?.cancel();
    _messagePollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      await _fetchMessages();
    });
  }

  // Fetch messages from Cosmos DB
  Future<void> _fetchMessages() async {
    try {
      final messages = await _cosmosService.find(
        'messages',
        {
          'roomId': widget.call.callCid.id,
        },
      );

      if (mounted) {
        final List<ChatMessage> newMessages = messages.map((doc) {
          final messageType = doc['type'] ?? 'message';
          final isGift = messageType == 'gift';
          final isSuperchat = messageType == 'superchat';
          
          return ChatMessage(
            username: doc['username'] ?? doc['senderName'] ?? 'Anonymous',
            message: doc['message'] ?? '',
            emojis: List<String>.from(doc['emojis'] ?? []),
            isSuperchat: isSuperchat,
            superchatAmount: doc['superchatAmount']?.toDouble(),
            timestamp: DateTime.tryParse(doc['timestamp'] ?? '') ?? DateTime.now(),
            isGift: isGift,
            giftIcon: doc['giftIcon'],
            removalTimestamp: doc['removalTimestamp'] != null
                ? DateTime.tryParse(doc['removalTimestamp'] ?? '')
                : null,
          );
        }).toList();

        // Check if we have new messages
        bool hasNewMessages = false;
        if (_cachedMessages.isEmpty) {
          hasNewMessages = newMessages.isNotEmpty;
        } else {
          // Compare timestamps to detect new messages
          final lastCachedTimestamp = _cachedMessages
              .map((msg) => msg.timestamp ?? DateTime.now())
              .reduce((a, b) => a.isAfter(b) ? a : b);
          
          hasNewMessages = newMessages.any((msg) => 
              (msg.timestamp ?? DateTime.now()).isAfter(lastCachedTimestamp));
        }

        if (hasNewMessages) {
          setState(() {
            _cachedMessages = newMessages;
          });
          debugPrint('New messages detected and UI updated - Total messages: ${_cachedMessages.length}');
        }
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
    }
  }

  Future<void> _acceptRequest(String requestId, String userId) async {
    try {
      // Add participant as host
      await _cosmosService.insertOne('participants', {
        'roomId': widget.call.callCid.id,
        'userId': userId,
        'role': 'host',
        'active': true,
        'timestamp': DateTime.now(),
      });
      // Update join request status
      await _cosmosService.updateOne(
          'join_requests', requestId, {'status': 'accepted'},
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$requestId"]'});
      // Notify user to rejoin as host
      await _cosmosService.insertOne('notifications', {
        'roomId': widget.call.callCid.id,
        'userId': userId,
        'type': 'cohost_enabled',
        'message':
            'You have been accepted as a co-host! Please rejoin the call.',
        'timestamp': DateTime.now(),
      });

      debugPrint('Accepted co-host: $userId with role: host');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Join request accepted!')),
      );
    } catch (e) {
      debugPrint('Error accepting request: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to accept request: $e')),
      );
    }
  }

  Future<void> _rejectRequest(String requestId) async {
    try {
      await _cosmosService.updateOne(
          'join_requests', requestId, {'status': 'rejected'},
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$requestId"]'});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Join request rejected.')),
      );
    } catch (e) {
      debugPrint('Error rejecting request: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reject request: $e')),
      );
    }
  }

  Future<void> _leaveRoom() async {
    // Mark room as not live
    await _cosmosService.updateOne('live_rooms', widget.call.callCid.id, {
      'isLive': false
    }, extraHeaders: {
      'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]'
    });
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

  void _openAgendaModal() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AgendaModal(
        initialText: _agendaText ?? '',
      ),
    );
    if (result != null) {
      setState(() {
        _agendaText = result;
      });
    }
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
                    if (_currentView == 'main')
                      Expanded(child: _buildHostSections()),
                    if (_currentView == 'chat')
                      Expanded(child: _buildChatOverlay()),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildVideoStream() {
    return Stack(
      fit: StackFit.expand,
      children: [
        StreamBuilder<CallState>(
          stream: widget.call.state.asStream(),
          builder: (context, snapshot) {
            final callState = snapshot.data ?? widget.call.state.value;
            final participantsWithVideo = callState.callParticipants
                .where((p) => p.videoTrack != null)
                .toList();
            final allParticipants = callState.callParticipants;

            if (participantsWithVideo.isEmpty) {
              return const Center(
                child: Text(
                  'No video streams',
                  style: TextStyle(color: Colors.white),
                ),
              );
            } else if (participantsWithVideo.length == 1) {
              final participant = participantsWithVideo.first;
              return ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    stream_video.StreamVideoRenderer(
                      call: widget.call,
                      videoTrackType: SfuTrackType.video,
                      participant: participant,
                    ),
                    _buildParticipantOverlay(participant, allParticipants),
                  ],
                ),
              );
            } else if (participantsWithVideo.length == 2) {
              return Row(
                children: participantsWithVideo.map((participant) {
                  return Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          stream_video.StreamVideoRenderer(
                            call: widget.call,
                            videoTrackType: SfuTrackType.video,
                            participant: participant,
                          ),
                          _buildParticipantOverlay(
                              participant, allParticipants),
                        ],
                      ),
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
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        stream_video.StreamVideoRenderer(
                          call: widget.call,
                          videoTrackType: SfuTrackType.video,
                          participant: participant,
                        ),
                        _buildParticipantOverlay(participant, allParticipants),
                      ],
                    ),
                  );
                },
              );
            }
          },
        ),
        // Agenda button
        Positioned(
          top: 16,
          right: 16,
          child: FloatingActionButton(
            heroTag: 'agenda',
            mini: true,
            backgroundColor: Colors.deepPurple,
            child: const Icon(Icons.menu_book, color: Colors.white),
            onPressed: _openAgendaModal,
          ),
        ),
        // Landscape toggle button
        Positioned(
          top: 16,
          left: 16,
          child: FloatingActionButton(
            heroTag: 'fullscreen',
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
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.pink,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'Live',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 12,
          left: 12,
          child: FutureBuilder<Map<String, dynamic>?>(
            future: () async {
              return await _cosmosService.findOne(
                  'live_rooms', widget.call.callCid.id);
            }(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data == null) {
                return const Row(
                  children: [
                    Icon(Icons.visibility, color: Colors.white, size: 16),
                    SizedBox(width: 4),
                    Text('0 viewers',
                        style: TextStyle(color: Colors.white, fontSize: 12)),
                  ],
                );
              }
              final viewerCount = snapshot.data!['viewerCount'] ?? 0;
              return Row(
                children: [
                  Icon(Icons.visibility, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text('$viewerCount viewers',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              );
            },
          ),
        ),
        // Gift animations
        ..._activeGiftAnimations.map((anim) => Positioned(
              bottom: 100,
              left: MediaQuery.of(context).size.width / 2 - 50,
              child: AnimatedOpacity(
                opacity: 1.0,
                duration: const Duration(seconds: 5),
                child: AnimatedContainer(
                  duration: const Duration(seconds: 5),
                  transform: Matrix4.identity()
                    ..scale(2.0)
                    ..translate(0.0, -50.0),
                  child: Text(
                    anim['icon'],
                    style: const TextStyle(fontSize: 50),
                  ),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildFullscreenLayout(Size screenSize) {
    final videoWidth = screenSize.width * 0.7;
    final sectionWidth = screenSize.width * 0.3;

    return Row(
      children: [
        Container(
          width: videoWidth,
          height: screenSize.height,
          color: Colors.black,
          child: _buildVideoStream(),
        ),
        Container(
          width: sectionWidth,
          height: screenSize.height,
          color: Colors.grey[900],
          child: _currentView == 'chat'
              ? _buildChatOverlay(isFullscreen: true)
              : _buildHostSections(),
        ),
      ],
    );
  }

  Widget _buildHostSections() {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.pink,
            tabs: [
              Tab(text: 'Chat'),
              Tab(text: 'Superchats & Gifts'),
              Tab(text: 'Join Requests'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildChatOverlay(),
                _buildSuperchatsGiftsSection(),
                _buildJoinRequestsSection(),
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
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: Stream.periodic(const Duration(seconds: 1), (_) => _cachedMessages),
              builder: (context, snapshot) {
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _cachedMessages.length,
                  reverse: true,
                  itemBuilder: (context, index) {
                    final message = _cachedMessages[index];
                    if (message.isSuperchat) {
                      return _buildSuperchatMessage(message);
                    } else if (message.isGift) {
                      return _buildGiftMessage(message);
                    } else {
                      return _buildChatMessage(message);
                    }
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

  Widget _buildSuperchatsGiftsSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Superchats & Gifts',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Superchats',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: () async {
                return await _cosmosService.find('messages',
                    {'roomId': widget.call.callCid.id, 'isSuperchat': true});
              }(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final superchats = snapshot.data!;
                if (superchats.isEmpty) {
                  return const Center(
                      child: Text('No superchats yet',
                          style: TextStyle(color: Colors.grey)));
                }
                return ListView.builder(
                  itemCount: superchats.length,
                  itemBuilder: (context, index) {
                    final data = superchats[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.red,
                        child: Text(data['username'][0].toUpperCase()),
                      ),
                      title: Text(
                        '${data['username']}: \$${data['superchatAmount']}',
                        style: const TextStyle(color: Colors.black),
                      ),
                      subtitle: Text(
                        data['message'],
                        style: const TextStyle(color: Colors.grey),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Gifts',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: () async {
                return await _cosmosService
                    .find('gifts', {'roomId': widget.call.callCid.id});
              }(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final gifts = snapshot.data!;
                if (gifts.isEmpty) {
                  return const Center(
                      child: Text('No gifts yet',
                          style: TextStyle(color: Colors.grey)));
                }
                return ListView.builder(
                  itemCount: gifts.length,
                  itemBuilder: (context, index) {
                    final data = gifts[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            Color(data['avatarColor'] ?? Colors.purple.value),
                        child: Text(data['avatarText'] ??
                            data['senderName'][0].toUpperCase()),
                      ),
                      title: Row(
                        children: [
                          Text(
                            data['icon'] ?? '🎁', // Emoji/sticker
                            style: const TextStyle(
                                fontSize: 24), // Larger for visibility
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${data['senderName']}: ${data['coins']} coins',
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        'Sent at ${data['timestamp'] != null ? (data['timestamp'] is DateTime ? (data['timestamp'] as DateTime).toIso8601String() : data['timestamp'].toString()) : 'Unknown'}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinRequestsSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Join Requests',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: () async {
                return await _cosmosService.find('join_requests',
                    {'roomId': widget.call.callCid.id, 'status': 'pending'});
              }(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final requests = snapshot.data!;
                if (requests.isEmpty) {
                  return const Center(
                      child: Text('No pending requests',
                          style: TextStyle(color: Colors.grey)));
                }
                return ListView.builder(
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final data = requests[index];
                    return Card(
                      color: Colors.grey[100],
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue,
                          child: Text(data['username'][0].toUpperCase(),
                              style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(data['username'],
                            style: const TextStyle(color: Colors.black)),
                        subtitle: Text('Request to join as co-host',
                            style: const TextStyle(color: Colors.grey)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon:
                                  const Icon(Icons.check, color: Colors.green),
                              onPressed: () => _acceptRequest(
                                  data['_id'].toString(), data['userId']),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () =>
                                  _rejectRequest(data['_id'].toString()),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _sendChatMessage() async {
    if (_chatController.text.trim().isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('User not authenticated');
      return;
    }
    final username = user.displayName ?? 'Anonymous';
    final messageId = const Uuid().v4();

    await _cosmosService.insertOne('messages', {
      'id': messageId,
      'type': 'message',
      'senderId': user.uid,
      'roomId': widget.call.callCid.id,
      'username': username,
      'message': _chatController.text.trim(),
      'isSuperchat': false,
      'timestamp': DateTime.now().toIso8601String(),
    }, extraHeaders: {'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]'});

    setState(() {
      _chatController.clear();
    });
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
                Text(
                  message.username,
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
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
            style: const TextStyle(color: Colors.black),
          ),
        ],
      ),
    );
  }

  Widget _buildGiftMessage(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange[300],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.orange,
            child: Text(message.username[0].toUpperCase()),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.username,
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Sent a gift: ${message.giftIcon ?? '🎁'}',
                  style: const TextStyle(color: Colors.black),
                ),
              ],
            ),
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
    if (isVideoMissing) {
      if (isCurrentUser) {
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
    return Positioned(
      bottom: 8,
      left: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          isCurrentUser ? 'Host' : 'Co-Host',
          style: const TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
