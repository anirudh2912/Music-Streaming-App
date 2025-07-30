import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ArtistProvider extends ChangeNotifier {
  Map<String, Map<String, dynamic>> _artistByUsername = {};
  bool _isLoading = false;
  bool _hasLoaded = false;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;

  Map<String, dynamic>? getArtistByUsername(String username) {
    return _artistByUsername[username];
  }

  // Public getter to access all artists
  List<Map<String, dynamic>> get allArtists {
    return _artistByUsername.values.toList();
  }

  Future<void> fetchArtists() async {
    if (_hasLoaded) return;
    _isLoading = true;
    notifyListeners();
    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection = dotenv.env['COSMOSDB_ARTIST_COLLECTION'] ?? 'artists';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
      final body = {"query": "SELECT * FROM c"};
      final result =
          await cosmos.queryCosmos(url: url, method: 'POST', body: body);
      final docs = (result['Documents'] ??
          result['documents'] ??
          result['Documents'] ??
          []) as List;
      _artistByUsername = {
        for (var doc in docs)
          doc['username']: {...doc, 'id': doc['id'] ?? doc['_id']?.toString()}
      };
      _hasLoaded = true;
    } catch (e) {
      // Optionally handle error
    }
    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _artistByUsername.clear();
    _hasLoaded = false;
    notifyListeners();
  }
}
