import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class BattleTimer extends StatefulWidget {
  final String battleId;
  final VoidCallback? onTimerEnd;
  const BattleTimer({required this.battleId, this.onTimerEnd, Key? key}) : super(key: key);

  @override
  State<BattleTimer> createState() => _BattleTimerState();
}

class _BattleTimerState extends State<BattleTimer> {
  int remaining = 0;
  Timer? _timer;
  int? _endTime;

  void startTicking(int endTime) {
    _timer?.cancel();
    _endTime = endTime;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final newRemaining = endTime - now;
      if (newRemaining <= 0) {
        _timer?.cancel();
        setState(() => remaining = 0);
        if (widget.onTimerEnd != null) widget.onTimerEnd!();
      } else {
        setState(() => remaining = newRemaining);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('battles').doc(widget.battleId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CircularProgressIndicator();
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final Timestamp? startTimestamp = data['battleStartTime'];
        final int duration = data['battleDuration'] ?? 0;
        final bool ended = data['battleEnded'] ?? false;

        if (startTimestamp == null) return const Text("Waiting to start...");

        final startTime = startTimestamp.seconds;
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final endTime = startTime + duration;

        // Start ticking if not already started or if endTime changed
        if (_endTime != endTime) {
          startTicking(endTime);
        }

        if (ended || remaining <= 0) {
          return const Text("Battle Ended");
        } else {
          final minutes = (remaining ~/ 60).toString().padLeft(2, '0');
          final seconds = (remaining % 60).toString().padLeft(2, '0');
          return Text("$minutes:$seconds", style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white));
        }
      },
    );
  }
} 