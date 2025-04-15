import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:math';

class RouletteService {
  final String roomId;
  final Function(String, String) onControllerChanged;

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

      // Get the room document first
      final roomDoc = await FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(roomId)
          .get();

      if (!roomDoc.exists) return;

      // Always include the host
      final hostId = roomDoc.data()?['hostId'];
      if (hostId != null) {
        _participants.add(hostId);
      }

      // Get all users from the call state instead of active_users collection
      // This uses the Stream Video SDK's participant data
      // We'll use a listener approach since this needs to be dynamic

      // Add current user if not already included
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && !_participants.contains(currentUser.uid)) {
        _participants.add(currentUser.uid);
      }

      // Get other participants from Firestore
      // You should have a listener in AudioStreamView that updates this collection
      // every time participants join or leave
      final participantsSnapshot = await FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(roomId)
          .collection('participants')
          .get();

      for (var doc in participantsSnapshot.docs) {
        final userId = doc.id;
        if (!_participants.contains(userId)) {
          _participants.add(userId);
        }
      }

      debugPrint('Fetched ${_participants.length} participants for roulette');
    } catch (e) {
      debugPrint('Error fetching participants: $e');
    }
  }

  Future<void> _selectRandomController() async {
    if (_participants.isEmpty) return;

    // Get random participant ID
    final randomIndex = _random.nextInt(_participants.length);
    final newControllerId = _participants[randomIndex];

    // Fetch the user's display name
    String controllerName = "Anonymous";
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(newControllerId)
          .get();

      controllerName = userDoc.data()?['displayName'] ??
          FirebaseAuth.instance.currentUser?.displayName ??
          "Anonymous";
    } catch (e) {
      debugPrint('Error fetching controller name: $e');
    }

    // Notify callback with both id and name
    onControllerChanged(newControllerId, controllerName);
    debugPrint('New roulette controller: $newControllerId ($controllerName)');
  }

  void manuallySelectController(String userId) {
    if (!_participants.contains(userId)) {
      _participants.add(userId);
    }

    onControllerChanged(userId, "Anonymous");
    debugPrint('Manually selected controller: $userId');
  }

  void stopRoulette() {
    _isActive = false;
    _rotationTimer?.cancel();
    _rotationTimer = null;

    // Return control to host
    final hostId = FirebaseFirestore.instance
        .collection('audio_rooms')
        .doc(roomId)
        .get()
        .then((doc) => doc.data()?['hostId'])
        .catchError((e) => null);

    hostId.then((id) {
      if (id != null) {
        onControllerChanged(id, "Host");
      }
    });
  }

  void dispose() {
    _rotationTimer?.cancel();
    _rotationTimer = null;
    _isActive = false;
  }
}
