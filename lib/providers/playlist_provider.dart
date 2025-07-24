import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PlaylistProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _playlists = [];
  bool _isLoading = false;
  bool _hasLoaded = false;

  List<Map<String, dynamic>> get playlists => _playlists;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;

  Future<void> refreshSinglePlaylist(String playlistId) async {
  try {
    final cosmos = CosmosRestService();
    final playlist = await cosmos.findOne('playlists', playlistId);
    if (playlist != null) {
      final index = _playlists.indexWhere((p) => p['id'] == playlistId);
      if (index != -1) {
        _playlists[index] = {
          ...playlist,
          'id': playlist['id'] ?? playlist['_id']?.toString(),
        };
        notifyListeners();
      }
    }
  } catch (e) {
    print('Error refreshing playlist: $e');
  }
}

  // Add a new playlist to the local state
  void addPlaylistLocally(Map<String, dynamic> newPlaylist) {
    // Check if playlist already exists
    final exists = _playlists.any((p) => p['id'] == newPlaylist['id']);
    if (!exists) {
      _playlists.add({
        ...newPlaylist,
        'songs': [...(newPlaylist['songs'] ?? [])], // Ensure we have a new list reference
      });
      notifyListeners();
    }
  }

  // Update an existing playlist's songs locally
  void updatePlaylistLocally(String playlistId, List<dynamic> updatedSongs) {
    final index = _playlists.indexWhere((p) => p['id'] == playlistId);
    if (index != -1) {
      _playlists[index] = {
        ..._playlists[index],
        'songs': [...updatedSongs],
        'lastUpdated': DateTime.now().toIso8601String(),
      };
      notifyListeners();
    }
  }

  Future<void> fetchPlaylists({String? userEmail}) async {
    if (_hasLoaded) return; // Only fetch once per session
    _isLoading = true;
    notifyListeners();
    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection =
          dotenv.env['COSMOSDB_PLAYLIST_COLLECTION'] ?? 'playlists';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
      final body = userEmail != null
          ? {
              "query": "SELECT * FROM c WHERE c.createdBy = @userEmail",
              "parameters": [
                {"name": "@userEmail", "value": userEmail}
              ]
            }
          : {"query": "SELECT * FROM c"};
      final result =
          await cosmos.queryCosmos(url: url, method: 'POST', body: body);
      final docs = (result['Documents'] ?? result['documents'] ?? []) as List;
      _playlists = docs.map((doc) {
        final data = Map<String, dynamic>.from(doc);
        data['id'] = doc['id'] ?? doc['_id']?.toString();
        return data;
      }).toList();
      _hasLoaded = true;
    } catch (e) {
      // Optionally handle error
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshPlaylists({String? userEmail}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection =
          dotenv.env['COSMOSDB_PLAYLIST_COLLECTION'] ?? 'playlists';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
      final body = userEmail != null
          ? {
              "query": "SELECT * FROM c WHERE c.createdBy = @userEmail",
              "parameters": [
                {"name": "@userEmail", "value": userEmail}
              ]
            }
          : {"query": "SELECT * FROM c"};
      final result =
          await cosmos.queryCosmos(url: url, method: 'POST', body: body);
      final docs = (result['Documents'] ?? result['documents'] ?? []) as List;
      _playlists = docs.map((doc) {
        final data = Map<String, dynamic>.from(doc);
        data['id'] = doc['id'] ?? doc['_id']?.toString();
        return data;
      }).toList();
      _hasLoaded = true;
    } catch (e) {
      // Optionally handle error
    }
    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _playlists = [];
    _hasLoaded = false;
    notifyListeners();
  }
}
