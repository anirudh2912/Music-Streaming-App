
import 'dart:async';
import 'dart:convert';
import 'package:websonix/services/webs_token_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as sv;
import 'package:stream_video_flutter/stream_video_flutter.dart'
    show CallParticipantState, CallState, SfuTrackType;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/components/live_chat_overlay.dart';
import 'buzz_vote_screen.dart';

// Gift model (same as live rooms)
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

// SentGift model (same as live rooms)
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

class BuzzBattle1 extends StatefulWidget {
  final sv.Call call;
  final List<CallParticipantState> participants;
  final String roomId;

  const BuzzBattle1({
    super.key,
    required this.call,
    required this.participants,
    required this.roomId,
  });

  @override
  State<BuzzBattle1> createState() => _BuzzBattle1State();
}

class _BuzzBattle1State extends State<BuzzBattle1> {
  // Timers
  late Timer _battleTimer;
  late Timer _votingTimer;
  late Timer _reconnectTimer;
  // Countdown in seconds. Used for both battle and voting phases.
  // Battle: 5 minutes (300s), Voting: 2 minutes (120s)
  int _timeLeft = 300;
  bool _isVotingTime = false;
  bool _isReconnecting = false;

  // Votes
  bool _hasVoted = false;
  String? _selectedArtistId;
  final Map<String, int> _votes = {'artist1': 0, 'artist2': 0};
  bool _showResults = false;
  String? _winnerId;
  final String _battleId = const Uuid().v4();
  final String _currentUserId = 'user_${DateTime.now().millisecondsSinceEpoch}';

  // Stream-video call
  late final sv.Call _call;
  late final StreamSubscription<CallState> _callSub;
  List<CallParticipantState> _participants = [];

  // Cosmos DB configuration
  static const String _cosmosDbEndpoint =
      'YOUR_COSMOS_DB_ENDPOINT'; // e.g., https://websonixsql.documents.azure.com:443
  static const String _cosmosDbKey = 'YOUR_COSMOS_DB_KEY';

  // Gift system (same as live rooms)
  int _coinBalance = 200;
  final List<Gift> _gifts = [
    Gift(id: '1', icon: 'lib/assets/giftpack/applause.png', coins: 5),
    Gift(id: '2', icon: 'lib/assets/giftpack/bird2.png', coins: 5),
    Gift(id: '3', icon: 'lib/assets/giftpack/bird.png', coins: 5),
    Gift(id: '4', icon: 'lib/assets/giftpack/coffeemug.png', coins: 5),
    Gift(id: '5', icon: 'lib/assets/giftpack/djremix.png', coins: 5),
    Gift(id: '6', icon: 'lib/assets/giftpack/guitarhead.png', coins: 5),
    Gift(id: '7', icon: 'lib/assets/giftpack/guitar.png', coins: 5),
    Gift(id: '8', icon: 'lib/assets/giftpack/headset.png', coins: 5),
    Gift(id: '9', icon: 'lib/assets/giftpack/heart.png', coins: 5),
    Gift(id: '10', icon: 'lib/assets/giftpack/jazz.png', coins: 5),
    Gift(id: '11', icon: 'lib/assets/giftpack/musicbee.png', coins: 5),
    Gift(id: '12', icon: 'lib/assets/giftpack/mic.png', coins: 5),
    Gift(id: '13', icon: 'lib/assets/giftpack/orchestra.png', coins: 5),
    Gift(id: '14', icon: 'lib/assets/giftpack/piano.png', coins: 5),
    Gift(id: '15', icon: 'lib/assets/giftpack/playmusic.png', coins: 5),
    Gift(id: '16', icon: 'lib/assets/giftpack/shark.png', coins: 5),
    Gift(id: '17', icon: 'lib/assets/giftpack/simphony.png', coins: 5),
    Gift(id: '18', icon: 'lib/assets/giftpack/singing.png', coins: 5),
    Gift(id: '19', icon: 'lib/assets/giftpack/violin.png', coins: 5),
    Gift(id: '20', icon: 'lib/assets/giftpack/skull.png', coins: 5),
    Gift(id: '21', icon: 'lib/assets/giftpack/sloth.png', coins: 5),
    Gift(id: '22', icon: 'lib/assets/giftpack/taperecorder.png', coins: 5),
    Gift(id: '23', icon: 'lib/assets/giftpack/gramaphone.png', coins: 5),
    Gift(id: '24', icon: 'lib/assets/giftpack/yo.png', coins: 5),
  ];
  final List<Map<String, dynamic>> _activeGiftAnimations = [];
  final List<SentGift> _activeSentGifts = [];
  bool _showGiftPicker = false;

