import '../services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LikeSongService {
  final CosmosRestService _cosmosService = CosmosRestService();

  String _getCurrentUserId() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }
    return user.email ?? user.uid;
  }

  Future<void> addSongToLikes(String songId) async {
    try {
      final userId = _getCurrentUserId();
      final songDoc = await _cosmosService.findOne('nfts', songId);
      if (songDoc == null) {
        throw Exception('Song not found in nfts collection');
      }
      final docId = '${userId}_$songId';
      await _cosmosService.updateOne('likes', docId, {
        ...songDoc,
        'userId': userId,
        'songId': songId,
        'likedAt': DateTime.now().toUtc().toIso8601String(),
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["$docId"]'
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> removeSongFromLikes(String songId) async {
    try {
      final userId = _getCurrentUserId();
      final docId = '${userId}_$songId';
      await _cosmosService.deleteOne('likes', docId,
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$docId"]'});
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> isSongLiked(String songId) async {
    try {
      final userId = _getCurrentUserId();
      final likeDoc =
          await _cosmosService.findOne('likes', '${userId}_${songId}');
      return likeDoc != null;
    } catch (e) {
      return false;
    }
  }

  // Real-time stream not implemented; see LikedSongsProvider for polling or change stream example.

  Future<bool> toggleLike(String songId) async {
    try {
      final isLiked = await isSongLiked(songId);
      if (isLiked) {
        await removeSongFromLikes(songId);
        return false;
      } else {
        await addSongToLikes(songId);
        return true;
      }
    } catch (e) {
      rethrow;
    }
  }
}
