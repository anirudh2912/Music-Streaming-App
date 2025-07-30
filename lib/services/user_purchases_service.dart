import 'package:firebase_auth/firebase_auth.dart';

import 'cosmos_rest_service.dart';

/// A service that handles CRUD operations for the **User_Purchases**
/// container in Azure Cosmos DB.
///
/// The container is expected to use the **id** property as its partition key
/// (e.g. `/id`).  Each purchase document is stored with an `id` that combines
/// the user id and the song id so every document naturally lives in its own
/// partition.
///
/// Documents have (at least) the following structure:
/// ```json
/// {
///   "id"            : "<userId>_<songId>",
///   "userId"        : "<firebase uid / email>",
///   "songId"        : "abc123",
///   "songTitle"     : "Song title",
///   "artistName"    : "Artist name",
///   "coverImageUrl" : "https://…",
///   "musicFileUrl"  : "https://…",
///   "cost"          : 1,
///   "purchasedAt"   : "2024-01-31T12:00:00Z"
/// }
/// ```
class UserPurchasesService {
  final CosmosRestService _cosmosService = CosmosRestService();

  /// Returns the currently-logged-in user's id.
  ///
  /// Uses the user's email if available because many existing documents use
  /// the email as an identifier. Falls back to Firebase `uid` otherwise.
  String _getCurrentUserId() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }
    return user.email ?? user.uid;
  }

  /// Inserts a new purchase document into the **User_Purchases** container.
  Future<void> addPurchase({
    required String songId,
    required String songTitle,
    required String artistName,
    required String coverImageUrl,
    required String musicFileUrl,
    required int cost,
  }) async {
    try {
      final userId = _getCurrentUserId();
      final docId = '${userId}_$songId';

      final Map<String, dynamic> purchaseDoc = {
        'id': docId,
        'userId': userId,
        'songId': songId,
        'songTitle': songTitle,
        'artistName': artistName,
        'coverImageUrl': coverImageUrl,
        'musicFileUrl': musicFileUrl,
        'cost': cost,
        'purchasedAt': DateTime.now().toUtc().toIso8601String(),
      };

      // Use the new header name fixed across the codebase.
      await _cosmosService.insertOne(
        'User_Purchases',
        purchaseDoc,
        extraHeaders: {
          // Partition on *id* so this must be provided.
          'x-ms-partitionkey': '["$docId"]',
        },
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Fetches all purchases for the current user.
  Future<List<Map<String, dynamic>>> getUserPurchases() async {
    try {
      final userId = _getCurrentUserId();

      // Currently `CosmosRestService.find` does not support parameterised
      // queries, so fetch and filter client-side.  For large collections you
      // may want to add a dedicated query in the backend.
      final raw = await _cosmosService.find('User_Purchases');

      final purchases = raw
          .whereType<Map<String, dynamic>>()
          .where((doc) => doc['userId'] == userId)
          .toList();

      return purchases;
    } catch (e) {
      rethrow;
    }
  }

  /// Deletes a single purchase by song id for the current user.
  Future<void> deletePurchase(String songId) async {
    try {
      final userId = _getCurrentUserId();
      final docId = '${userId}_$songId';

      await _cosmosService.deleteOne(
        'User_Purchases',
        docId,
        extraHeaders: {
          'x-ms-partitionkey': '["$docId"]',
        },
      );
    } catch (e) {
      rethrow;
    }
  }
}
