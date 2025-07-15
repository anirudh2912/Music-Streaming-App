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
