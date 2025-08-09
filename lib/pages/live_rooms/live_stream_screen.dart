import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:stream_video/stream_video.dart';
import '../../components/chat_input.dart';
import '../../components/floating_emoji_picker.dart';
import 'floating_gift_picker.dart';
import 'virtual_gift_screen.dart';
import 'pollwidget.dart'; 
import 'gifts_screen.dart';
import 'superchat_screen.dart';
import '../BATTLE/buzz_battle_1.dart';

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
  final DateTime? timestamp;
  final bool isGift;
  final String? giftIcon;
  final int? giftCoins;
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
    this.giftCoins,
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
  final String id;
  final String icon;
  final int coins;
  final String name;
  final int value;

  Gift({
    required this.id,
    required this.icon,
    required this.coins,
    this.name = '',
    this.value = 0,
  });
}

class LiveStreamScreen extends StatefulWidget {
  final stream_video.Call call;
  final bool isHost;
  final String? roomId;
  final String? roomTitle;
  final String? hostName;
  final bool _navigatedToBattle = false;

  const LiveStreamScreen({
    super.key,
    required this.call,
    required this.isHost,
    this.roomId,
    this.roomTitle,
    this.hostName,
  });

  @override
  State<LiveStreamScreen> createState() => _LiveStreamScreenState();
}

