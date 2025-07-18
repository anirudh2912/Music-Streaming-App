import 'package:flutter/material.dart';
import '../services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LikedSongsProvider extends ChangeNotifier {
  Set<String> _likedSongIds = {};
  bool _isLoading = false;
  bool _hasLoaded = false;
  StreamSubscription? _likeListener;

  // Hardcoded collection name
  static const String LIKES_COLLECTION = 'likes';

  Set<String> get likedSongIds => _likedSongIds;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;

  String? get _userId {
    final user = FirebaseAuth.instance.currentUser;
    return user?.email ?? user?.uid;
  }

  void startListening() async {
    final userId = _userId;
    if (userId == null) return;

    _isLoading = true;
    notifyListeners();
    _likeListener?.cancel();

    final cosmos = CosmosRestService();
    final userDocId = 'user_$userId';

    _likeListener = Stream.periodic(Duration(seconds: 5)).asyncMap((_) async {
      try {
        final userDoc = await cosmos.findOne(
          LIKES_COLLECTION,
          userDocId,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$userDocId"]'},
        );
        return userDoc;
      } catch (e) {
        print('[LISTEN] Error fetching user likes: $e');
        return null;
      }
    }).listen((userDoc) {
      if (userDoc != null && userDoc['likedSongs'] != null) {
        _likedSongIds = (userDoc['likedSongs'] as List)
            .map((songId) => songId.toString())
            .toSet();
      } else {
        _likedSongIds = {};
      }
      _hasLoaded = true;
      _isLoading = false;
      notifyListeners();
    });
  }

  // MAIN LIKE METHOD - Simplified and fixed
  Future<void> likeSong(String songId) async {
    final userId = _userId;
    if (userId == null) return;

    final cosmos = CosmosRestService();
    final docId = 'user_$userId';

    print('[LIKE] Attempting to like song: $songId for user: $userId');

    try {
      // First try to get the existing document
      final existingDoc = await cosmos.findOne(
        LIKES_COLLECTION,
        docId,
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$docId"]'},
      );
      print('[LIKE][DEBUG] existingDoc: $existingDoc');
      // Treat null, empty map, or NotFound error as missing
      final docMissing = existingDoc == null ||
          (existingDoc is Map &&
              (existingDoc.isEmpty || existingDoc['code'] == 'NotFound'));
      if (!docMissing) {
        // Document exists, PATCH it
        final alreadyLiked =
            (existingDoc['likedSongs'] as List?)?.contains(songId) ?? false;
        if (!alreadyLiked) {
          final patchBody = [
            {"op": "add", "path": "/likedSongs/-", "value": songId},
            {
              "op": "replace",
              "path": "/updatedAt",
              "value": DateTime.now().toUtc().toIso8601String()
            }
          ];
          final cosmosPatchUrl =
              '${cosmos.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/$LIKES_COLLECTION/docs/$docId';
          print('[LIKE][PATCH][DEBUG] PATCH body: ' + patchBody.toString());
          final patchResult = await cosmos.queryCosmos(
            url: cosmosPatchUrl,
            method: 'PATCH',
            body: patchBody,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$docId"]'},
          );
          print('[LIKE][PATCH][DEBUG] PATCH result: $patchResult');
          print(
              '[LIKE] Successfully patched existing document with song: $songId');
        } else {
          print('[LIKE] Song already liked: $songId');
        }
      } else {
        // Document doesn't exist, create it
        final newDoc = {
          'id': docId,
          'userId': userId,
          'likedSongs': [songId],
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        };
        print('[LIKE][INSERT][DEBUG] newDoc: ' + newDoc.toString());
        try {
          final insertResult = await cosmos.insertOne(LIKES_COLLECTION, newDoc);
          print(
              '[LIKE][INSERT] Successfully created new document with song: $songId. Insert result: $insertResult');
          final verifyDoc = await cosmos.findOne(
            LIKES_COLLECTION,
            docId,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$docId"]'},
          );
          print('[LIKE][VERIFY] Document after insert: $verifyDoc');
        } catch (e) {
          print(
              '[LIKE][ERROR][INSERT] Failed to create new document for user: $userId. Error: $e');
          rethrow;
        }
      }

      // Update local state
      _likedSongIds.add(songId);
      notifyListeners();
    } catch (e) {
      print('[LIKE][ERROR] Failed to like song: $songId. Error: $e');
      rethrow;
    }
  }

  // MAIN UNLIKE METHOD
  Future<void> unlikeSong(String songId) async {
    final userId = _userId;
    if (userId == null) return;

    final cosmos = CosmosRestService();
    final userDocId = 'user_$userId';

    print('[UNLIKE] Attempting to unlike song: $songId for user: $userId');

    try {
      final existingDoc = await cosmos.findOne(
        LIKES_COLLECTION,
        userDocId,
        extraHeaders: {'x-ms-documentdb-partitionkey': '["$userDocId"]'},
      );

      if (existingDoc != null &&
          (existingDoc['likedSongs'] as List?)?.contains(songId) == true) {
        final likedSongs = List<String>.from(existingDoc['likedSongs']);
        final index = likedSongs.indexOf(songId);
        if (index != -1) {
          final patchBody = [
            {"op": "remove", "path": "/likedSongs/$index"},
            {
              "op": "replace",
              "path": "/updatedAt",
              "value": DateTime.now().toUtc().toIso8601String()
            }
          ];
          final cosmosPatchUrl =
              '${cosmos.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/$LIKES_COLLECTION/docs/$userDocId';
          print('[UNLIKE][PATCH][DEBUG] PATCH body: ' + patchBody.toString());
          final patchResult = await cosmos.queryCosmos(
            url: cosmosPatchUrl,
            method: 'PATCH',
            body: patchBody,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$userDocId"]'},
          );
          print('[UNLIKE][PATCH][DEBUG] PATCH result: $patchResult');
          print(
              '[UNLIKE] Successfully patched document to remove song: $songId');
        }
      } else {
        print('[UNLIKE] Song not found in liked songs: $songId');
      }

      // Update local state regardless
      _likedSongIds.remove(songId);
      notifyListeners();
    } catch (e) {
      print('[UNLIKE][ERROR] Failed to unlike song: $songId. Error: $e');
      rethrow;
    }
  }

  // MAIN TOGGLE METHOD
  Future<void> toggleLike(String songId) async {
    if (isSongLiked(songId)) {
      await unlikeSong(songId);
    } else {
      await likeSong(songId);
    }
  }

  bool isSongLiked(String songId) {
    return _likedSongIds.contains(songId);
  }

  void clear() {
    _likedSongIds.clear();
    _hasLoaded = false;
    _likeListener?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _likeListener?.cancel();
    super.dispose();
  }
}
