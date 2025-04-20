import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LikeSongService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _getCurrentUserId() {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }
    return user.email ?? user.uid;
  }

  Future<void> addSongToLikes(String songId) async {
    try {
      final userId = _getCurrentUserId();

      final songDoc = await _firestore.collection('nfts').doc(songId).get();

      if (!songDoc.exists) {
        throw Exception('Song not found in nfts collection');
      }

      final userLikeRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('like')
          .doc(songId);

      await userLikeRef.set({
        ...songDoc.data()!,
        'likedAt': FieldValue.serverTimestamp(),
      });

    } catch (e) {
      rethrow;
    }
  }

  Future<void> removeSongFromLikes(String songId) async {
    try {
      final userId = _getCurrentUserId();

      final userLikeRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('like')
          .doc(songId);

      await userLikeRef.delete();

    } catch (e) {
      rethrow;
    }
  }

  Future<bool> isSongLiked(String songId) async {
    try {
      final userId = _getCurrentUserId();

      final likeDoc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('like')
          .doc(songId)
          .get();

      return likeDoc.exists;
    } catch (e) {
      return false;
    }
  }

  Stream<QuerySnapshot>? getLikedSongs() {
    try {
      final userId = _getCurrentUserId();

      return _firestore
          .collection('users')
          .doc(userId)
          .collection('like')
          .orderBy('likedAt', descending: true)
          .snapshots();
    } catch (e) {
      return null;
    }
  }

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
