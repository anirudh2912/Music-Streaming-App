import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class UserProvider extends ChangeNotifier {
  String? _uid;
  String? _username;
  String? _profileImage;
  bool _isLoading = false;

  String? get uid => _uid;
  String? get username => _username;
  String? get profileImage => _profileImage;
  bool get isLoading => _isLoading;

  UserProvider() {
    _init();
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _uid = user.uid;
      await fetchUserData();
    }
  }

  Future<void> fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _isLoading = true;
    notifyListeners();
    try {
      final cosmos = CosmosRestService();
      final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
      final db = dotenv.env['COSMOSDB_DATABASE'];
      final collection = dotenv.env['COSMOSDB_USER_COLLECTION'] ?? 'users';
      final url =
          'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
      final body = {
        "query": "SELECT * FROM c WHERE c.uid = @uid",
        "parameters": [
          {"name": "@uid", "value": user.uid}
        ]
      };
      final result =
          await cosmos.queryCosmos(url: url, method: 'POST', body: body);
      final docs = (result['Documents'] ?? result['documents'] ?? []) as List;
      if (docs.isNotEmpty) {
        final doc = docs.first;
        _username = doc['username'] ?? 'User';
        _profileImage = doc['profileImage'] ?? '';
      }
    } catch (e) {
      // Optionally handle error
    }
    _isLoading = false;
    notifyListeners();
  }

  void updateUsername(String newName) {
    _username = newName;
    notifyListeners();
  }

  void updateProfileImage(String newUrl) {
    _profileImage = newUrl;
    notifyListeners();
  }

  void clear() {
    _uid = null;
    _username = null;
    _profileImage = null;
    notifyListeners();
  }
}
