import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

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
      
      print('[NFT_PROVIDER][DEBUG] Fetching NFTs using CosmosRestService.find()');
      
      // Use the updated service's find method instead of manual URL construction
      final documents = await cosmos.find('nfts');
      
      print('[NFT_PROVIDER][DEBUG] NFTs fetched successfully: ${documents.length} items');
      
      _nfts = documents;
      _hasLoaded = true;
      
    } catch (e) {
      print('[NFT_PROVIDER][ERROR] Error fetching NFTs: $e');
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
