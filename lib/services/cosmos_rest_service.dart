import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'dart:developer' as developer;
import 'package:crypto/crypto.dart';
import 'package:hex/hex.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class CosmosRestService {
  final String masterKey;
  final String baseUrl;

  CosmosRestService({String? masterKey, String? baseUrl})
      : masterKey = masterKey ?? _getMasterKey(),
        baseUrl = _normalizeBaseUrl(baseUrl ?? _getBaseUrl())
            .replaceFirst(RegExp(r'/+$'), '');

  static String _normalizeBaseUrl(String url) {
    if (url.startsWith('http')) return url;
    // If it's just the account name, convert to full URL
    return 'https://$url.documents.azure.com:443';
  }

  static String _getMasterKey() {
    // Try to get from environment variable first
    final envKey = dotenv.env['COSMOSDB_PRIMARY_KEY'];
    if (envKey != null && envKey.isNotEmpty) {
      print('[CosmosRestService] Using master key from environment variable');
      return envKey;
    }
    
    // Fallback - you'll need to replace this with your actual primary key
    print('[CosmosRestService] WARNING: Using fallback master key. Please set COSMOSDB_PRIMARY_KEY in .env file');
    return 'your_cosmos_db_primary_key_here';
  }

  static String _getBaseUrl() {
    // Try to get from environment variable first
    final envUrl = dotenv.env['COSMOSDB_BASE_URL'];
    if (envUrl != null && envUrl.isNotEmpty) {
      print('[CosmosRestService] Using base URL from environment variable: $envUrl');
      return envUrl;
    }
    
    // Fallback - using the websonixsql account from the screenshot
    print('[CosmosRestService] Using fallback base URL: websonixsql.documents.azure.com:443');
    return 'websonixsql.documents.azure.com:443';
  }

  static String _getDatabase() {
    // Try to get from environment variable first
    final envDb = dotenv.env['COSMOSDB_DATABASE'];
    if (envDb != null && envDb.isNotEmpty) {
      return envDb;
    }
    
    // Fallback - using the database name from the screenshot
    return 'musicAppDB';
  }

  // Battle mode related methods
  Future<Map<String, dynamic>?> getBattleState(String roomId) async {
    try {
      final response = await queryCosmos(
        url: '${baseUrl}dbs/musicAppDB/colls/live_rooms/docs/${Uri.encodeComponent(roomId)}',
        method: 'GET',
      );
      
      if (response is Map<String, dynamic>) {
        return {
          'isBattleActive': response['isBattleActive'] ?? false,
          'participants': List<Map<String, dynamic>>.from(response['participants'] ?? []),
          'battleStartTime': response['battleStartTime'],
          'battleEndTime': response['battleEndTime'],
        };
      }
      return null;
    } catch (e) {
      developer.log('Error getting battle state: $e', name: 'CosmosRestService');
      return null;
    }
  }

  Future<bool> updateBattleState({
    required String roomId,
    required bool isBattleActive,
    List<Map<String, dynamic>>? participants,
    DateTime? battleStartTime,
    DateTime? battleEndTime,
  }) async {
    try {
      // First get the current document
      final currentDoc = await queryCosmos(
        url: '${baseUrl}dbs/musicAppDB/colls/live_rooms/docs/${Uri.encodeComponent(roomId)}',
        method: 'GET',
      );

      if (currentDoc is! Map<String, dynamic>) {
        throw Exception('Failed to get current document');
      }

      // Update the document with new battle state
      final updatedDoc = {
        ...currentDoc,
        'isBattleActive': isBattleActive,
        'participants': participants ?? currentDoc['participants'] ?? [],
        'battleStartTime': battleStartTime?.toIso8601String(),
        'battleEndTime': battleEndTime?.toIso8601String(),
        '_ts': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      };

      // Replace the document
      await queryCosmos(
        url: '${baseUrl}dbs/musicAppDB/colls/live_rooms/docs/${Uri.encodeComponent(roomId)}',
        method: 'PUT',
        body: updatedDoc,
      );

      return true;
    } catch (e) {
      developer.log('Error updating battle state: $e', name: 'CosmosRestService');
      return false;
    }
  }

  Future<dynamic> queryCosmos(
      {required String url,
      required String method,
      dynamic body,
      Map<String, String>? extraHeaders}) async {
    String auth;
    method = method.trim(); // GET, POST, PUT, DEL
    url = url.trim();
    String utcString = HttpDate.format(DateTime.now().toUtc());

    String strippedurl =
        url.replaceAllMapped(RegExp(r'^https?://[^/]+/'), (match) {
      return '/';
    });
    List strippedparts = strippedurl.split('/');
    int truestrippedcount = strippedparts.length - 1;

    String? resourceId;
    String? resType;

    if (truestrippedcount % 2 != 0) {
      resType = strippedparts[truestrippedcount];
      if (truestrippedcount > 1) {
        int lastPart = strippedurl.lastIndexOf('/');
        resourceId = strippedurl.substring(1, lastPart);
      }
    } else {
      resType = strippedparts[truestrippedcount - 1];
      strippedurl = strippedurl.substring(1);
      resourceId = strippedurl;
    }

    String verb = method.toLowerCase();
    String date = utcString.toLowerCase();
    Base64Codec base64 = const Base64Codec();
    var key = base64.decode(masterKey);
    String text = (verb).toLowerCase() +
        '\n' +
        (resType ?? '').toLowerCase() +
        '\n' +
        (resourceId ?? '') +
        '\n' +
        (date) +
        '\n' +
        '' +
        '\n';
    var hmacSha256 = Hmac(sha256, key);
    List<int> utf8Text = utf8.encode(text);
    var hashSignature = hmacSha256.convert(utf8Text);
    String base64Bits = base64.encode(hashSignature.bytes);
    var masterToken = "master";
    var tokenVersion = "1.0";
    auth = Uri.encodeComponent(
        'type=' + masterToken + '&ver=' + tokenVersion + '&sig=' + base64Bits);

    Map<String, String> headers = {
      'Accept': 'application/json',
      'x-ms-version': '2020-07-15',
      'Authorization': auth,
      'x-ms-date': utcString,
      'x-ms-documentdb-query-enablecrosspartition': 'true',
    };

    // Only set isquery for queries
    if (method == 'POST' && body is Map && body.containsKey('query')) {
      headers['x-ms-documentdb-isquery'] = 'true';
      headers['Content-Type'] = 'application/query+json';
    } else if ((method == 'POST' || method == 'PUT') &&
        (body is Map && !body.containsKey('query'))) {
      headers['Content-Type'] = 'application/json';
    }

    // Add extra headers if provided
    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }

    // Debug print for URL and partition key header
    print('[CosmosDB][DEBUG] URL: $url');
    if (headers.containsKey('x-ms-documentdb-partitionkey')) {
      print('[CosmosDB][DEBUG] Partition Key Header: ' +
          headers['x-ms-documentdb-partitionkey']!);
    }
    if (body != null) {
      print('[CosmosDB][DEBUG] Request Body: ' + body.toString());
    }

    Future<String> readResponse(HttpClientResponse response) {
      final completer = Completer<String>();
      final contents = StringBuffer();
      response.transform(utf8.decoder).listen((data) {
        contents.write(data);
      }, onDone: () => completer.complete(contents.toString()));
      return completer.future;
    }

    HttpClientRequest request;
    HttpClient httpClient = HttpClient();
    if (method == 'GET') {
      request = await httpClient.getUrl(Uri.parse(url));
    } else if (method == 'POST') {
      request = await httpClient.postUrl(Uri.parse(url));
    } else if (method == 'PUT') {
      request = await httpClient.putUrl(Uri.parse(url));
    } else if (method == 'DEL') {
      request = await httpClient.deleteUrl(Uri.parse(url));
    } else if (method == 'PATCH') {
      request = await httpClient.openUrl('PATCH', Uri.parse(url));
      // Automatically set partition key header for /id if not already provided
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final docsIndex = segments.indexOf('docs');
      if (docsIndex != -1 && docsIndex + 1 < segments.length) {
        final docId = segments[docsIndex + 1];
        if (!headers.containsKey('x-ms-documentdb-partitionkey')) {
          headers['x-ms-documentdb-partitionkey'] = '["$docId"]';
        }
      }
    } else {
      throw Exception('Unsupported HTTP method: $method');
    }
    headers.forEach((key, value) {
      // For PATCH, set correct Content-Type
      if (method == 'PATCH' && key == 'Content-Type') {
        request.headers.set(key, 'application/json-patch+json');
      } else {
        request.headers.set(key, value);
      }
    });
    if (body != null) {
      request.add(utf8.encode(json.encode(body)));
    }
    HttpClientResponse aresponse = await request.close();
    httpClient.close();
    String aresponseString = await readResponse(aresponse);
    print('[CosmosDB][DEBUG] Raw Response: ' + aresponseString);
    return jsonDecode(aresponseString);
  }

  // Updated insertOne method with automatic partition key handling
  Future<Map<String, dynamic>> insertOne(
      String collection, Map<String, dynamic> document,
      {Map<String, String>? extraHeaders}) async {
    // Remove any error fields from the document before inserting
    document.remove('code');
    document.remove('message');
    
    // Initialize headers
    final headers = extraHeaders ?? <String, String>{};
    
    // Automatically set partition key for inserts if document has 'id'
    if (document.containsKey('id') && !headers.containsKey('x-ms-documentdb-partitionkey')) {
      headers['x-ms-documentdb-partitionkey'] = '["${document['id']}"]';
      print('[CosmosDB][INSERT][DEBUG] Auto-set partition key: ["${document['id']}"]');
    }
    
    print('[CosmosDB][INSERT][DEBUG] Document to insert: ${document.toString()}');
    
    final url = '$baseUrl/dbs/${_getDatabase()}/colls/$collection/docs';
    final result = await queryCosmos(
        url: url, method: 'POST', body: document, extraHeaders: headers);
    
    // Check if response contains error and throw exception instead of returning it
    if (result is Map && (result.containsKey('code') || result.containsKey('message'))) {
      print('[CosmosDB][INSERT][ERROR] Insert failed: ${result.toString()}');
      throw Exception('Insert failed: ${result['message'] ?? result['code']}');
    }
    
    print('[CosmosDB][INSERT][DEBUG] Response: ${result.toString()}');
    return result as Map<String, dynamic>;
  }

  // Updated findOne method with automatic partition key handling
  Future<Map<String, dynamic>?> findOne(String collection, String id,
      {Map<String, String>? extraHeaders}) async {
    // Initialize headers
    final headers = extraHeaders ?? <String, String>{};
    
    // Auto-set partition key for GET operations
    if (!headers.containsKey('x-ms-documentdb-partitionkey')) {
      headers['x-ms-documentdb-partitionkey'] = '["$id"]';
      print('[CosmosDB][FIND_ONE][DEBUG] Auto-set partition key: ["$id"]');
    }
    
    final url = '$baseUrl/dbs/${_getDatabase()}/colls/$collection/docs/$id';
    try {
      final result = await queryCosmos(
          url: url, method: 'GET', extraHeaders: headers);
      return result as Map<String, dynamic>;
    } catch (e) {
      print('[CosmosDB][FIND_ONE][ERROR] Error: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> find(String collection,
      [Map<String, dynamic>? query]) async {
    String sqlQuery = 'SELECT * FROM c';
    if (query != null && query.isNotEmpty) {
      final conditions = query.entries.map((e) {
        final v = e.value;
        if (v is bool) {
          return "c.${e.key} = ${v ? 'true' : 'false'}";
        } else if (v is num) {
          return "c.${e.key} = $v";
        } else {
          return "c.${e.key} = '${v.toString()}'";
        }
      }).join(' AND ');
      sqlQuery += ' WHERE $conditions';
    }

    print('[CosmosRestService] Executing query: $sqlQuery on collection: $collection');

    final url = '$baseUrl/dbs/${_getDatabase()}/colls/$collection/docs';
    final body = {'query': sqlQuery, 'parameters': []};

    print('[CosmosRestService] URL: $url');
    print('[CosmosRestService] Body: $body');

    final result = await queryCosmos(url: url, method: 'POST', body: body);
    
    print('[CosmosRestService] Raw result: $result');
    
    final documents = result['Documents'] as List? ?? [];
    print('[CosmosRestService] Found ${documents.length} documents');
    
    return documents.cast<Map<String, dynamic>>();
  }

  // Updated updateOne method with automatic partition key handling
  Future<void> updateOne(
      String collection, String id, Map<String, dynamic> updateData,
      {Map<String, String>? extraHeaders}) async {
    // Initialize headers
    final headers = extraHeaders ?? <String, String>{};
    
    // Auto-set partition key for PUT operations
    if (!headers.containsKey('x-ms-documentdb-partitionkey')) {
      headers['x-ms-documentdb-partitionkey'] = '["$id"]';
      print('[CosmosDB][UPDATE][DEBUG] Auto-set partition key: ["$id"]');
    }
    
    // First get the current document
    final currentDoc = await findOne(collection, id, extraHeaders: headers);
    if (currentDoc == null) {
      throw Exception('Document not found');
    }

    // Check if currentDoc contains error fields and skip if it does
    if (currentDoc.containsKey('code') || currentDoc.containsKey('message')) {
      print('[CosmosDB][UPDATE][DEBUG] Skipping update - document contains error fields');
      throw Exception('Document contains error fields - cannot update');
    }

    // Apply updates
    Map<String, dynamic> updatedDoc = Map.from(currentDoc);
    for (var entry in updateData.entries) {
      if (entry.key.startsWith(r'$')) {
        // Handle MongoDB-style operators
        switch (entry.key) {
          case r'$inc':
            final incData = entry.value as Map<String, dynamic>;
            for (var incEntry in incData.entries) {
              updatedDoc[incEntry.key] =
                  (updatedDoc[incEntry.key] ?? 0) + incEntry.value;
            }
            break;
          case r'$set':
            final setData = entry.value as Map<String, dynamic>;
            updatedDoc.addAll(setData);
            break;
          case r'$push':
            final pushData = entry.value as Map<String, dynamic>;
            for (var pushEntry in pushData.entries) {
              if (updatedDoc[pushEntry.key] == null) {
                updatedDoc[pushEntry.key] = [];
              }
              (updatedDoc[pushEntry.key] as List).add(pushEntry.value);
            }
            break;
          case r'$pull':
            final pullData = entry.value as Map<String, dynamic>;
            for (var pullEntry in pullData.entries) {
              if (updatedDoc[pullEntry.key] != null) {
                (updatedDoc[pullEntry.key] as List).removeWhere((item) =>
                    item is Map &&
                    item[pullEntry.value.keys.first] ==
                        pullEntry.value.values.first);
              }
            }
            break;
        }
      } else {
        updatedDoc[entry.key] = entry.value;
      }
    }
    
    // Remove any error fields from the document before updating
    updatedDoc.remove('code');
    updatedDoc.remove('message');

    print('[CosmosDB][UPDATE][DEBUG] updatedDoc: ${updatedDoc.toString()}');
    
    final url = '$baseUrl/dbs/${_getDatabase()}/colls/$collection/docs/$id';
    final response = await queryCosmos(
        url: url, method: 'PUT', body: updatedDoc, extraHeaders: headers);

    // Check if response contains error and throw exception instead of returning it
    if (response is Map && (response.containsKey('code') || response.containsKey('message'))) {
      print('[CosmosDB][UPDATE][ERROR] Update failed: ${response.toString()}');
      throw Exception('Update failed: ${response['message'] ?? response['code']}');
    }

    print('[CosmosDB][UPDATE][DEBUG] response: ${response.toString()}');
  }

  // Updated deleteOne method with automatic partition key handling
  Future<void> deleteOne(String collection, String id,
      {Map<String, String>? extraHeaders}) async {
    // Initialize headers
    final headers = extraHeaders ?? <String, String>{};
    
    // Auto-set partition key for DELETE operations
    if (!headers.containsKey('x-ms-documentdb-partitionkey')) {
      headers['x-ms-documentdb-partitionkey'] = '["$id"]';
      print('[CosmosDB][DELETE][DEBUG] Auto-set partition key: ["$id"]');
    }
    
    final url = '$baseUrl/dbs/${_getDatabase()}/colls/$collection/docs/$id';
    await queryCosmos(url: url, method: 'DEL', extraHeaders: headers);
  }

  // Fetch an unused coupon for a brand
  Future<Map<String, dynamic>?> fetchUnusedCouponForBrand(String brandId) async {
    print('[DEBUG] Querying for unused coupons with brandId: $brandId');
    final result = await find('coupons', {'brandId': brandId, 'used': false});
    print('[DEBUG] Unused coupons result: $result');
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  // Assign a coupon to a user
  Future<void> assignCouponToUser({
    required Map<String, dynamic> couponDocument,
    required String userId,
    required String userName,
    required DateTime assignedAt,
  }) async {
    final couponId = couponDocument['id'];
    print('[DEBUG] Assigning coupon - couponId: $couponId, userId: $userId');
    
    // Retry logic for race conditions
    int maxRetries = 3;
    int retryCount = 0;
    
    while (retryCount < maxRetries) {
      try {
        // First, verify the coupon exists and get its current state using a query
        final existingCoupons = await find('coupons', {'id': couponId});
        print('[DEBUG] Found ${existingCoupons.length} coupons with ID: $couponId');
        
        if (existingCoupons.isEmpty) {
          throw Exception('Coupon with ID $couponId not found');
        }
        
        final existingCoupon = existingCoupons.first;
        print('[DEBUG] Existing coupon data: $existingCoupon');
        
        // Check if coupon is already used
        if (existingCoupon['used'] == true) {
          throw Exception('Coupon is already used');
        }
        
        // Create updated document with assignment data
        final updatedCouponDoc = Map<String, dynamic>.from(existingCoupon);
        updatedCouponDoc['used'] = true;
        updatedCouponDoc['assignedTo'] = userId;
        updatedCouponDoc['assignedUserName'] = userName;
        updatedCouponDoc['assignedAt'] = assignedAt.toUtc().toIso8601String();
        
        print('[DEBUG] Updated coupon document: $updatedCouponDoc');
        
        // Use direct PUT request to update the coupon with the original document structure
        final url = '$baseUrl/dbs/${_getDatabase()}/colls/coupons/docs/$couponId';
        
        // Use brandId as partition key (coupons collection is likely partitioned by brandId)
        final brandId = existingCoupon['brandId'] ?? couponId;
        final headers = <String, String>{
          'x-ms-documentdb-partitionkey': '["$brandId"]',
        };
        
        print('[DEBUG] Using partition key: $brandId (from brandId field)');
        print('[DEBUG] Request URL: $url');
        print('[DEBUG] Request headers: $headers');
        
        // Update the document
        final response = await queryCosmos(url: url, method: 'PUT', body: updatedCouponDoc, extraHeaders: headers);
        
        if (response is Map && (response.containsKey('code') || response.containsKey('message'))) {
          print('[DEBUG] Failed to update coupon: $response');
          throw Exception('Failed to update coupon: ${response['message'] ?? response['code']}');
        }
        
        print('[DEBUG] Successfully updated coupon');
        return; // Success, exit the retry loop
        
      } catch (e) {
        retryCount++;
        print('[DEBUG] Attempt $retryCount failed: $e');
        
        if (retryCount >= maxRetries) {
          throw Exception('Failed to assign coupon after $maxRetries attempts: $e');
        }
        
        // Wait a bit before retrying
        await Future.delayed(Duration(milliseconds: 500 * retryCount));
      }
    }
  }

  // Fetch a user's assigned coupon for a brand
  Future<Map<String, dynamic>?> fetchUserCouponForBrand(String brandId, String userId) async {
    final result = await find('coupons', {
      'brandId': brandId,
      'assignedTo': userId,
      'used': true,
    });
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  // Check if all coupons for a brand are used
  Future<bool> areAllCouponsUsedForBrand(String brandId) async {
    print('[DEBUG] Checking if all coupons are used for brandId: $brandId');
    final unused = await find('coupons', {'brandId': brandId, 'used': false});
    print('[DEBUG] Unused coupons for $brandId: $unused');
    return unused.isEmpty;
  }
}
