import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CommentCacheService {
  static const String _cacheKey = 'cached_comments';
  static const Duration _cacheExpiry = Duration(minutes: 5);

  // Cache structure: {postId: {comments: {...}, lastUpdated: timestamp}}
  static Future<void> cachePostComments(String postId, Map<String, dynamic> comments) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = await _getCachedData();
      
      cachedData[postId] = {
        'comments': comments,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
      
      await prefs.setString(_cacheKey, jsonEncode(cachedData));
      print('[CACHE] Cached comments for post: $postId');
    } catch (e) {
      print('[CACHE][ERROR] Error caching comments: $e');
    }
  }

  static Future<Map<String, dynamic>?> getCachedComments(String postId) async {
    try {
      final cachedData = await _getCachedData();
      
      if (cachedData.containsKey(postId)) {
        final postCache = cachedData[postId];
        final lastUpdated = DateTime.parse(postCache['lastUpdated']);
        
        // Check if cache is still valid
        if (DateTime.now().difference(lastUpdated) < _cacheExpiry) {
          print('[CACHE] Using cached comments for post: $postId');
          return Map<String, dynamic>.from(postCache['comments']);
        } else {
          print('[CACHE] Cache expired for post: $postId');
          await _removeCachedPost(postId);
        }
      }
      
      return null;
    } catch (e) {
      print('[CACHE][ERROR] Error getting cached comments: $e');
      return null;
    }
  }

  static Future<void> addCommentToCache(String postId, String commentId, Map<String, dynamic> comment) async {
    try {
      final cachedComments = await getCachedComments(postId) ?? <String, dynamic>{};
      cachedComments[commentId] = comment;
      await cachePostComments(postId, cachedComments);
      print('[CACHE] Added comment to cache: $commentId');
    } catch (e) {
      print('[CACHE][ERROR] Error adding comment to cache: $e');
    }
  }

  static Future<void> updateCommentInCache(String postId, String commentId, Map<String, dynamic> comment) async {
    try {
      final cachedComments = await getCachedComments(postId);
      if (cachedComments != null && cachedComments.containsKey(commentId)) {
        cachedComments[commentId] = comment;
        await cachePostComments(postId, cachedComments);
        print('[CACHE] Updated comment in cache: $commentId');
      }
    } catch (e) {
      print('[CACHE][ERROR] Error updating comment in cache: $e');
    }
  }

  static Future<void> removeCommentFromCache(String postId, String commentId) async {
    try {
      final cachedComments = await getCachedComments(postId);
      if (cachedComments != null && cachedComments.containsKey(commentId)) {
        cachedComments.remove(commentId);
        await cachePostComments(postId, cachedComments);
        print('[CACHE] Removed comment from cache: $commentId');
      }
    } catch (e) {
      print('[CACHE][ERROR] Error removing comment from cache: $e');
    }
  }

  static Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      print('[CACHE] Cache cleared');
    } catch (e) {
      print('[CACHE][ERROR] Error clearing cache: $e');
    }
  }

  static Future<Map<String, dynamic>> _getCachedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedString = prefs.getString(_cacheKey);
      
      if (cachedString != null) {
        return Map<String, dynamic>.from(jsonDecode(cachedString));
      }
    } catch (e) {
      print('[CACHE][ERROR] Error getting cached data: $e');
    }
    
    return <String, dynamic>{};
  }

  static Future<void> _removeCachedPost(String postId) async {
    try {
      final cachedData = await _getCachedData();
      cachedData.remove(postId);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(cachedData));
    } catch (e) {
      print('[CACHE][ERROR] Error removing cached post: $e');
    }
  }
}