class _LiveStreamScreenState extends State<LiveStreamScreen>
    with TickerProviderStateMixin {
  // Battle mode state
  bool _isBattleActive = false;
  List<Map<String, dynamic>> _battleParticipants = [];
  Timer? _battleStatePollingTimer;
  final CosmosRestService _cosmosService = CosmosRestService();
  String _currentView = 'main';
  bool _fullscreen = false;
  final TextEditingController _chatController = TextEditingController();
  final List<ChatMessage> _chatMessages = [];
  bool _isLoading = false;
  bool _isCoHost = false;
  bool _navigatedToBattle = false;
  bool _hasEditAccess = false;
  final List<Map<String, dynamic>> _activeGiftAnimations = [];
  final List<SentGift> _activeSentGifts = [];
  final List<Superchat> _activeSuperchats = [];
  int _coinBalance = 200;
  final List<Gift> _gifts = [
    Gift(id: '1', icon: 'lib/assets/giftpack/applause.png', coins: 5),
    Gift(id: '2', icon: 'lib/assets/giftpack/bird.png', coins: 5),
    Gift(id: '3', icon: 'lib/assets/giftpack/bird2.png', coins: 5),
    Gift(id: '4', icon: 'lib/assets/giftpack/coffeemug.png', coins: 5),
    Gift(id: '5', icon: 'lib/assets/giftpack/djremix.png', coins: 5),
    Gift(id: '6', icon: 'lib/assets/giftpack/gramaphone.png', coins: 5),
    Gift(id: '7', icon: 'lib/assets/giftpack/guitar.png', coins: 5),
    Gift(id: '8', icon: 'lib/assets/giftpack/guitarhead.png', coins: 5),
    Gift(id: '9', icon: 'lib/assets/giftpack/headset.png', coins: 5),
    Gift(id: '10', icon: 'lib/assets/giftpack/heart.png', coins: 5),
    Gift(id: '11', icon: 'lib/assets/giftpack/jazz.png', coins: 5),
    Gift(id: '12', icon: 'lib/assets/giftpack/mic.png', coins: 5),
    Gift(id: '13', icon: 'lib/assets/giftpack/musicbee.png', coins: 5),
    Gift(id: '14', icon: 'lib/assets/giftpack/musicnotes.png', coins: 5),
    Gift(id: '15', icon: 'lib/assets/giftpack/orchestra.png', coins: 5),
    Gift(id: '16', icon: 'lib/assets/giftpack/piano.png', coins: 5),
    Gift(id: '17', icon: 'lib/assets/giftpack/playmusic.png', coins: 5),
    Gift(id: '18', icon: 'lib/assets/giftpack/shark.png', coins: 5),
    Gift(id: '19', icon: 'lib/assets/giftpack/simphony.png', coins: 5),
    Gift(id: '20', icon: 'lib/assets/giftpack/singing.png', coins: 5),
    Gift(id: '21', icon: 'lib/assets/giftpack/skull.png', coins: 5),
    Gift(id: '22', icon: 'lib/assets/giftpack/sloth.png', coins: 5),
    Gift(id: '23', icon: 'lib/assets/giftpack/taperecorder.png', coins: 5),
    Gift(id: '24', icon: 'lib/assets/giftpack/violin.png', coins: 5),
    Gift(id: '25', icon: 'lib/assets/giftpack/yo.png', coins: 5),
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
  final List<Map<String, dynamic>> _giftAnimationQueue = [];
  Map<String, dynamic>? _currentFloatingGift;
  Timer? _pollingTimer;
  Timer? _messageCleanupTimer;
  Timer? _battleStateTimer;
  Timer? _messagePollingTimer; // Add message polling timer
  final List<Map<String, dynamic>> _participants = [];
  List<ChatMessage> _cachedMessages = []; // Cache for messages
  DateTime?
      _lastMessageTimestamp; // Track last message timestamp for efficient polling

  @override
  void initState() {
    super.initState();
    _currentCall = widget.call;
    _fetchUserCoinBalance(); // <-- Fetch coin balance from backend
    // Start polling for battle state changes
    _startBattleStatePolling();
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      try {
        final callState = widget.call.state.value;
        if (callState.status == stream_video.CallStatus.disconnected) {
          debugPrint('Call disconnected, showing no stream message');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('The stream has been disconnected.')),
          );
          timer.cancel();
          Future.delayed(const Duration(seconds: 3), () {
            if (mounted) {
              _leaveRoom();
              Navigator.pop(context);
            }
          });
        }
      } catch (e) {
        debugPrint('Error checking call state: $e');
      }
    });
    _currentCall!.join().then((result) {
      debugPrint('Join call result: ${result.toString()}');
      if (!result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to join stream: ${result.toString()}')),
        );
      }
    }).catchError((e) {
      debugPrint('Error joining call: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining stream: $e')),
      );
    });
    _checkEditAccess();

    // Start message polling for real-time updates
    _startMessagePolling();

    if (!widget.isHost) {
      widget.call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption.disabled(),
      );
      _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
        try {
          final room = await CosmosRestService().findOne(
            'live_rooms',
            widget.call.callCid.id,
            extraHeaders: {
              'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]',
            },
          );

          if (room != null && room['isLive'] == false) {
            debugPrint('Stream ended, showing no stream message');
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('The live stream has ended.')),
            );
            timer.cancel();
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted) {
                _leaveRoom();
                Navigator.pop(context);
              }
            });
          }
        } catch (e) {
          debugPrint('Error polling room status: $e');
        }
      });
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        _pollingTimer =
            Timer.periodic(const Duration(seconds: 2), (timer) async {
          try {
            final roomDocument = await CosmosRestService().findOne(
              'live_rooms',
              widget.call.callCid.id,
              extraHeaders: {
                'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]',
              },
            );

            if (roomDocument != null) {
              final requests = List<Map<String, dynamic>>.from(
                  roomDocument['requests'] ?? []);

              final userRequest = requests.firstWhere(
                (request) => request['userId'] == user.uid,
                orElse: () => <String, dynamic>{},
              );

              if (userRequest.isNotEmpty &&
                  userRequest['status'] == 'accepted' &&
                  !_isCoHost) {
                debugPrint(
                    '✅ User request accepted! Enabling camera and microphone...');
                debugPrint(
                    'Request details: ${userRequest['userName']} - ${userRequest['requestedRole']}');

                await widget.call.setCameraEnabled(enabled: true);
                await widget.call.setMicrophoneEnabled(enabled: true);

                setState(() {
                  _isCoHost = true;
                });

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle,
                              color: Colors.white, size: 16),
                          const SizedBox(width: 8),
                          Text('🎉 You\'ve been accepted as co-host!'),
                        ],
                      ),
                      backgroundColor: Colors.green,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }

                timer.cancel();
                debugPrint('Polling stopped - user is now co-host');
              } else if (userRequest.isNotEmpty &&
                  userRequest['status'] == 'rejected') {
                debugPrint('❌ User request rejected');

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('❌ Your join request was declined'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }

                timer.cancel();
                debugPrint('Polling stopped - request was rejected');
              }
            }
          } catch (e) {
            debugPrint('❌ Error polling request status: $e');
          }
        });
      }

      _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
        try {
          final gifts = await CosmosRestService().find(
            'gifts',
            {
              'roomId': widget.call.callCid.id,
            },
          );

          gifts.sort((a, b) => DateTime.parse(b['timestamp'])
              .compareTo(DateTime.parse(a['timestamp'])));

          for (var gift in gifts) {
            setState(() {
              _activeGiftAnimations.add({
                'icon': gift['icon'] ?? '🎁',
                'key': UniqueKey(),
              });
              Future.delayed(const Duration(seconds: 5), () {
                if (mounted) {
                  setState(() {
                    _activeGiftAnimations
                        .removeWhere((anim) => anim['key'] == gift['key']);
                  });
                }
              });
            });
          }
        } catch (e) {
          debugPrint('Error polling gifts: $e');
        }
      });
    }
    _startTimedMessageCleanup();
    _startBattleStatePolling();
  }

  Future<void> _fetchUserCoinBalance() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final users = await _cosmosService.find('users', {'uid': user.uid});
      final userDoc = users.isNotEmpty ? users.first : null;
      if (userDoc != null && mounted) {
        setState(() {
          _coinBalance = userDoc['exclusive_coins'] ?? 0;
        });
      }
    } catch (e) {
      debugPrint('Failed to fetch coin balance: $e');
    }
  }

  // Start message polling for real-time updates
  void _startMessagePolling() {
    _messagePollingTimer?.cancel();
    _messagePollingTimer =
        Timer.periodic(const Duration(seconds: 3), (timer) async {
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
        final newMessages = messages.map((doc) {
          final messageType = doc['type'] ?? 'message';
          final isGift = messageType == 'gift';
          final isSuperchat = messageType == 'superchat';

          return ChatMessage(
            username: doc['username'] ?? doc['senderName'] ?? 'Anonymous',
            message: doc['message'] ?? '',
            emojis: List<String>.from(doc['emojis'] ?? []),
            isSuperchat: isSuperchat,
            superchatAmount: doc['superchatAmount']?.toDouble(),
            timestamp:
                DateTime.tryParse(doc['timestamp'] ?? '') ?? DateTime.now(),
            isGift: isGift,
            giftIcon: doc['giftIcon'],
            giftCoins: doc['coins'],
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

            // Update _activeSuperchats from loaded messages
            _activeSuperchats.clear();
            for (var message in newMessages) {
              if (message.isSuperchat && message.superchatAmount != null) {
                _activeSuperchats.add(
                  Superchat(
                    username: message.username,
                    message: message.message,
                    amount: message.superchatAmount!,
                    avatarText: message.username[0].toUpperCase(),
                    avatarColor: _getAvatarColor(message.username),
                  ),
                );
              }
            }
            // Keep only the last 10 superchats
            if (_activeSuperchats.length > 10) {
              _activeSuperchats.removeRange(0, _activeSuperchats.length - 10);
            }

            // Update _activeSentGifts from loaded messages
            _activeSentGifts.clear();
            for (var message in newMessages) {
              if (message.isGift && message.giftIcon != null) {
                _activeSentGifts.add(
                  SentGift(
                    senderName: message.username,
                    icon: message.giftIcon!,
                    coins: message.giftCoins ?? 0,
                    avatarText: message.username[0].toUpperCase(),
                    avatarColor: _getAvatarColor(message.username),
                  ),
                );
              }
            }
            // Keep only the last 10 gifts
            if (_activeSentGifts.length > 10) {
              _activeSentGifts.removeRange(0, _activeSentGifts.length - 10);
            }
          });
          debugPrint(
              'New messages detected and UI updated - Total messages: ${_cachedMessages.length}');
        }
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
    }
  }

  void _showGiftDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Send a Gift',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              // Add your gift items here
              // For example:
              // Wrap(
              //   spacing: 16,
              //   runSpacing: 16,
              //   children: giftItems.map((gift) => _buildGiftItem(gift)).toList(),
              // ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Handle gift sending
                },
                child: const Text('Send Gift'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _messageCleanupTimer?.cancel();
    _battleStateTimer?.cancel();
    _messagePollingTimer?.cancel(); // Cancel message polling timer
    _chatController.dispose();
    _superchatController.dispose();
    _superchatAmountController.dispose();
    super.dispose();
    _leaveRoom();
  }

  Future<void> _sendJoinRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('User not logged in');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to send join request.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    debugPrint('=== Starting Join Request Process ===');
    debugPrint('User ID: ${user.uid}');
    debugPrint('Call ID: ${widget.call.callCid.id}');

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Sending join request...'),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    try {
      final roomId = widget.call.callCid.id;

      Map<String, dynamic>? currentRoom;
      try {
        currentRoom = await CosmosRestService().findOne(
          'live_rooms',
          roomId,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]',
          },
        );

        debugPrint('Successfully fetched room: ${currentRoom?['title']}');
      } catch (e) {
        debugPrint('Error fetching room: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Room not found or no longer available.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (currentRoom == null) {
        debugPrint('Room document is null');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Room not found or no longer available.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final requests =
          List<Map<String, dynamic>>.from(currentRoom['requests'] ?? []);
      final existingRequest = requests.firstWhere(
        (r) => r['userId'] == user.uid,
        orElse: () => <String, dynamic>{},
      );

      if (existingRequest.isNotEmpty) {
        debugPrint(
            'User already has a request - status: ${existingRequest['status']}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                '⏳ Join request already sent! Please wait for host response.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final joinRequestData = {
        'userId': user.uid,
        'userName': user.displayName ?? 'Anonymous User',
        'userEmail': user.email ?? '',
        'requestedRole': 'viewer',
        'status': 'pending',
        'timestamp': DateTime.now().toIso8601String(),
        'requestId': 'req_${DateTime.now().millisecondsSinceEpoch}',
      };

      requests.add(joinRequestData);

      final updatedRoom = Map<String, dynamic>.from(currentRoom);
      updatedRoom['requests'] = requests;
      updatedRoom['requestCount'] = requests.length;
      updatedRoom['updatedAt'] = DateTime.now().toIso8601String();

      debugPrint('Adding join request to requests array...');
      debugPrint('New request data: $joinRequestData');

      try {
        await CosmosRestService().updateOne(
          'live_rooms',
          roomId,
          updatedRoom,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]',
          },
        );

        debugPrint('✅ Successfully added join request');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 16),
                SizedBox(width: 8),
                Text('✅ Join request sent successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (updateError) {
        debugPrint('❌ Error updating room: $updateError');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to send request: $updateError'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showSuccessOverlay() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 50,
              ),
              const SizedBox(height: 16),
              const Text(
                'Request Sent!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your join request has been sent to the host. You\'ll be notified once they approve it.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    });
  }

  Future<void> _enableCoHost() async {
    if (_isCoHost) {
      debugPrint('Already a co-host, skipping');
      return;
    }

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
      await Future.delayed(const Duration(milliseconds: 500));

      final client = StreamVideo.instance;
      final rejoinCall = client.makeCall(
        callType: StreamCallType.liveStream(),
        id: widget.call.callCid.id,
      );

      rejoinCall.connectOptions = stream_video.CallConnectOptions(
        camera: cameraStatus.isGranted
            ? stream_video.TrackOption.enabled()
            : stream_video.TrackOption.disabled(),
        microphone: micStatus.isGranted
            ? stream_video.TrackOption.enabled()
            : stream_video.TrackOption.disabled(),
      );

      rejoinCall.onPermissionRequest = (permissionRequest) {
        rejoinCall.grantPermissions(
          userId: permissionRequest.user.id,
          permissions: permissionRequest.permissions.toList(),
        );
      };

      final createResult = await rejoinCall.getOrCreate(
        members: [MemberRequest(userId: user.uid, role: 'host')],
      );
      if (!createResult.isSuccess) {
        throw Exception('Failed to get call: ${createResult.toString()}');
      }

      final joinResult = await rejoinCall.join();
      if (joinResult.isSuccess) {
        await rejoinCall.requestPermissions([
          stream_video.CallPermission.sendVideo,
          stream_video.CallPermission.sendAudio,
        ]);
        await rejoinCall.setCameraEnabled(enabled: cameraStatus.isGranted);
        await rejoinCall.setMicrophoneEnabled(enabled: micStatus.isGranted);

        setState(() {
          _isCoHost = true;
          _isLoading = false;
          _isTransitioningToCoHost = false;
          _currentCall = rejoinCall;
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
    try {
      if (widget.isHost) {
        debugPrint('Host leaving, setting isLive to false');
        await _cosmosService.updateOne(
          'live_rooms',
          widget.call.callCid.id,
          {'isLive': false},
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]'
          },
        );
      }
      await widget.call.leave();
    } catch (e) {
      debugPrint('Error leaving room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error leaving room: $e')),
      );
    }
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
              Container(
                width: double.infinity,
                height: double.infinity,
                child:
                    _fullscreen ? _buildFullscreenView() : _buildMainLayout(),
              ),
              if (_currentFloatingGift != null)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(seconds: 3),
                  builder: (context, value, child) {
                    final screenHeight = MediaQuery.of(context).size.height;
                    final bottom = 40.0 + (screenHeight * 0.2) * (1 - value);
                    final opacity = value < 0.1
                        ? value * 10
                        : value > 0.8
                            ? 1 - (value - 0.8) * 5
                            : 1.0;
                    return Positioned(
                      left: MediaQuery.of(context).size.width / 2 - 32,
                      bottom: bottom,
                      child: Opacity(
                        opacity: opacity,
                        child: _currentFloatingGift!['icon'].endsWith('.png')
                            ? Image.asset(
                                _currentFloatingGift!['icon'],
                                width: 64,
                                height: 64,
                                errorBuilder: (c, e, s) => const Icon(
                                  Icons.card_giftcard,
                                  color: Colors.purple,
                                  size: 64,
                                ),
                              )
                            : Text(
                                _currentFloatingGift!['icon'],
                                style: const TextStyle(fontSize: 64),
                              ),
                      ),
                    );
                  },
                ),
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
              if (_showEmojiPicker)
                Positioned(
                  bottom: 120,
                  right: 16,
                  child: FloatingEmojiPicker(
                    emojis: ['😂', '❤️', '👍', '🎵', '🎶', '🔥'],
                    onEmojiSelected: (emoji) {
                      _sendChatMessage(message: emoji, isEmoji: true);
                      setState(() {
                        _showEmojiPicker = false;
                      });
                    },
                    onDismiss: () {
                      setState(() {
                        _showEmojiPicker = false;
                      });
                    },
                  ),
                ),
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
                    heroTag: "join_request",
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
          child: _currentView == 'main'
              ? _buildDefaultView(false)
              : _currentView == 'gift'
                  ? _buildGiftOverlay()
                  : _buildChatOverlay(),
        ),
      ],
    );
  }

  Widget _buildFullscreenView() {
    return _buildLiveVideo();
  }

  void _startBattleStatePolling() {
    _battleStatePollingTimer?.cancel();
    _battleStatePollingTimer =
        Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      try {
        final roomId = widget.call.callCid.id;
        final room = await _cosmosService.findOne(
          'live_rooms',
          roomId,
          extraHeaders: {
            'x-ms-partitionkey': '["$roomId"]',
          },
        );

        if (room != null) {
          final isBattleActive = room['isBattleActive'] == true;
          debugPrint('[Battle] Room: isBattleActive=$isBattleActive');

          if (isBattleActive && mounted) {
            debugPrint(
                '[Battle] Battle is active, redirecting to battle screen...');
            // Cancel timer before navigation to prevent multiple pushes
            timer.cancel();

            // Get current call state and participants
            final callState = widget.call.state.value;
            final participants = callState.callParticipants
                .where((p) => p.videoTrack != null)
                .toList();

            debugPrint(
                '[Battle] Found ${participants.length} participants with video tracks');

            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => BuzzBattle1(
                    call: widget.call,
                    participants: participants,
                    roomId: roomId,
                  ),
                ),
              );
              debugPrint('[Battle] Navigation complete');
            }
          }
        }
      } catch (e) {
        debugPrint('[Battle] Error polling battle state: $e');
      }
    });
  }

  Widget _buildLiveVideo() {
    return StreamBuilder<stream_video.CallState>(
      stream: widget.call.state.asStream(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final callState = snapshot.data!;
        final participants = callState.callParticipants;
        final participantsWithVideo =
            participants.where((p) => p.videoTrack != null).toList();

        if (_isBattleActive && _battleParticipants.length == 2) {
          return _buildBattleModeLayout(participantsWithVideo);
        }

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
        } else {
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

  Widget _buildBattleModeLayout(List<CallParticipantState> participants) {
    debugPrint(
        '[BattleModeLayout] Rendering with ${participants.length} participants');
    for (var p in participants) {
      debugPrint(
          '[BattleModeLayout] Participant: ${p.userId}, VideoTrack: ${p.videoTrack != null}');
    }

    // Ensure we have at least 2 participants for battle mode
    final battleParticipants =
        participants.length >= 2 ? participants.sublist(0, 2) : participants;

    return Column(
      children: [
        // First participant
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video or placeholder for first participant
              battleParticipants.isNotEmpty &&
                      battleParticipants[0].videoTrack != null
                  ? stream_video.StreamVideoRenderer(
                      call: widget.call,
                      videoTrackType: stream_video.SfuTrackType.video,
                      participant: battleParticipants[0],
                    )
                  : Container(
                      color: Colors.black,
                      child: const Center(
                        child: Text(
                          'Waiting for Participant 1...',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ),
              // Participant info overlay
              if (battleParticipants.isNotEmpty)
                _buildParticipantOverlay(battleParticipants[0].userId),
            ],
          ),
        ),
        // Divider
        Container(height: 2, color: Colors.red),
        // Second participant
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video or placeholder for second participant
              battleParticipants.length > 1 &&
                      battleParticipants[1].videoTrack != null
                  ? stream_video.StreamVideoRenderer(
                      call: widget.call,
                      videoTrackType: stream_video.SfuTrackType.video,
                      participant: battleParticipants[1],
                    )
                  : Container(
                      color: Colors.black,
                      child: const Center(
                        child: Text(
                          'Waiting for Participant 2...',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ),
              // Participant info overlay
              if (battleParticipants.length > 1)
                _buildParticipantOverlay(battleParticipants[1].userId),
            ],
          ),
        ),
        // Bottom controls
        _buildBottomControls(),
      ],
    );
  }

  Widget _buildParticipantOverlay(String userId) {
    // Get user info from participants list or cache
    final participant = _battleParticipants.firstWhere(
      (p) => p['id'] == userId,
      orElse: () => {'name': 'Guest', 'avatarUrl': ''},
    );

    return Positioned(
      bottom: 10,
      left: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage(participant['avatarUrl'] ?? ''),
              onBackgroundImageError: (_, __) {
                // Handle image loading error
              },
              child: (participant['avatarUrl'] ?? '').isEmpty
                  ? Text(participant['name']?.substring(0, 1) ?? 'G')
                  : null,
            ),
            const SizedBox(width: 8),
            Text(
              participant['name'] ?? 'Guest',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      color: Colors.black.withOpacity(0.7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.thumb_up, color: Colors.white, size: 28),
            onPressed: () {
              // Handle like action
            },
          ),
          IconButton(
            icon: const Icon(Icons.thumb_down, color: Colors.white, size: 28),
            onPressed: () {
              // Handle dislike action
            },
          ),
          IconButton(
            icon:
                const Icon(Icons.emoji_emotions, color: Colors.white, size: 28),
            onPressed: () {
              // Handle emoji reaction
            },
          ),
          IconButton(
            icon:
                const Icon(Icons.attach_money, color: Colors.yellow, size: 28),
            onPressed: _showGiftDialog,
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.red, size: 28),
            onPressed: _leaveRoom,
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultView(bool full) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.hostName ?? 'Arijit Singh',
                    style: const TextStyle(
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
              Text(
                widget.roomTitle ??
                    'Join Arijit Singh for an unforgettable live session filled with soulful melodies, personal stories ...',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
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
                        _currentView = _currentView == 'chat' ? 'main' : 'chat';
                      });
                    },
                  ),
                  _buildInteractionButton(
                    image: 'lib/assets/gift.png',
                    text: 'Virtual Gifts',
                    onTap: () {
                      setState(() {
                        _currentView = 'gift';
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: full ? 150 : 250,
                child: SingleChildScrollView(
                  child: PollWidget(
                    question: "Which song do you like the most?",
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
                          bottom: MediaQuery.of(context).viewInsets.bottom),
                      child: ChatInput(
                        controller: _chatController,
                        onSend: () => _sendChatMessage(),
                        onEmojiTap: () => setState(
                            () => _showEmojiPicker = !_showEmojiPicker),
                        onGiftTap: () => setState(() => _showGiftPicker = true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
                          horizontal: 16, vertical: 8),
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
                            icon: const Icon(Icons.close,
                                color: Colors.black, size: 20),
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
                            child: const Text('💰',
                                style: TextStyle(fontSize: 14)),
                          ),
                          Flexible(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 2, horizontal: 4),
                              child: Wrap(
                                spacing: 4,
                                children: _activeSuperchats
                                    .map((superchat) =>
                                        _buildCompactSuperchatBubble(
                                          CircleAvatar(
                                            backgroundColor:
                                                superchat.avatarColor,
                                            radius: 10,
                                            child: Text(superchat.avatarText,
                                                style: const TextStyle(
                                                    fontSize: 8)),
                                          ),
                                          superchat.amount.toStringAsFixed(2),
                                        ))
                                    .toList(),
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
                              child: const Icon(Icons.add,
                                  color: Colors.amber, size: 14),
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
                              child: const Text('🎁',
                                  style: TextStyle(fontSize: 16)),
                            ),
                            Flexible(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 4, horizontal: 6),
                                child: Wrap(
                                  spacing: 8,
                                  children: () {
                                    final gifts = _activeSentGifts.toList();
                                    gifts.sort(
                                        (a, b) => a.coins.compareTo(b.coins));
                                    return gifts
                                        .map<Widget>(
                                            (gift) => _buildCompactGiftBubble(
                                                  CircleAvatar(
                                                    backgroundColor:
                                                        gift.avatarColor,
                                                    radius: 12,
                                                    child: Text(gift.avatarText,
                                                        style: const TextStyle(
                                                            fontSize: 9)),
                                                  ),
                                                  gift.icon,
                                                  gift.coins.toString(),
                                                ))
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
                        child: StreamBuilder<List<ChatMessage>>(
                          stream: Stream.periodic(const Duration(seconds: 1),
                              (_) => _cachedMessages),
                          builder: (context, snapshot) {
                            final now = DateTime.now();
                            final localMessages = _localTimedMessages
                                .where((msg) =>
                                    msg.removalTimestamp == null ||
                                    msg.removalTimestamp!.isAfter(now))
                                .toList();
                            final allMessages = [
                              ...localMessages,
                              ..._cachedMessages
                            ]
                                .where((msg) =>
                                    msg.removalTimestamp == null ||
                                    msg.removalTimestamp!.isAfter(now))
                                .toList();
                            allMessages.sort((a, b) {
                              final aTime = a.timestamp ??
                                  a.removalTimestamp ??
                                  DateTime.now();
                              final bTime = b.timestamp ??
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
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        _isAssetPath(message.giftIcon!)
                                            ? Image.asset(
                                                message.giftIcon!,
                                                width: 32,
                                                height: 32,
                                                errorBuilder: (context, error,
                                                        stackTrace) =>
                                                    const Icon(
                                                  Icons.card_giftcard,
                                                  color: Colors.purple,
                                                  size: 32,
                                                ),
                                              )
                                            : Text(
                                                message.giftIcon!,
                                                style: const TextStyle(
                                                    fontSize: 32),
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
                            bottom: MediaQuery.of(context).viewInsets.bottom),
                        child: ChatInput(
                          controller: _chatController,
                          onSend: () => _sendChatMessage(),
                          onEmojiTap: () => setState(
                              () => _showEmojiPicker = !_showEmojiPicker),
                          onGiftTap: () =>
                              setState(() => _showGiftPicker = true),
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
              ? Image.asset(icon,
                  width: 32,
                  height: 32,
                  errorBuilder: (c, e, s) =>
                      const Icon(Icons.card_giftcard, size: 32))
              : Text(icon, style: const TextStyle(fontSize: 32)),
        ],
      ),
    );
  }

  Widget _buildGiftOverlay({bool isFullscreen = false}) {
    return Stack(
      children: [
        Container(
          color: Colors.white,
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.black),
                      onPressed: () {
                        setState(() {
                          _currentView = 'main';
                        });
                      },
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Send a Virtual Gift',
                      style: TextStyle(color: Colors.black, fontSize: 14),
                    ),
                    Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Text('$_coinBalance',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(width: 4),
                          const Icon(Icons.monetization_on,
                              color: Colors.amber, size: 16),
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
        ),
      ],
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

  void _sendChatMessage({String? message, bool isEmoji = false}) async {
    String textToSend = message ?? _chatController.text.trim();
    if (textToSend.isEmpty && !isEmoji) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('User not authenticated');
      return;
    }
    final username = user.displayName ?? 'Anonymous';
    try {
      final messageId = const Uuid().v4();
      await _cosmosService.insertOne(
        'messages',
        {
          'id': messageId,
          'type': 'message',
          'senderId': user.uid,
          'username': username,
          'message': isEmoji ? '' : textToSend,
          'emojis': isEmoji ? [textToSend] : [],
          'isSuperchat': false,
          'timestamp': DateTime.now().toIso8601String(),
          'roomId': widget.call.callCid.id,
        },
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]'
        },
      );

      if (!isEmoji) {
        setState(() {
          _chatController.clear();
        });
      }
    } catch (e) {
      debugPrint('Error sending chat message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending message: $e')),
      );
    }
  }

  void _sendSuperchat() async {
    if (_superchatController.text.trim().isEmpty ||
        _superchatAmountController.text.trim().isEmpty) return;
    double? amount = double.tryParse(_superchatAmountController.text.trim());
    if (amount == null || amount <= 0) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('User not authenticated');
      return;
    }

    final username = user.displayName ?? 'Anonymous';

    // Deduct coins from user's account in Cosmos DB
    try {
      await _cosmosService.updateOne(
        'users',
        user.uid,
        {
          r'$inc': {'exclusive_coins': -amount}
        },
      );
      debugPrint(
          'Successfully deducted $amount coins from user ${user.uid} for superchat');
    } catch (e) {
      debugPrint('Failed to deduct coins for superchat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to deduct coins: $e')),
        );
      }
      return;
    }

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

    try {
      final superchatId = const Uuid().v4();
      await _cosmosService.insertOne(
        'messages',
        {
          'id': superchatId,
          'type': 'superchat',
          'senderId': user.uid,
          'username': username,
          'message': _superchatController.text.trim(),
          'isSuperchat': true,
          'superchatAmount': amount,
          'timestamp': DateTime.now().toIso8601String(),
          'roomId': widget.call.callCid.id,
        },
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]'
        },
      );

      if (mounted) {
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
          _coinBalance = (_coinBalance - amount.toInt()).clamp(0, _coinBalance);
        });
      }
    } catch (e) {
      debugPrint('Error sending superchat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending superchat: $e')),
        );
      }
    }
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
            child: image.isNotEmpty
                ? Image.asset(
                    image,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      debugPrint('Failed to load asset: $image, error: $error');
                      return const Center(
                          child: Text('🎁', style: TextStyle(fontSize: 24)));
                    },
                  )
                : const Center(
                    child: Text('🎁', style: TextStyle(fontSize: 24))),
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

  Color _getAvatarColor(String username) {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
    ];
    final index = username.hashCode % colors.length;
    return colors[index];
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
                        return Image.asset(emoji,
                            width: 20,
                            height: 20,
                            errorBuilder: (c, e, s) => Text(emoji));
                      }
                      return Text(emoji,
                          style: const TextStyle(
                              fontSize: 16, color: Colors.black));
                    }).toList(),
                  ],
                ),
                if (message.message.isNotEmpty &&
                    _isAssetPath(message.message) &&
                    message.message.endsWith('.png'))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Image.asset(message.message,
                        width: 40,
                        height: 40,
                        errorBuilder: (c, e, s) => const Text('')),
                  )
                else if (message.message.isNotEmpty)
                  Text(message.message,
                      style: const TextStyle(color: Colors.black)),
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
                duration: Duration(seconds: 2)),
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
                    maxWidth: MediaQuery.of(context).size.width * 0.8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 6)
                        ],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: isAsset
                          ? Image.asset(gift.icon,
                              width: 64,
                              height: 64,
                              errorBuilder: (c, e, s) =>
                                  const Icon(Icons.card_giftcard))
                          : Text(gift.icon,
                              style: const TextStyle(fontSize: 100)),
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
                              fontSize: 16),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.monetization_on,
                            color: Colors.amber, size: 20),
                        const SizedBox(width: 8),
                        Image.asset('lib/assets/buymore.png',
                            width: 32,
                            height: 32,
                            errorBuilder: (c, e, s) => const SizedBox()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('Send to your Artist',
                        style: TextStyle(color: Colors.grey)),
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
                boxShadow: [
                  const BoxShadow(color: Colors.black12, blurRadius: 4)
                ],
              ),
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: 56,
                height: 56,
                child: Image.asset(gift.icon,
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) => const Icon(Icons.card_giftcard)),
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
                      fontSize: 12),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.monetization_on,
                    color: Colors.amber, size: 16),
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
                  color: Colors.black),
            ),
            const SizedBox(height: 16),
            _buildCoinOfferCard(),
            const SizedBox(height: 10),
            const Text("\$4 Saved",
                style: TextStyle(
                    color: Colors.pink,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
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
                child: const Text("Complete Purchase",
                    style: TextStyle(fontSize: 16, color: Colors.white)),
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
          Image.asset("lib/assets/coin_logo.png",
              height: 32,
              errorBuilder: (c, e, s) => const Icon(Icons.monetization_on)),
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
              Text("\$8",
                  style: TextStyle(
                      fontSize: 14,
                      color: Colors.black,
                      decoration: TextDecoration.lineThrough)),
              SizedBox(height: 4),
              Chip(
                  label: Text("50%off", style: TextStyle(color: Colors.white)),
                  backgroundColor: Colors.red,
                  visualDensity: VisualDensity.compact),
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
          Image.asset("lib/assets/upi.png",
              height: 32, errorBuilder: (c, e, s) => const Icon(Icons.payment)),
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

  Future<void> _toggleFullscreen() async {
    setState(() => _fullscreen = !_fullscreen);
    if (_fullscreen) {
      await SystemChrome.setPreferredOrientations(
          [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations(
          [DeviceOrientation.portraitUp]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  Future<void> _checkEditAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final participantDoc = await _cosmosService.findOne(
        'participants',
        user.uid,
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]'
        },
      );

      if (participantDoc != null) {
        setState(() {
          _hasEditAccess = participantDoc['hasEditAccess'] ?? false;
        });
      }
    } catch (e) {
      debugPrint('Error checking edit access: $e');
    }
  }

  void _showNextFloatingGift() {
    if (_currentFloatingGift != null || _giftAnimationQueue.isEmpty) return;
    setState(() {
      _currentFloatingGift = _giftAnimationQueue.removeAt(0);
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _currentFloatingGift = null;
        });
        if (_giftAnimationQueue.isNotEmpty) {
          Future.delayed(
              const Duration(milliseconds: 300), _showNextFloatingGift);
        }
      }
    });
  }

  void _startTimedMessageCleanup() {
    _messageCleanupTimer?.cancel();
    _messageCleanupTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      bool needsUpdate = _localTimedMessages.any(
        (msg) =>
            msg.removalTimestamp != null && msg.removalTimestamp!.isBefore(now),
      );
      if (needsUpdate && mounted) {
        setState(() {
          _localTimedMessages.removeWhere(
            (msg) =>
                msg.removalTimestamp != null &&
                msg.removalTimestamp!.isBefore(now),
          );
        });
      }
    });
  }

  bool _isSendingGift = false;

  Future<void> _sendGift(Gift gift) async {
    if (!mounted || _isSendingGift || gift == null) return;

    try {
      setState(() {
        _isSendingGift = true;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('You must be logged in to send gifts')),
          );
        }
        return;
      }

      final username = user.displayName ?? 'Anonymous';
      final userId = user.uid;

      // Deduct coins from user's account in Cosmos DB
      try {
        await _cosmosService.updateOne(
          'users',
          userId,
          {
            r'$inc': {'exclusive_coins': -gift.coins}
          },
        );
        debugPrint(
            'Successfully deducted ${gift.coins} coins from user $userId');
      } catch (e) {
        debugPrint('Failed to deduct coins: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to deduct coins: $e')),
          );
        }
        return;
      }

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

      await _cosmosService.insertOne(
        'messages',
        {
          'id': const Uuid().v4(),
          'type': 'gift',
          'senderId': userId,
          'senderName': username,
          'message': '',
          'giftId': gift.id,
          'giftName': gift.name,
          'giftValue': gift.value,
          'giftIcon': gift.icon,
          'coins': gift.coins,
          'avatarText': username[0].toUpperCase(),
          'avatarColor': avatarColor.value,
          'timestamp': DateTime.now().toIso8601String(),
          'roomId': widget.call.callCid.id,
        },
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${widget.call.callCid.id}"]'
        },
      );

      if (mounted) {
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
              giftCoins: gift.coins,
              removalTimestamp: DateTime.now().add(const Duration(seconds: 10)),
            ),
          );
          _giftAnimationQueue.add({'icon': gift.icon, 'key': UniqueKey()});
          if (_currentFloatingGift == null) {
            _showNextFloatingGift();
          }
          _coinBalance =
              (_coinBalance - gift.coins.toInt()).clamp(0, _coinBalance);
        });
      }
    } catch (e) {
      debugPrint('Failed to send gift: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to send gift. Please try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingGift = false;
          _showGiftPicker = false;
        });
      }
    }
  }
}
