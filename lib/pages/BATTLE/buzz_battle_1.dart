import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as sv;
import 'package:stream_video_flutter/stream_video_flutter.dart'
    show CallParticipantState, CallState, SfuTrackType;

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
  int _timeLeft = 5 * 60; // 5 min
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active video streams available')),
      );
    }

    // Initialize call state subscription
    _callSub = _call.state.listen(_updateCallState);
    _updateCallState(_call.state.value);

    // Start timers
    _startBattleTimer();
    _startReconnectTimer();

    // Update streamStatus and fetch votes
    _updateStreamStatus();
    _fetchVotes();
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
          await _call.setCameraEnabled(true);
          await _call.setMicrophoneEnabled(true);
          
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
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
        if (_timeLeft <= 120 && !_isVotingTime) _startVoting();
      } else {
        _battleTimer.cancel();
        _showFinalResults();
      }
    });
  }

  void _startVoting() {
    setState(() {
      _isVotingTime = true;
      _timeLeft = 120;
    });

    _votingTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        t.cancel();
        _showFinalResults();
      }
    });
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
        backgroundColor: const Color(0xFFB0B0B0),
        body: Column(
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
      );

  // Header
  Widget _header() => Container(
        color: const Color(0xFF6C2EB7),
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
          color: const Color(0xFFB0B0B0),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(txt,
            style: const TextStyle(
                color: Colors.black, fontWeight: FontWeight.w600, fontSize: 16)),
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
                color: Colors.black,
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

  // Bottom bar
  Widget _bottomBar() => Container(
        color: const Color(0xFF2D1152),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(children: [
          Image.asset(
            'assets/giftpack/applause.png',
            width: 28,
            height: 28,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.card_giftcard,
              color: Colors.purpleAccent,
              size: 28,
            ),
          ),
          const Spacer(),
          Image.asset(
            'assets/share.png',
            width: 28,
            height: 28,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.share,
              color: Colors.white,
              size: 28,
            ),
          ),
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
}