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
  DateTime? _startTime; // Added to track the start time of the song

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
    _startTime = DateTime.now(); // Set the start time when tracking begins

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _accumulatedSeconds++;
      _coinSecondsAccumulated++;

      // When we reach 30 seconds for the first time, update play count once
      if (!_playCountUpdated && _accumulatedSeconds >= 30) {
        print('[DEBUG][TRACKER] Reached 30 seconds - updating play count');
        _updateStats(playCountUpdate: true, seconds: 30);
        _playCountUpdated = true;
      } else if (_playCountUpdated) {
        // After the first 30 seconds, update every full 15-second interval (listening time only)
        int intervalsPassed = ((_accumulatedSeconds - 30) / 15).floor();
        if (intervalsPassed > _extraIntervals) {
          print('[DEBUG][TRACKER] Updating additional ${15} seconds (no play count)');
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

    // Add history entry if any time was accumulated and startTime is set
    if (_accumulatedSeconds > 0 && _startTime != null) {
      _addHistoryEntry(_accumulatedSeconds, _startTime!);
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
    _startTime = null; // Reset start time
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

  /// Add a history entry for the listening session
Future<void> _addHistoryEntry(int totalSeconds, DateTime startTime) async {
  final user = _auth.currentUser;
  if (user == null || user.email == null) return;
  final String userEmail = user.email!;

  try {
    Map<String, dynamic> songEntry = {
      'songId': songId,
      'songName': songName,
      'username': username,
      'timestamp': startTime.toIso8601String(),
      'duration': totalSeconds,
    };

    final historyDoc = await _cosmosService.findOne(
        'userListeningHistory', userEmail,
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$userEmail"]'});

    // Check if the response is an error (e.g., "NotFound")
    bool isError = historyDoc == null ||
        (historyDoc is Map &&
            (historyDoc.containsKey('code') || historyDoc.containsKey('message')));

    if (!isError) {
      // Document exists, update it
      Map<String, dynamic> updatedDoc = Map.from(historyDoc as Map);
      updatedDoc['songs'] = (updatedDoc['songs'] ?? [])..add(songEntry);
      await _cosmosService.updateOne(
          'userListeningHistory', userEmail, updatedDoc,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$userEmail"]'});
    } else {
      // Document doesn’t exist, create a new one
      await _cosmosService.insertOne('userListeningHistory', {
        'id': userEmail,
        'songs': [songEntry],
      }, extraHeaders: {'x-ms-documentdb-partitionkey': '["$userEmail"]'});
    }
  } catch (e) {
    print('Error adding history entry: $e');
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

      // Helper to convert all DateTime values to ISO8601 strings
      dynamic convertDateTimes(dynamic value) {
        if (value is DateTime) {
          return value.toIso8601String();
        } else if (value is Map) {
          // Explicitly cast to prevent type inference issues.
          return Map<String, dynamic>.from(
              value.map((k, v) => MapEntry(k.toString(), convertDateTimes(v))));
        } else if (value is List) {
          return value.map(convertDateTimes).toList();
        }
        return value;
      }

      // User stats
      print('[DEBUG][userListeningStats] Finding user: $userEmail');
      final userDoc = await _cosmosService.findOne(
          'userListeningStats', userEmail,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$userEmail"]'});
      print('[DEBUG][userListeningStats] findOne returned: $userDoc');
      Map<String, dynamic> userData;
      bool userDocIsError = userDoc == null ||
          (userDoc is Map &&
              ((userDoc as Map?)?.containsKey('code') == true ||
                  (userDoc as Map?)?.containsKey('message') == true));
      if (!userDocIsError) {
        userData = Map<String, dynamic>.from(userDoc as Map);
      } else {
        userData = {};
        if (userDoc is Map &&
            (((userDoc as Map?)?.containsKey('code') == true) ||
                ((userDoc as Map?)?.containsKey('message') == true))) {
          print(
              '[DEBUG][userListeningStats] Skipping corrupted document with error fields.');
        }
      }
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
      // Increment play count for each session that reaches 30+ seconds
      if (playCountUpdate) {
        int currentPlayCount = userData['songs'][songId]['playCount'] ?? 0;
        print('[DEBUG][PLAY_COUNT] New play session reached 30s threshold, incrementing play count');
        userData['songs'][songId]['playCount'] = currentPlayCount + 1;
        print('[DEBUG][PLAY_COUNT] New play count: ${currentPlayCount + 1}');
      }
      userData['artists.$username'] =
          (userData['artists.$username'] ?? 0) + seconds;
      userData['lastActivity'] = timestamp;
      final safeUserData = convertDateTimes(userData);
      if (!userDocIsError) {
        try {
          print(
              '[DEBUG][userListeningStats] Updating user: $userEmail, Data: ' +
                  safeUserData.toString());
          await _cosmosService.updateOne(
              'userListeningStats', userEmail, safeUserData,
              extraHeaders: {'x-ms-documentdb-partitionkey': '["$userEmail"]'});
          print('[DEBUG][userListeningStats] Update complete.');
        } catch (e) {
          print('[DEBUG][userListeningStats] Update error: $e');
        }
      } else {
        try {
          print(
              '[DEBUG][userListeningStats] Inserting user: $userEmail, Data: ' +
                  safeUserData.toString());
          final userInsertResp =
              await _cosmosService.insertOne('userListeningStats', {
            'id': userEmail,
            ...safeUserData,
          }, extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$userEmail"]'
          });
          print('[DEBUG][userListeningStats] Insert response: ' +
              userInsertResp.toString());
        } catch (e2) {
          print('[DEBUG][userListeningStats] Insert error: $e2');
        }
      }

      // Song stats
      print('[DEBUG][songStats] Finding song: $songId');
      final songDoc = await _cosmosService.findOne('songStats', songId,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$songId"]'});
      print('[DEBUG][songStats] findOne returned: $songDoc');
      Map<String, dynamic> songData;
      bool songDocIsError = songDoc == null ||
          (songDoc is Map &&
              ((songDoc as Map?)?.containsKey('code') == true ||
                  (songDoc as Map?)?.containsKey('message') == true));
      if (!songDocIsError) {
        songData = Map<String, dynamic>.from(songDoc as Map);
      } else {
        songData = {};
        if (songDoc is Map &&
            (((songDoc as Map?)?.containsKey('code') == true) ||
                ((songDoc as Map?)?.containsKey('message') == true))) {
          print(
              '[DEBUG][songStats] Skipping corrupted document with error fields.');
        }
      }
      songData['songName'] = songName;
      songData['username'] = username;
      songData['totalListeningTime'] =
          (songData['totalListeningTime'] ?? 0) + seconds;
      songData['lastPlayed'] = timestamp;
      if (playCountUpdate) {
        songData['playCount'] = (songData['playCount'] ?? 0) + 1;
      }
      final safeSongData = convertDateTimes(songData);
      if (!songDocIsError) {
        try {
          print('[DEBUG][songStats] Updating song: $songId, Data: ' +
              safeSongData.toString());
          await _cosmosService.updateOne('songStats', songId, safeSongData,
              extraHeaders: {'x-ms-documentdb-partitionkey': '["$songId"]'});
          print('[DEBUG][songStats] Update complete.');
        } catch (e) {
          print('[DEBUG][songStats] Update error: $e');
        }
      } else {
        try {
          print('[DEBUG][songStats] Inserting song: $songId, Data: ' +
              safeSongData.toString());
          final songInsertResp = await _cosmosService.insertOne('songStats', {
            'id': songId,
            ...safeSongData,
          }, extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$songId"]'
          });
          print('[DEBUG][songStats] Insert response: ' +
              songInsertResp.toString());
        } catch (e2) {
          print('[DEBUG][songStats] Insert error: $e2');
        }
      }

      // Artist-song stats
      final artistSongId = '$username-$songId';
      print('[DEBUG][artistSongStats] Finding artist-song: $artistSongId');
      final artistSongDoc = await _cosmosService.findOne(
          'artistSongStats', artistSongId,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$artistSongId"]'});
      print('[DEBUG][artistSongStats] findOne returned: $artistSongDoc');
      Map<String, dynamic> artistSongData;
      bool artistSongDocIsError = artistSongDoc == null ||
          (artistSongDoc is Map &&
              ((artistSongDoc as Map?)?.containsKey('code') == true ||
                  (artistSongDoc as Map?)?.containsKey('message') == true));
      if (!artistSongDocIsError) {
        artistSongData = Map<String, dynamic>.from(artistSongDoc as Map);
      } else {
        artistSongData = {};
        if (artistSongDoc is Map &&
            (((artistSongDoc as Map?)?.containsKey('code') == true) ||
                ((artistSongDoc as Map?)?.containsKey('message') == true))) {
          print(
              '[DEBUG][artistSongStats] Skipping corrupted document with error fields.');
        }
      }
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
      final safeArtistSongData = convertDateTimes(artistSongData);
      if (!artistSongDocIsError) {
        try {
          print(
              '[DEBUG][artistSongStats] Updating artist-song: $artistSongId, Data: ' +
                  safeArtistSongData.toString());
          await _cosmosService.updateOne(
              'artistSongStats', artistSongId, safeArtistSongData,
              extraHeaders: {
                'x-ms-documentdb-partitionkey': '["$artistSongId"]'
              });
          print('[DEBUG][artistSongStats] Update complete.');
        } catch (e) {
          print('[DEBUG][artistSongStats] Update error: $e');
        }
      } else {
        try {
          print(
              '[DEBUG][artistSongStats] Inserting artist-song: $artistSongId, Data: ' +
                  safeArtistSongData.toString());
          final artistSongInsertResp =
              await _cosmosService.insertOne('artistSongStats', {
            'id': artistSongId,
            ...safeArtistSongData,
          }, extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$artistSongId"]'
          });
          print('[DEBUG][artistSongStats] Insert response: ' +
              artistSongInsertResp.toString());
        } catch (e2) {
          print('[DEBUG][artistSongStats] Insert error: $e2');
        }
      }

      print(
          'Updated stats for $songName: +$seconds seconds${playCountUpdate ? " (play counted)" : ""}');
    } catch (e) {
      print('Error updating stats: $e');
    }
  }
}