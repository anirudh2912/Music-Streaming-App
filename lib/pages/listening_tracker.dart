import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class ListeningTracker {
  // CosmosRestService will be used for DB operations
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final CosmosRestService _cosmosService = CosmosRestService();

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
  final String username; // Use username instead of artistName

  ListeningTracker({
    required this.songId,
    required this.songName,
    required this.username,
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

    try {
      final doc = await _cosmosService.findOne('coins', userEmail);
      if (doc != null) {
        await _cosmosService.updateOne('coins', userEmail, {
          'coins': (doc['coins'] ?? 0) + coinsToAward,
          'lastUpdated': DateTime.now(),
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$userEmail"]'
        });
      } else {
        await _cosmosService.insertOne('coins', {
          '_id': userEmail,
          'coins': coinsToAward,
          'lastUpdated': DateTime.now(),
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
    final String userUid = user.uid;
    final String userName = user.displayName ?? 'Unknown';
    final today = DateTime.now().toIso8601String().substring(0, 10);

    try {
      final timestamp = DateTime.now();

      // User stats
      final userDoc =
          await _cosmosService.findOne('userListeningStats', userEmail);
      Map<String, dynamic> userData = userDoc ?? {};
      userData['totalListeningTime'] =
          (userData['totalListeningTime'] ?? 0) + seconds;
      userData['songs'] ??= {};
      userData['songs'][songId] ??= {
        'songName': songName,
        'username': username,
        'listeningTime': 0,
        'lastListened': timestamp,
        'playCount': 0,
      };
      userData['songs'][songId]['listeningTime'] =
          (userData['songs'][songId]['listeningTime'] ?? 0) + seconds;
      userData['songs'][songId]['lastListened'] = timestamp;
      if (playCountUpdate) {
        userData['songs'][songId]['playCount'] =
            (userData['songs'][songId]['playCount'] ?? 0) + 1;
      }
      userData['artists.$username'] =
          (userData['artists.$username'] ?? 0) + seconds;
      userData['lastActivity'] = timestamp;
      await _cosmosService.updateOne('userListeningStats', userEmail, userData,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$userEmail"]'});

      // Song stats
      final songDoc = await _cosmosService.findOne('songStats', songId);
      Map<String, dynamic> songData = songDoc ?? {};
      songData['songName'] = songName;
      songData['username'] = username;
      songData['totalListeningTime'] =
          (songData['totalListeningTime'] ?? 0) + seconds;
      songData['lastPlayed'] = timestamp;
      if (playCountUpdate) {
        songData['playCount'] = (songData['playCount'] ?? 0) + 1;
      }
      await _cosmosService.updateOne('songStats', songId, songData,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$songId"]'});

      // Artist-song stats
      final artistSongId = '$username-$songId';
      final artistSongDoc =
          await _cosmosService.findOne('artistSongStats', artistSongId);
      Map<String, dynamic> artistSongData = artistSongDoc ?? {};
      artistSongData['songId'] = songId;
      artistSongData['songName'] = songName;
      artistSongData['username'] = username;
      artistSongData['totalListeningTime'] =
          (artistSongData['totalListeningTime'] ?? 0) + seconds;
      artistSongData['lastPlayed'] = timestamp;
      artistSongData['listeners'] ??= {};
      artistSongData['listeners'][userUid] ??= {'name': userName, 'daily': {}};
      artistSongData['listeners'][userUid]['name'] = userName;
      artistSongData['listeners'][userUid]['daily'] ??= {};
      artistSongData['listeners'][userUid]['daily']
          [today] ??= {'listeningTime': 0, 'playCount': 0};
      artistSongData['listeners'][userUid]['daily'][today]['listeningTime'] =
          (artistSongData['listeners'][userUid]['daily'][today]
                      ['listeningTime'] ??
                  0) +
              seconds;
      if (playCountUpdate) {
        artistSongData['playCount'] = (artistSongData['playCount'] ?? 0) + 1;
        artistSongData['listeners'][userUid]['daily'][today]['playCount'] =
            (artistSongData['listeners'][userUid]['daily'][today]
                        ['playCount'] ??
                    0) +
                1;
      }
      await _cosmosService.updateOne(
          'artistSongStats', artistSongId, artistSongData);

      // History entry
      if (playCountUpdate) {
        Map<String, dynamic> historyData = {
          'userEmail': userEmail,
          'songId': songId,
          'songName': songName,
          'username': username,
          'timestamp': timestamp,
          'duration': seconds,
        };
        await _cosmosService.insertOne('userListeningHistory', historyData);
      }

      print(
          'Updated stats for $songName: +$seconds seconds${playCountUpdate ? " (play counted)" : ""}');
    } catch (e) {
      print('Error updating stats: $e');
    }
  }
}
