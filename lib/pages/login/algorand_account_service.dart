import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

Future<void> generateAndStoreAlgorandAccount(String userId) async {
  print('[ALGORAND] 🚀 Starting account generation for userId: $userId');
  
  try {
    final cosmos = CosmosRestService();
    
    // Generate unique key
    final uuid = Uuid();
    final uniqueKey = '${userId}_${uuid.v4()}';
    print('[ALGORAND] 🔑 Generated unique key: $uniqueKey');
    
    // Call Hashi Wallet API
    print('[ALGORAND] 📡 Calling Hashi API...');
    final response = await http.post(
      Uri.parse('https://hashi-api-central.ambitiouswave-801bf551.centralindia.azurecontainerapps.io/v1/address'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'key': uniqueKey},
    );

    print('[ALGORAND] 📊 API Status: ${response.statusCode}');
    print('[ALGORAND] 📄 API Response: ${response.body}');

if (response.statusCode >= 200 && response.statusCode < 300) {
    // Success logic - handles 200, 201, 202, etc.
    final responseData = json.decode(response.body);
    final String publicAddress = responseData['address'];
    
    print('[ALGORAND] 🎯 Generated address: $publicAddress');
    
    // Prepare account data
    final algorandAccountData = {
        'id': userId,
        'publicAddress': publicAddress,
        'userKey': uniqueKey,
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
        'balance': 0,
        'hasWebsTokens': false,
    };
    
    print('[ALGORAND] 💾 Saving to algorand_accounts collection...');
    
    try {
        final result = await cosmos.insertOne('algorand_accounts', algorandAccountData);
        print('[ALGORAND] ✅ SUCCESS: Account saved to database!');
        print('[ALGORAND] 📍 Address: $publicAddress');
    } catch (dbError) {
        print('[ALGORAND] ❌ DATABASE SAVE ERROR: $dbError');
        throw Exception('Failed to save to database: $dbError');
    }
    
} else {
    print('[ALGORAND] ❌ API FAILED: ${response.statusCode} - ${response.body}');
    throw Exception('Hashi API failed: ${response.statusCode}');
}

    
  } catch (e, stackTrace) {
    print('[ALGORAND] ❌ CRITICAL ERROR: $e');
    print('[ALGORAND] 📚 Stack trace: $stackTrace');
    rethrow; // Re-throw to see the error in calling function
  }
}

