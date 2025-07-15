import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'dart:math';
import 'package:websonix/services/cosmos_rest_service.dart';

class RouletteService {
  final String roomId;
  final Function(String, String, bool) onControllerChanged;

  Timer? _rotationTimer;
  final Random _random = Random();
  List<String> _participants = [];
  bool _isActive = false;

  RouletteService({required this.roomId, required this.onControllerChanged});

  Future<void> startRoulette() async {
    _isActive = true;
    await _fetchParticipants();
    _selectRandomController();

    // Start rotation timer to change controller every 20 seconds
    _rotationTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_isActive) {
        _selectRandomController();
      }
    });
  }

  Future<void> _fetchParticipants() async {
    try {
      _participants = [];
      final cosmos = CosmosRestService();
      final docs = await cosmos.find('audio_rooms', {'_id': roomId});
      if (docs.isEmpty) return;
      final roomDoc = docs.first;
      final hostId = roomDoc['hostId'];
      if (hostId != null) {
        _participants.add(hostId);
      }
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && !_participants.contains(currentUser.uid)) {
        _participants.add(currentUser.uid);
      }
      final participantsDocs =
          await cosmos.find('participants', {'roomId': roomId});
      for (var doc in participantsDocs) {
        final userId = doc['userId'];
        if (!_participants.contains(userId)) {
          _participants.add(userId);
        }
      }
      debugPrint(
          'Fetched  [38;5;10m${_participants.length} [0m participants for roulette');
    } catch (e) {
      debugPrint('Error fetching participants: $e');
    }
  }

  Future<void> _selectRandomController() async {
    if (_participants.isEmpty) return;
    final randomIndex = _random.nextInt(_participants.length);
    final newControllerId = _participants[randomIndex];
    String controllerName = "Anonymous";
    try {
      final cosmos = CosmosRestService();
      final docs = await cosmos.find('users', {'_id': newControllerId});
      final userDoc = docs.isNotEmpty ? docs.first : null;
      controllerName = userDoc?['displayName'] ??
          FirebaseAuth.instance.currentUser?.displayName ??
          "Anonymous";
    } catch (e) {
      debugPrint('Error fetching controller name: $e');
    }
    onControllerChanged(newControllerId, controllerName, true);
    debugPrint('New roulette controller: $newControllerId ($controllerName)');
  }

  void manuallySelectController(String userId) {
    if (!_participants.contains(userId)) {
      _participants.add(userId);
    }

    onControllerChanged(userId, "Anonymous", true);
    debugPrint('Manually selected controller: $userId');
  }

  Future<void> stopRoulette() async {
    _isActive = false;
    _rotationTimer?.cancel();
    _rotationTimer = null;
    final cosmos = CosmosRestService();
    final docs = await cosmos.find('audio_rooms', {'_id': roomId});
    final roomDoc = docs.isNotEmpty ? docs.first : null;
    final hostId = roomDoc?['hostId'];
    if (hostId != null) {
      onControllerChanged(hostId, "Host", true);
    }
  }

  void dispose() {
    _rotationTimer?.cancel();
    _rotationTimer = null;
    _isActive = false;
  }
}
