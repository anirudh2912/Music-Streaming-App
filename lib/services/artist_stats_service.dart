import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ArtistStatsService {
  /// Fetch analytics data for a given artist by their username.
  Future<Map<String, dynamic>?> getArtistAnalytics(String username) async {
    final cosmos = CosmosRestService();
    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
    final db = dotenv.env['COSMOSDB_DATABASE'];
    final collection =
        dotenv.env['COSMOSDB_ARTIST_STATS_COLLECTION'] ?? 'artistStats';
    final url =
        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
    final body = {
      "query": "SELECT * FROM c WHERE c.id = @username",
      "parameters": [
        {"name": "@username", "value": username}
      ]
    };
    final result =
        await cosmos.queryCosmos(url: url, method: 'POST', body: body);
    final docs = (result['Documents'] ?? result['documents'] ?? []) as List;
    if (docs.isNotEmpty) {
      return docs.first['analytics'];
    }
    return null;
  }

  /// Update a specific analytics type (listeners, saves, shares) for an artist for today.
  Future<void> updateAnalytics(String username, String type,
      {int delta = 1}) async {
    final cosmos = CosmosRestService();
    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
    final db = dotenv.env['COSMOSDB_DATABASE'];
    final collection =
        dotenv.env['COSMOSDB_ARTIST_STATS_COLLECTION'] ?? 'artistStats';
    final url =
        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs';
    // Fetch current analytics
    final analytics = await getArtistAnalytics(username) ?? {};
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final list = List<Map<String, dynamic>>.from(analytics[type] ?? []);
    final idx = list.indexWhere((e) => e['date'] == today);
    if (idx >= 0) {
      list[idx]['count'] = (list[idx]['count'] ?? 0) + delta;
    } else {
      list.add({'date': today, 'count': delta});
    }
    analytics[type] = list;
    final docId = username;
    final upsertBody = {
      'id': docId,
      'analytics': analytics,
    };
    await cosmos.queryCosmos(url: url, method: 'POST', body: upsertBody);
  }
}
