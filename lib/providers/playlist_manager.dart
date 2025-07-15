import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PlaylistManager {
  // Cache playlist songs to avoid unnecessary queries
  final Map<String, List<Map<String, dynamic>>> _playlistCache = {};

  // Get songs from a specific playlist
  Future<List<Map<String, dynamic>>> getPlaylistSongs(String playlistId) async {
    // Check cache first
    if (_playlistCache.containsKey(playlistId)) {
      return _playlistCache[playlistId]!;
    }

    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final playlistCollection =
          dotenv.env['COSMOSDB_PLAYLIST_COLLECTION'] ?? 'playlists';
      final nftCollection = dotenv.env['COSMOSDB_NFT_COLLECTION'] ?? 'nfts';
      final playlistUrl =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$playlistCollection/docs';
      final nftUrl =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$nftCollection/docs';
      // Fetch playlist document by id
      final playlistQuery = {
        "query": "SELECT * FROM c WHERE c.id = @playlistId",
        "parameters": [
          {"name": "@playlistId", "value": playlistId}
        ]
      };
      final playlistResult = await cosmos.queryCosmos(
          url: playlistUrl, method: 'POST', body: playlistQuery);
      final playlistDocs = (playlistResult['Documents'] ??
          playlistResult['documents'] ??
          []) as List;
      if (playlistDocs.isEmpty) {
        debugPrint("Playlist not found: $playlistId");
        return [];
      }
      final playlistDoc = playlistDocs.first;
      final List<dynamic> songIds = playlistDoc['songs'] ?? [];
      if (songIds.isEmpty) {
        debugPrint("Playlist is empty: $playlistId");
        return [];
      }
      List<Map<String, dynamic>> playlistSongs = [];
      for (int i = 0; i < songIds.length; i += 10) {
        final int end = (i + 10 < songIds.length) ? i + 10 : songIds.length;
        final batch = songIds.sublist(i, end);
        final nftQuery = {
          "query": "SELECT * FROM c WHERE ARRAY_CONTAINS(@ids, c.id)",
          "parameters": [
            {"name": "@ids", "value": batch}
          ]
        };
        final nftResult = await cosmos.queryCosmos(
            url: nftUrl, method: 'POST', body: nftQuery);
        final songs =
            (nftResult['Documents'] ?? nftResult['documents'] ?? []) as List;
        for (var doc in songs) {
          final data = doc;
          final metadata = data['metadata'] as Map<String, dynamic>? ?? {};

          String imageUrl = metadata['image'] ?? '';
          if (imageUrl.startsWith('ipfs://')) {
            imageUrl =
                imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
          }

          playlistSongs.add({
            'songName': metadata['name'] ?? 'Unknown',
            'username': data['username'] ?? 'Unknown Artist',
            'imageUrl': imageUrl,
            'musicFileUrl': data['musicFileUrl'] ?? '',
            'songId': doc['id'] ?? doc['_id']?.toString() ?? '',
          });
        }
      }
      _playlistCache[playlistId] = playlistSongs;
      debugPrint(
          "Loaded  [1m${playlistSongs.length} [0m songs for playlist: $playlistId");
      return playlistSongs;
    } catch (e) {
      debugPrint("Error loading playlist songs: $e");
      return [];
    }
  }

  void clearPlaylistCache(String playlistId) {
    _playlistCache.remove(playlistId);
  }

  void clearAllCaches() {
    _playlistCache.clear();
  }
}