  @override
  void initState() {
    super.initState();

    _call = widget.call;
    _participants =
        widget.participants.where((p) => p.videoTrack != null).toList();

    debugPrint('[BuzzBattle1] Initializing with call ID: ${_call.callCid.id}');
    debugPrint('[BuzzBattle1] Incoming participants: ${_participants.length}');
    for (var p in _participants) {
      debugPrint(
          '[BuzzBattle1] Participant: ${p.userId}, Name: ${p.name}, VideoTrack: ${p.videoTrack != null}');
    }

    if (_participants.isEmpty) {
      debugPrint('[BuzzBattle1] No participants with active video tracks');
      // Use post frame callback to show snackbar after widget is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No active video streams available')),
          );
        }
      });
    }

    // Initialize call state subscription
    _callSub = _call.state.listen(_updateCallState);

    // Use post frame callback to ensure widget is fully built before updating state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _updateCallState(_call.state.value);
      }
    });

    // Start timers
    _startBattleTimer();
    _startReconnectTimer();

    // Use post frame callback for async operations to ensure widget is fully built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Update streamStatus and fetch votes
        _updateStreamStatus();
        _fetchVotes();
        // Load user's coin balance from database
        _loadUserCoinBalance();
      }
    });
  }

  // Load user's coin balance from database (match live rooms: users.exclusive_coins)
  Future<void> _loadUserCoinBalance() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      debugPrint('[BuzzBattle1] Loading user exclusive_coins...');
      final cosmos = CosmosRestService();
      final userDoc = await cosmos.findOne('users', user.uid);

      if (userDoc != null && mounted) {
        setState(() {
          _coinBalance = (userDoc['exclusive_coins'] ?? 0) as int;
        });
        debugPrint('[BuzzBattle1] Loaded exclusive_coins: $_coinBalance');
      } else {
        debugPrint('[BuzzBattle1] User doc not found; setting coins to 0');
        if (mounted) {
          setState(() {
            _coinBalance = 0;
          });
        }
      }
    } catch (e) {
      debugPrint('[BuzzBattle1] Error loading exclusive_coins: $e');
    }
  }

  // Update streamStatus in Cosmos DB
  Future<void> _updateStreamStatus() async {
    try {
      final response = await http.patch(
        Uri.parse(
            '$_cosmosDbEndpoint/dbs/musicAppDB/colls/live_rooms/docs/${widget.roomId}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': _generateCosmosAuthToken('PATCH', 'docs',
              'dbs/musicAppDB/colls/live_rooms/docs/${widget.roomId}'),
          'x-ms-documentdb-partitionkey': '["${widget.roomId}"]',
        },
        body: jsonEncode({'streamStatus': 'live'}),
      );

      if (response.statusCode == 200) {
        debugPrint('[BuzzBattle1] Updated streamStatus to live');
      } else {
        debugPrint('[BuzzBattle1] Failed to update streamStatus: ${response.body}');
      }
    } catch (e) {
      debugPrint('[BuzzBattle1] Error updating streamStatus: $e');
    }
  }

  // Generate Cosmos DB authorization token (placeholder)
  String _generateCosmosAuthToken(String verb, String resourceType, String resourceId) {
    // Replace with your actual token generation logic
    return 'type=master&ver=1.0&sig=YOUR_GENERATED_SIGNATURE';
  }

  // Fetch votes from Cosmos DB
  Future<void> _fetchVotes() async {
    try {
      final response = await http.post(
        Uri.parse('$_cosmosDbEndpoint/dbs/musicAppDB/colls/votes/docs'),
        headers: {
          'Content-Type': 'application/query+json',
          'Authorization': _generateCosmosAuthToken('POST', 'docs',
              'dbs/musicAppDB/colls/votes'),
          'x-ms-documentdb-partitionkey': '["$_battleId"]',
        },
        body: jsonEncode({
          'query': 'SELECT * FROM c WHERE c.battleId = @battleId',
          'parameters': [
            {'name': '@battleId', 'value': _battleId}
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final votes = (data['Documents'] as List<dynamic>?) ?? [];
        setState(() {
          _votes['artist1'] = votes
              .where((v) => v['artistId'] == 'artist1')
              .length;
          _votes['artist2'] = votes
              .where((v) => v['artistId'] == 'artist2')
              .length;
        });
        debugPrint('[BuzzBattle1] Fetched votes: $_votes');
      } else {
        debugPrint('[BuzzBattle1] Failed to fetch votes: ${response.body}');
      }
    } catch (e) {
      debugPrint('[BuzzBattle1] Error fetching votes: $e');
    }
  }

  // Monitor and reconnect WebRTC
  void _startReconnectTimer() {
    _reconnectTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted || _isReconnecting) return;

      final currentParticipants = _call.state.value.callParticipants;
      final hasActiveVideoTrack = currentParticipants.any((p) => p.videoTrack != null);

      if (!hasActiveVideoTrack && _participants.isNotEmpty) {
        debugPrint('[BuzzBattle1] No active video tracks, attempting reconnection');
        setState(() => _isReconnecting = true);
        try {
          await _call.join();
          debugPrint('[BuzzBattle1] Rejoined call');

          // Enable camera and microphone using the correct API for this version
          await _call.setCameraEnabled(enabled: true);
          await _call.setMicrophoneEnabled(enabled: true);

          debugPrint('[BuzzBattle1] Camera and microphone enabled');
          await Future.delayed(const Duration(milliseconds: 500));
          _updateCallState(_call.state.value);
        } catch (e) {
          debugPrint('[BuzzBattle1] Reconnection failed: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to reconnect video stream: $e')),
            );
          }
        } finally {
          if (mounted) {
            setState(() => _isReconnecting = false);
          }
        }
      }
    });
  }

  // Update call state
  void _updateCallState(CallState state) {
    if (!mounted) return;

    debugPrint('[BuzzBattle1] CallState update - Participants: ${state.callParticipants.length}');
    for (var p in state.callParticipants) {
      debugPrint(
          '[BuzzBattle1] Participant: ${p.userId}, Name: ${p.name}, VideoTrack: ${p.videoTrack != null}');
    }

    // Ensure we always have at least the current participants
    final newParticipants = state.callParticipants.where((p) => p.videoTrack != null).toList();
    if (newParticipants.isNotEmpty || _participants.isEmpty) {
      if (mounted) {
        setState(() {
          _participants = newParticipants.isNotEmpty
              ? newParticipants
              : _participants;
          debugPrint('[BuzzBattle1] Updated participants: ${_participants.length}');
        });
      }
    } else {
      debugPrint('[BuzzBattle1] No new video tracks, preserving: ${_participants.length}');
    }
  }

  // Timers
  void _startBattleTimer() {
    _battleTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      }

      if (_timeLeft == 0) {
        _battleTimer.cancel();
        _startVoting();
      }
    });
  }

  void _startVoting() {
    // Enter voting phase and set 2-minute timer (120 seconds)
    setState(() {
      _isVotingTime = true;
      _timeLeft = 120;
    });

    // Start voting countdown
    _votingTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      }

      if (_timeLeft == 0) {
        _votingTimer.cancel();
        if (mounted) {
          setState(() {
            _isVotingTime = false;
          });
        }
        _showFinalResults();
      }
    });

    // Navigate to vote screen with battle participants
    debugPrint('[BuzzBattle1] Starting voting with ${_participants.length} participants: ${_participants.map((p) => p.userId).toList()}');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BuzzVoteScreen(
          battleId: _battleId,
          participants: _participants.map((p) => p.userId).toList(),
          roomId: widget.roomId,
        ),
      ),
    );
  }

  // Votes
  Future<void> _submitVote(String artistId) async {
    if (_hasVoted) return;

    setState(() {
      _selectedArtistId = artistId;
      _hasVoted = true;
      _votes[artistId] = (_votes[artistId] ?? 0) + 1;
    });

    try {
      await http.post(
        Uri.parse('$_cosmosDbEndpoint/dbs/musicAppDB/colls/votes/docs'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': _generateCosmosAuthToken('POST', 'docs',
              'dbs/musicAppDB/colls/votes'),
          'x-ms-documentdb-partitionkey': '["$_battleId"]',
          'x-ms-documentdb-is-upsert': 'true',
        },
        body: jsonEncode({
          'id': 'vote_${DateTime.now().millisecondsSinceEpoch}',
          'battleId': _battleId,
          'voterId': _currentUserId,
          'artistId': artistId,
          'timestamp': DateTime.now().toIso8601String(),
          'roomId': widget.roomId,
        }),
      );
      debugPrint('[BuzzBattle1] Vote submitted for $artistId');
      _fetchVotes();
    } catch (e) {
      debugPrint('[BuzzBattle1] Failed to submit vote: $e');
    }
  }

  void _showFinalResults() {
    if (_votes.values.every((v) => v == 0)) return;
    final winner =
        _votes.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    setState(() {
      _winnerId = winner;
      _showResults = true;
    });
    debugPrint('[BuzzBattle1] Final results: Winner = $_winnerId, Votes = $_votes');
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  // Dispose
  @override
  void dispose() {
    _battleTimer.cancel();
    if (_isVotingTime) _votingTimer.cancel();
    _reconnectTimer.cancel();
    _callSub.cancel();
    super.dispose();
  }

  // UI
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF3A1100),
    body: Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF3A1100), Color(0xFF000000)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        Column(
          children: [
            _header(),
            Expanded(
              child: Column(
                children: [
                  _pane('artist1',
                      _participants.isNotEmpty ? _participants[0] : null),
                  Container(height: 2, color: Colors.red),
                  _pane('artist2',
                      _participants.length > 1 ? _participants[1] : null),
                ],
              ),
            ),
            _bottomBar(),
            _banner(),
          ],
        ),
        // Gift animations overlay
        ..._activeGiftAnimations.map((animation) => _buildGiftAnimation(animation)),
        // Gift picker overlay
        if (_showGiftPicker) _buildGiftPicker(),
      ],
    ),
  );

  // Header
  Widget _header() => Container(
    color: Colors.transparent,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _pill(_fmt(_timeLeft)),
        Row(children: [
          const Icon(Icons.remove_red_eye, color: Colors.white, size: 18),
          const SizedBox(width: 4),
          _pill('3.1K'),
        ]),
      ],
    ),
  );

  Widget _pill(String txt) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFF000000),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(txt,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
  );

  // Video pane
  Widget _pane(String id, CallParticipantState? p) {
    final placeholder = p?.videoTrack == null;
    final overlayVote = _isVotingTime && !_hasVoted;

    return Expanded(
      child: GestureDetector(
        onTap: overlayVote && !placeholder ? () => _submitVote(id) : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!placeholder)
              sv.StreamVideoRenderer(
                call: _call,
                videoTrackType: SfuTrackType.video,
                participant: p!,
              )
            else
              Container(
                color: Colors.transparent,
                alignment: Alignment.center,
                child: Image.asset(
                  id == 'artist1' ? 'assets/avatar1.png' : 'assets/avatar2.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Text(
                    'Waiting…',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            if (_isReconnecting)
              Container(
                color: Colors.black54,
                alignment: Alignment.center,
                child: const Text(
                  'Reconnecting…',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
              ),
            if (overlayVote)
              Container(
                color: Colors.black38,
                alignment: Alignment.center,
                child: const Text(
                  'VOTE',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold),
                ),
              ),
            if (_selectedArtistId == id)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                      color: Colors.green, shape: BoxShape.circle),
                  child: const Icon(Icons.check, color: Colors.white),
                ),
              ),
            if (!placeholder)
              Positioned(
                bottom: 10,
                left: 10,
                child: Text(
                  p!.name ?? 'Artist',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Gift sending functionality
  Future<void> _sendGift(Gift gift) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must be logged in to send a gift.')),
        );
      }
      return;
    }

    // Check exclusive coins balance
    if (_coinBalance < gift.coins) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not enough coins! Buy more to continue.'),
              duration: Duration(seconds: 2)),
        );
      }
      return;
    }

    // Check WEBS tokens balance before proceeding
    int currentWebsBalance = await WebsTokenService.getUserWebsBalance(user.uid);
    if (currentWebsBalance < gift.coins) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not enough WEBS tokens! Please get more to continue.'),
              duration: Duration(seconds: 2)),
        );
      }
      return;
    }

    final username = user.displayName ?? 'Anonymous';
    final userId = user.uid;
    final cosmos = CosmosRestService();

    // Create gift data with unique ID for partition key
    final giftId = const Uuid().v4();
    final giftData = {
      'id': giftId,
      'senderName': username,
      'senderId': userId,
      'icon': gift.icon,
      'coins': gift.coins,
      'avatarText': username[0].toUpperCase(),
      'avatarColor': Colors.blue.value,
      'timestamp': DateTime.now().toIso8601String(),
      'roomId': widget.roomId,
      'battleId': _battleId,
      'type': 'battle_gift',
      'giftName': gift.icon.split('/').last.split('.').first,
    };

    debugPrint('[BuzzBattle1] Attempting to send gift to Cosmos DB: ${giftData.toString()}');
    debugPrint('[BuzzBattle1] Room ID: ${widget.roomId}');
    debugPrint('[BuzzBattle1] Battle ID: $_battleId');
    debugPrint('[BuzzBattle1] Gift ID: $giftId');
    debugPrint('[BuzzBattle1] User Email: ${user.email}');
    debugPrint('[BuzzBattle1] Current Exclusive Coin Balance: $_coinBalance');
    debugPrint('[BuzzBattle1] Current WEBS Token Balance: $currentWebsBalance');
    debugPrint('[BuzzBattle1] Gift Cost: ${gift.coins}');

    try {
      // Save gift into messages collection
      debugPrint('[BuzzBattle1] Writing gift to messages collection...');
      await cosmos.insertOne(
        'messages',
        {
          'id': giftId,
          'type': 'gift',
          'senderId': userId,
          'senderName': username,
          'message': '',
          'giftId': gift.id,
          'giftName': gift.icon.split('/').last.split('.').first,
          'giftValue': gift.value,
          'giftIcon': gift.icon,
          'coins': gift.coins,
          'avatarText': username[0].toUpperCase(),
          'avatarColor': Colors.blue.value,
          'timestamp': DateTime.now().toIso8601String(),
          'roomId': widget.roomId,
        },
        extraHeaders: {'x-ms-documentdb-partitionkey': '["${widget.roomId}"]'},
      );

      // First deduct exclusive coins
      debugPrint('[BuzzBattle1] Deducting exclusive coins...');
      await cosmos.updateOne('users', userId, {r'$inc': {'exclusive_coins': -gift.coins}});
      debugPrint('[BuzzBattle1] Exclusive coins deducted successfully');

      // Now deduct WEBS tokens
      debugPrint('[BuzzBattle1] Deducting WEBS tokens...');
      bool websDeductionSuccess = await WebsTokenService.deductWebsTokens(
          userId, gift.coins);

      if (!websDeductionSuccess) {
        // Rollback exclusive coins deduction if WEBS token deduction fails
        debugPrint('[BuzzBattle1] WEBS token deduction failed, rolling back exclusive coins...');
        await cosmos.updateOne('users', userId, {r'$inc': {'exclusive_coins': gift.coins}});

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Failed to deduct WEBS tokens. Gift sending cancelled.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      debugPrint('[BuzzBattle1] WEBS tokens deducted successfully');

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Gift sent successfully! Both coins and WEBS tokens deducted.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Update local state and show animation only after successful deductions
      setState(() {
        _coinBalance -= gift.coins;
        _activeGiftAnimations.add({
          'icon': gift.icon,
          'key': UniqueKey(),
          'giftId': giftId,
        });
      });

      // Refresh coin balance from database to ensure consistency
      _loadUserCoinBalance();

      // Remove gift animation after 5 seconds
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) {
          setState(() {
            _activeGiftAnimations.removeWhere((anim) => anim['giftId'] == giftId);
          });
        }
      });

    } catch (e) {
      // If any operation fails, show error and don't update local state
      debugPrint('[BuzzBattle1] Gift sending failed: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to send gift: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }



  // Bottom bar
  Widget _bottomBar() => Container(
    color: Colors.transparent,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
    child: Row(children: [
      GestureDetector(
        onTap: () {
          setState(() {
            _showGiftPicker = true;
          });
        },
        child: Image.asset(
          'lib/assets/gift.png',
          width: 28,
          height: 28,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.card_giftcard,
            color: Colors.purpleAccent,
            size: 28,
          ),
        ),
      ),
      const Spacer(),
      // Replace share with chat toggle like live rooms
      Builder(builder: (context) {
        return GestureDetector(
          onTap: () {
            setState(() {
              _showGiftPicker = false;
            });
            showDialog(
              context: context,
              barrierColor: Colors.black54,
              builder: (_) {
                return Dialog(
                  backgroundColor: Colors.transparent,
                  insetPadding: EdgeInsets.zero,
                  child: SizedBox.expand(
                    child: LiveChatOverlay(
                      roomId: widget.roomId,
                      onClose: () => Navigator.of(context).pop(),
                      onGiftTap: () {
                        Navigator.of(context).pop();
                        setState(() {
                          _showGiftPicker = true;
                        });
                      },
                    ),
                  ),
                );
              },
            );
          },
          child: Image.asset(
            'lib/assets/chat.png',
            width: 28,
            height: 28,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.chat_bubble_outline,
              color: Colors.white,
              size: 28,
            ),
          ),
        );
      }),
      const Spacer(),
      Image.asset(
        'assets/superchat.png',
        width: 28,
        height: 28,
        errorBuilder: (context, error, stackTrace) => const Icon(
          Icons.favorite,
          color: Colors.redAccent,
          size: 28,
        ),
      ),
    ]),
  );

  // Banner
  Widget _banner() {
    if (_showResults && _winnerId != null) {
      return _status(
          'Battle Over!',
          '${_winnerId == 'artist1' ? 'Artist A' : 'Artist B'} wins! (${_votes[_winnerId]} votes)',
          Colors.green);
    }

    final txt = _isVotingTime
        ? _hasVoted
        ? 'You voted for ${_selectedArtistId == 'artist1' ? 'Artist A' : 'Artist B'}!'
        : 'Vote now! ${_fmt(_timeLeft)} left!'
        : 'Voting starts in ${_fmt(_timeLeft)}';

    return _status(null, txt,
        _isVotingTime ? Colors.green : const Color(0xFF7EE6F5));
  }

  Widget _status(String? head, String msg, Color c) => Container(
    color: c,
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      children: [
        if (head != null)
          Text(
            head,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 20),
          ),
        if (head != null) const SizedBox(height: 4),
        Text(
          msg,
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black,
              fontSize: 18),
        ),
      ],
    ),
  );

  // Gift animation widget
  Widget _buildGiftAnimation(Map<String, dynamic> animation) {
    return Positioned(
      left: MediaQuery.of(context).size.width * 0.1,
      bottom: MediaQuery.of(context).size.height * 0.3,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 500),
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, -50 * value),
            child: Opacity(
              opacity: value,
              child: Image.asset(
                animation['icon'],
                width: 60,
                height: 60,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.card_giftcard,
                  size: 60,
                  color: Colors.amber,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Gift picker widget
  Widget _buildGiftPicker() {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        child: Column(
          children: [
            const Spacer(),
            Container(
              height: MediaQuery.of(context).size.height * 0.6,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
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
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Text('$_coinBalance', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.monetization_on, color: Colors.amber, size: 16),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (_coinBalance == 0)
                              ElevatedButton.icon(
                                onPressed: () {
                                  // TODO: Implement buy more coins functionality
                                  setState(() {
                                    _showGiftPicker = false;
                                  });
                                },
                                icon: const Icon(Icons.currency_exchange, size: 16),
                                label: const Text('Buy More'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey[200],
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Gift grid
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                      ),
                      itemCount: _gifts.length,
                      itemBuilder: (context, index) {
                        final gift = _gifts[index];
                        return _buildGiftItem(gift);
                      },
                    ),
                  ),
                  // Close button
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _showGiftPicker = false;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[300],
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Close'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGiftItem(Gift gift) {
    final isAsset = gift.icon.endsWith('.png');
    return InkWell(
      onTap: () {
        if (_coinBalance < gift.coins) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Not enough coins! Buy more to continue.'), duration: Duration(seconds: 2)),
            );
          }
          return;
        }
        showDialog(
          context: context,
          builder: (context) {
            return Dialog(
              backgroundColor: Colors.black,
              child: Container(
                padding: const EdgeInsets.all(16),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: isAsset
                          ? Image.asset(gift.icon, width: 64, height: 64, errorBuilder: (c, e, s) => const Icon(Icons.card_giftcard))
                          : Text(gift.icon, style: const TextStyle(fontSize: 100)),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '${gift.coins} coins',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.monetization_on, color: Colors.amber, size: 16),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Send ${gift.icon.split('/').last.split('.').first.toUpperCase()} to your artist.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(120, 36),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _sendGift(gift);
                        setState(() {
                          _showGiftPicker = false;
                        });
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            gift.icon,
            width: 56,
            height: 56,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.card_giftcard,
              size: 56,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${gift.coins} coins',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 3),
              const Icon(Icons.monetization_on, color: Colors.amber, size: 12),
            ],
          ),
        ],
      ),
    );
  }
}
