import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ListeningTracker {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Timer? _timer;
  int _accumulatedSeconds = 0;
  bool _playCountUpdated =
      false; // Indicates whether we've already recorded the play count
  int _extraIntervals =
      0; // Number of 15-second intervals processed after the initial 30 seconds
  bool _isTracking = false; // Flag to track if we're currently tracking
  int _coinSecondsAccumulated = 0; // Track seconds for coin awarding

  // Song and artist details.
  final String songId; // Unique identifier for the song
  final String songName;
  final String artistName;

  ListeningTracker({
    required this.songId,
    required this.songName,
    required this.artistName,
  });

  /// Call this method when the song starts playing.
  void startTracking() {
    // If already tracking, don't start again
    if (_isTracking) return;

    _isTracking = true;
    _accumulatedSeconds = 0;
    _playCountUpdated = false;
    _extraIntervals = 0;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _accumulatedSeconds++;
      _coinSecondsAccumulated++;

      // When we reach 30 seconds for the first time, update play count once
      if (!_playCountUpdated && _accumulatedSeconds >= 30) {
        _updateStats(playCountUpdate: true, seconds: 30);
        _playCountUpdated = true;
      } else if (_playCountUpdated) {
        // After the first 30 seconds, update every full 15-second interval (listening time only)
        int intervalsPassed = ((_accumulatedSeconds - 30) / 15).floor();
        if (intervalsPassed > _extraIntervals) {
          _updateStats(playCountUpdate: false, seconds: 15);
          _extraIntervals = intervalsPassed;
        }
      }

      // Check if user has accumulated 100 seconds for a coin
      if (_coinSecondsAccumulated >= 100) {
        _awardCoins(coinsToAward: 1);
        _coinSecondsAccumulated = 0; // Reset accumulated seconds for coins
      }
    });
  }

  /// Call this when the song is paused, stopped, or changed.
  /// It will also update any leftover seconds (if the last interval was incomplete).
  void stopTracking() {
    if (!_isTracking) return;

    _timer?.cancel();
    _timer = null;

    if (_playCountUpdated) {
      // Calculate any leftover seconds after the last complete 15-second interval.
      int remainder = (_accumulatedSeconds - 30) % 15;
      if (remainder > 0) {
        _updateStats(playCountUpdate: false, seconds: remainder);
      }
    } else if (_accumulatedSeconds > 0) {
      // If the song was stopped before reaching 30 seconds, still record the time
      // but don't increment play count
      _updateStats(playCountUpdate: false, seconds: _accumulatedSeconds);
    }

    _isTracking = false;
  }

  /// Completely resets the tracker, clearing all internal state.
  void reset() {
    _timer?.cancel();
    _timer = null;
    _accumulatedSeconds = 0;
    _playCountUpdated = false;
    _extraIntervals = 0;
    _isTracking = false;
    _coinSecondsAccumulated = 0;
  }

  /// Award coins to the user based on listening time
  Future<void> _awardCoins({required int coinsToAward}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) return;
    final String userEmail = user.email!;

    // Reference to the coins collection document
    final DocumentReference coinsDocRef =
        _firestore.collection('coins').doc(userEmail);

    try {
      // First try to get the current document to check if it exists
      final docSnapshot = await coinsDocRef.get();

      if (docSnapshot.exists) {
        // Document exists, update the coins field
        await coinsDocRef.update({
          'coins': FieldValue.increment(coinsToAward),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        // Document doesn't exist, create it with initial coins value
        await coinsDocRef.set({
          'coins': coinsToAward,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }

      print(
          'Awarded $coinsToAward coin(s) to $userEmail for listening to $songName');
    } catch (e) {
      print('Error awarding coins: $e');
    }
  }

  /// Update Firestore statistics.
  /// - If [playCountUpdate] is true, it records the first 30-second threshold (including the play count).
  /// - Otherwise, it just adds additional listening time.
  Future<void> _updateStats(
      {required bool playCountUpdate, required int seconds}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) return;
    final String userEmail = user.email!;

    // References to our Firestore documents
    final DocumentReference userDocRef =
        _firestore.collection('userListeningStats').doc(userEmail);
    final DocumentReference songDocRef =
        _firestore.collection('songStats').doc(songId);
    final DocumentReference artistDocRef =
        _firestore.collection('artistStats').doc(artistName);
    final DocumentReference artistSongDocRef =
        _firestore.collection('artistSongStats').doc('$artistName-$songId');

    // New document reference for history tracking
    final DocumentReference historyDocRef =
        userDocRef.collection('history').doc(DateTime.now().toIso8601String());

    WriteBatch batch = _firestore.batch();

    // Create a timestamp for this listening session
    final timestamp = FieldValue.serverTimestamp();

    // Build update data for the user's document
    Map<String, dynamic> userData = {
      'totalListeningTime': FieldValue.increment(seconds),
      'songs': {
        songId: {
          'listeningTime': FieldValue.increment(seconds),
          'songName': songName,
          'artistName': artistName,
          'lastListened': timestamp, // Add timestamp for last listened
        }
      },
      'artists.$artistName': FieldValue.increment(seconds),
      'lastActivity': timestamp, // Add timestamp for last activity
    };

    // Only increment play count once per song play
    if (playCountUpdate) {
      userData['songs'][songId]['playCount'] = FieldValue.increment(1);
    }

    batch.set(userDocRef, userData, SetOptions(merge: true));

    // Build update data for song stats
    Map<String, dynamic> songData = {
      'songName': songName,
      'artistName': artistName,
      'totalListeningTime': FieldValue.increment(seconds),
      'lastPlayed': timestamp, // Add timestamp for last played
    };
    if (playCountUpdate) {
      songData['playCount'] = FieldValue.increment(1);
    }
    batch.set(songDocRef, songData, SetOptions(merge: true));

    // Build update data for artist stats
    Map<String, dynamic> artistData = {
      'artistName': artistName,
      'totalListeningTime': FieldValue.increment(seconds),
      'lastPlayed': timestamp, // Add timestamp for last played
    };
    if (playCountUpdate) {
      artistData['playCount'] = FieldValue.increment(1);
    }
    batch.set(artistDocRef, artistData, SetOptions(merge: true));

    // Add the new artistSongStats collection to track play counts by artist-song
    Map<String, dynamic> artistSongData = {
      'songId': songId,
      'songName': songName,
      'artistName': artistName,
      'totalListeningTime': FieldValue.increment(seconds),
      'lastPlayed': timestamp, // Add timestamp for last played
    };
    if (playCountUpdate) {
      artistSongData['playCount'] = FieldValue.increment(1);
    }
    batch.set(artistSongDocRef, artistSongData, SetOptions(merge: true));

    // Add a history entry for this listening session
    if (playCountUpdate) {
      Map<String, dynamic> historyData = {
        'songId': songId,
        'songName': songName,
        'artistName': artistName,
        'timestamp': timestamp,
        'duration': seconds,
      };
      batch.set(historyDocRef, historyData);
    }

    try {
      await batch.commit();
      print(
          'Updated stats for $songName: +$seconds seconds${playCountUpdate ? " (play counted)" : ""}');
    } catch (e) {
      print('Error updating stats: $e');
    }
  }
}
