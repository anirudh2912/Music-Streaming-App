import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class NftProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _nfts = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;

  List<Map<String, dynamic>> get nfts => _nfts;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get error => _error;

  Future<void> fetchNfts() async {
    // Prevent multiple simultaneous requests
    if (_isLoading) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection = dotenv.env['COSMOSDB_NFT_COLLECTION'];

      if (baseUrl == null || db == null || collection == null) {
        throw Exception('Missing required environment variables');
      }

      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
      final body = {"query": "SELECT * FROM c"};

      print('NFT REST URL: $url');
      print('NFT REST body: ${body.toString()}');

      final result =
          await cosmos.queryCosmos(url: url, method: 'POST', body: body);
      print('NFT REST result: ${result.toString()}');

      // Check if the response indicates an error
      if (result.containsKey('code') && result['code'] == 'BadRequest') {
        throw Exception('Cosmos DB Error: ${result['message']}');
      }

      // Safely handle the Documents field
      if (result.containsKey('Documents') && result['Documents'] != null) {
        _nfts = (result['Documents'] as List).cast<Map<String, dynamic>>();
        _hasLoaded = true;
        print('NFTs loaded successfully: ${_nfts.length} items');
      } else {
        _nfts = [];
        print('No Documents field found in response or Documents is null');
      }
    } catch (e) {
      print('Error fetching NFTs: $e');
      _error = e.toString();
      _nfts = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshNfts() async {
    _hasLoaded = false; // Reset to allow fresh fetch
    await fetchNfts();
  }

  void clear() {
    _nfts = [];
    _hasLoaded = false;
    _error = null;
    notifyListeners();
  }
}
