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
    print('[DEBUG][artistStats] Querying analytics for artist: ' + username);
    final result =
        await cosmos.queryCosmos(url: url, method: 'POST', body: body);
    print('[DEBUG][artistStats] Query response: ' + result.toString());
    final docs = (result['Documents'] ?? result['documents'] ?? []) as List;
    if (docs.isNotEmpty) {
      return docs.first['analytics'];
    }
    return null;
  }

  dynamic convertDateTimes(dynamic value) {
    if (value is DateTime) {
      return value.toIso8601String();
    } else if (value is Map) {
      // Explicitly cast to prevent type inference issues.
      return Map<String, dynamic>.from(
          value.map((k, v) => MapEntry(k.toString(), convertDateTimes(v))));
    } else if (value is List) {
      return value.map(convertDateTimes).toList();
    }
    return value;
  }

  Future<Map<String, dynamic>?> getArtistAnalyticsDoc(String username) async {
    final cosmos = CosmosRestService();
    final baseUrl = dotenv.env['COSMOSDB_BASE_URL'];
    final db = dotenv.env['COSMOSDB_DATABASE'];
    final collection =
        dotenv.env['COSMOSDB_ARTIST_STATS_COLLECTION'] ?? 'artistStats';
    final url =
        'https://$baseUrl.documents.azure.com:443/dbs/$db/colls/$collection/docs/$username';
    try {
      final result = await cosmos.queryCosmos(
          url: url,
          method: 'GET',
          extraHeaders: {'x-ms-documentdb-partitionkey': '["$username"]'});
      if (result is Map<String, dynamic> &&
          !result.containsKey('code') &&
          !result.containsKey('message')) {
        return result;
      }
      return null;
    } catch (e) {
      return null;
    }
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
    // Fetch current analytics doc
    final doc = await getArtistAnalyticsDoc(username);
    Map<String, dynamic> analytics;
    if (doc != null && doc['analytics'] is Map<String, dynamic>) {
      analytics = Map<String, dynamic>.from(doc['analytics']);
    } else {
      analytics = {};
    }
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
    final safeUpsertBody = convertDateTimes(upsertBody);
    if (doc != null) {
      try {
        print('[DEBUG][artistStats] Updating artist: $docId, Data: ' +
            safeUpsertBody.toString());
        await cosmos.queryCosmos(
            url: '$url/$docId',
            method: 'PUT',
            body: safeUpsertBody,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$docId"]'});
        print('[DEBUG][artistStats] Update complete.');
      } catch (e) {
        print('[DEBUG][artistStats] Update error: $e');
      }
    } else {
      try {
        print('[DEBUG][artistStats] Inserting artist: $docId, Data: ' +
            safeUpsertBody.toString());
        final insertResp = await cosmos.queryCosmos(
            url: url,
            method: 'POST',
            body: safeUpsertBody,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$docId"]'});
        print('[DEBUG][artistStats] Insert response: ' + insertResp.toString());
      } catch (e2) {
        print('[DEBUG][artistStats] Insert error: $e2');
      }
    }
  }
}
