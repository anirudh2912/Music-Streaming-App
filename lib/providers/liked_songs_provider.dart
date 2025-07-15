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
    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
    final db = dotenv.env['COSMOSDB_DATABASE'];
    final collection = dotenv.env['COSMOSDB_LIKES_COLLECTION'] ?? 'likes';
    final url =
        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
    _likeListener = Stream.periodic(Duration(seconds: 5)).asyncMap((_) async {
      final body = {
        "query": "SELECT * FROM c WHERE c.userId = @userId",
        "parameters": [
          {"name": "@userId", "value": "$userId"}
        ]
      };
      final result =
          await cosmos.queryCosmos(url: url, method: 'POST', body: body);
      final docs = (result['Documents'] ?? result['documents'] ?? []) as List;
      return docs;
    }).listen((docs) {
      _likedSongIds = docs.map((doc) => doc['songId'].toString()).toSet();
      _hasLoaded = true;
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> likeSong(String songId) async {
    final userId = _userId;
    if (userId == null) return;
    final cosmos = CosmosRestService();
    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
    final db = dotenv.env['COSMOSDB_DATABASE'];
    final collection = dotenv.env['COSMOSDB_LIKES_COLLECTION'] ?? 'likes';
    final url =
        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
    final docId = '${userId}_$songId';
    final body = {
      'id': docId,
      'userId': userId,
      'songId': songId,
      'likedAt': DateTime.now().toUtc().toIso8601String(),
    };
    // Upsert (replace or insert)
    await cosmos.queryCosmos(url: url, method: 'POST', body: body);
  }

  Future<void> unlikeSong(String songId) async {
    final userId = _userId;
    if (userId == null) return;
    final cosmos = CosmosRestService();
    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
    final db = dotenv.env['COSMOSDB_DATABASE'];
    final collection = dotenv.env['COSMOSDB_LIKES_COLLECTION'] ?? 'likes';
    final docId = '${userId}_$songId';
    final url =
        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/$docId';
    await cosmos.queryCosmos(url: url, method: 'DEL');
  }

  bool isSongLiked(String songId) {
    return _likedSongIds.contains(songId);
  }

  Future<void> toggleLike(String songId) async {
    if (isSongLiked(songId)) {
      await unlikeSong(songId);
    } else {
      await likeSong(songId);
    }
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
