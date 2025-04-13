import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class PlaylistManager {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Cache playlist songs to avoid unnecessary Firestore queries
  final Map<String, List<Map<String, dynamic>>> _playlistCache = {};
  
  // Get songs from a specific playlist
  Future<List<Map<String, dynamic>>> getPlaylistSongs(String playlistId) async {
    // Check cache first
    if (_playlistCache.containsKey(playlistId)) {
      return _playlistCache[playlistId]!;
    }
    
    try {
      // Get playlist document
      final playlistDoc = await _firestore.collection('playlists').doc(playlistId).get();
      
      if (!playlistDoc.exists) {
        debugPrint("Playlist not found: $playlistId");
        return [];
      }
      
      // Get song IDs from playlist
      final List<dynamic> songIds = playlistDoc['songs'] ?? [];
      
      if (songIds.isEmpty) {
        debugPrint("Playlist is empty: $playlistId");
        return [];
      }
      
      // Fetch song details for each song ID
      List<Map<String, dynamic>> playlistSongs = [];
      
      // Use batched queries for better performance
      for (int i = 0; i < songIds.length; i += 10) {
        final int end = (i + 10 < songIds.length) ? i + 10 : songIds.length;
        final batch = songIds.sublist(i, end);
        
        final songsSnapshot = await _firestore.collection('nfts')
            .where(FieldPath.documentId, whereIn: batch)
            .get();
            
        for (var doc in songsSnapshot.docs) {
          final data = doc.data();
          final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
          
          String imageUrl = metadata['image'] ?? '';
          if (imageUrl.startsWith('ipfs://')) {
            imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
          }
          
          playlistSongs.add({
            'songName': metadata['name'] ?? 'Unknown',
            'artistName': data['artist'] ?? 'Unknown Artist',
            'imageUrl': imageUrl,
            'musicFileUrl': data['musicFileUrl'] ?? '',
            'songId': doc.id,
          });
        }
      }
      
      // Cache the result
      _playlistCache[playlistId] = playlistSongs;
      
      debugPrint("Loaded ${playlistSongs.length} songs for playlist: $playlistId");
      return playlistSongs;
    } catch (e) {
      debugPrint("Error loading playlist songs: $e");
      return [];
    }
  }
  
  // Clear cache for a specific playlist
  void clearPlaylistCache(String playlistId) {
    _playlistCache.remove(playlistId);
  }
  
  // Clear all playlist caches
  void clearAllCaches() {
    _playlistCache.clear();
  }
}