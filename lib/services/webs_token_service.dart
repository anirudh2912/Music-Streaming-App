import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:websonix/services/cosmos_rest_service.dart';


class WebsTokenService {
  // Get main account key from environment
  static String get _mainAccountKey {
    final mainKey = dotenv.env['MAIN_ACCOUNT_KEY'];
    if (mainKey == null || mainKey.isEmpty) {
      throw Exception('MAIN_ACCOUNT_KEY not found in .env file');
    }
    return mainKey;
  }

  // Get WEBS token asset ID from environment
  static String get _websTokenAssetId {
    final assetId = dotenv.env['WEBS_TOKEN_ASSET_ID'];
    if (assetId == null || assetId.isEmpty) {
      throw Exception('WEBS_TOKEN_ASSET_ID not found in .env file');
    }
    return assetId;
  }

  static const String _hashiApiBaseUrl =
      'https://hashi-api-central.ambitiouswave-801bf551.centralindia.azurecontainerapps.io';

  /// Check user's Algorand account balance
  static Future<int> getUserAlgoBalance(String userId) async {
    try {
      print('[WEBS_TOKEN] 💰 Checking Algo balance for user: $userId');

      final cosmos = CosmosRestService();
      final algorandAccount = await cosmos.findOne('algorand_accounts', userId);

      if (algorandAccount == null ||
          !algorandAccount.containsKey('publicAddress')) {
        print('[WEBS_TOKEN] ❌ User has no Algorand account');
        return 0;
      }

      final userAddress = algorandAccount['publicAddress'];

      // You would need to implement balance checking via AlgoNode API or similar
      // For now, we'll assume 0 balance for new accounts
      // In production, you'd query: https://testnet-api.algonode.cloud/v2/accounts/{address}

      print('[WEBS_TOKEN] 📊 User address: $userAddress');
      return 0; // Placeholder - implement actual balance check
    } catch (e) {
      print('[WEBS_TOKEN] ❌ Balance check error: $e');
      return 0;
    }
  }

  /// Fund user's Algorand account with adequate balance
  /// [userId] - Firebase user ID to get their Algorand account
  /// [forOptIn] - Whether this funding is for asset opt-in (needs more balance)
  static Future<bool> fundUserAccount(String userId,
      {bool forOptIn = false}) async {
    try {
      print(
          '[WEBS_TOKEN] 💰 Starting funding for user: $userId (forOptIn: $forOptIn)');

      // Get user's Algorand address from database
      final cosmos = CosmosRestService();
      final algorandAccount = await cosmos.findOne('algorand_accounts', userId);

      if (algorandAccount == null ||
          !algorandAccount.containsKey('publicAddress')) {
        print('[WEBS_TOKEN] ❌ User has no Algorand account');
        return false;
      }

      final userAddress = algorandAccount['publicAddress'];
      print('[WEBS_TOKEN] 📍 User address: $userAddress');

      // Determine funding amount based on purpose
      String fundingAmount;
      String description;

      if (forOptIn) {
        // For asset opt-in: 0.1 Algo base + 0.1 Algo for asset + 0.002 for fees = 0.202 Algo
        fundingAmount = '202000'; // 202,000 microAlgos = 0.202 Algos
        description = '0.202 Algos (account activation + asset opt-in + fees)';
      } else {
        // For regular transactions: just ensure minimum balance + fees
        fundingAmount = '2000'; // 0.002 Algos (enough for ~2 transactions)
        description = '0.002 Algos (transaction fees only)';
      }

      print('[WEBS_TOKEN] 💸 Funding with $description');

      // Fund user account
      final response = await http.post(
        Uri.parse('$_hashiApiBaseUrl/v1/payment'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'from': _mainAccountKey,
          'to': userAddress,
          'amt': fundingAmount,
        },
      );

      print('[WEBS_TOKEN] 📊 Funding Status: ${response.statusCode}');
      print('[WEBS_TOKEN] 📄 Funding Response: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        if (responseData['error'] == null) {
          print('[WEBS_TOKEN] ✅ Successfully funded user with $description');
          print('[WEBS_TOKEN] 🔗 Transaction ID: ${responseData['txnId']}');
          return true;
        } else {
          print('[WEBS_TOKEN] ❌ Funding error: ${responseData['error']}');
          return false;
        }
      } else {
        print('[WEBS_TOKEN] ❌ Funding API failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('[WEBS_TOKEN] ❌ Funding error: $e');
      return false;
    }
  }

  /// Send WEBS tokens to user's account
  /// [userId] - Firebase user ID to get their Algorand account
  /// [amount] - Amount of WEBS tokens to send
  static Future<bool> sendWebsTokens(String userId, int amount) async {
    try {
      print('[WEBS_TOKEN] 🪙 Sending $amount WEBS tokens to user: $userId');

      // Get user's Algorand address from database
      final cosmos = CosmosRestService();
      final algorandAccount = await cosmos.findOne('algorand_accounts', userId);

      if (algorandAccount == null ||
          !algorandAccount.containsKey('publicAddress')) {
        print('[WEBS_TOKEN] ❌ User has no Algorand account');
        return false;
      }

      final userAddress = algorandAccount['publicAddress'];
      print('[WEBS_TOKEN] 📍 Sending to address: $userAddress');

      // Ensure user is opted into WEBS tokens first
      print('[WEBS_TOKEN] 🔍 Ensuring user is opted into WEBS tokens...');
      bool optInSuccess = await ensureWebsTokenOptIn(userId);
      if (!optInSuccess) {
        print('[WEBS_TOKEN] ❌ Failed to opt user into WEBS tokens');
        return false;
      }

      // Fund the user's account for transaction fees (regular amount)
      print('[WEBS_TOKEN] 💰 Pre-funding account for transaction fees...');
      await fundUserAccount(userId, forOptIn: false);

      // Send WEBS tokens
      final response = await http.post(
        Uri.parse('$_hashiApiBaseUrl/v1/asset-transfer'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'from': _mainAccountKey,
          'to': userAddress,
          'amount': amount.toString(),
          'assetId': _websTokenAssetId,
        },
      );

      print('[WEBS_TOKEN] 📊 Transfer Status: ${response.statusCode}');
      print('[WEBS_TOKEN] 📄 Transfer Response: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        if (responseData['error'] == null) {
          print('[WEBS_TOKEN] ✅ Successfully sent $amount WEBS tokens');
          print('[WEBS_TOKEN] 🔗 Transaction ID: ${responseData['txnId']}');

          // Update user's coins in database (general coins, not exclusive_coins)
          await _updateUserCoins(userId, amount, 'add');
          return true;
        } else {
          print('[WEBS_TOKEN] ❌ Transfer error: ${responseData['error']}');
          return false;
        }
      } else {
        print('[WEBS_TOKEN] ❌ Transfer API failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('[WEBS_TOKEN] ❌ Send tokens error: $e');
      return false;
    }
  }

  /// Deduct WEBS tokens from user and return to main account
  /// [userId] - Firebase user ID to get their Algorand account
  /// [amount] - Amount of WEBS tokens to deduct
  static Future<bool> deductWebsTokens(String userId, int amount) async {
    try {
      print('[WEBS_TOKEN] 🔄 Deducting $amount WEBS tokens from user: $userId');

      // Get user's Algorand account data
      final cosmos = CosmosRestService();
      final algorandAccount = await cosmos.findOne('algorand_accounts', userId);

      if (algorandAccount == null ||
          !algorandAccount.containsKey('publicAddress')) {
        print('[WEBS_TOKEN] ❌ User has no Algorand account');
        return false;
      }

      final userKey = algorandAccount['userKey'];
      print('[WEBS_TOKEN] 🔑 Using user key: $userKey');

      // Fund the user's account for transaction fees
      print('[WEBS_TOKEN] 💰 Pre-funding account for transaction fees...');
      await fundUserAccount(userId, forOptIn: false);

      // Get main account address from environment or use the known address
      final mainAccountAddress = dotenv.env['MAIN_ACCOUNT_ADDRESS'] ??
          'H7HXOW7WQHMTHAHVZ63EOXISANFVTFUTDYB672TZNZPFD3HOHPBBMNKQA4';

      // Transfer WEBS tokens back to main account
      final response = await http.post(
        Uri.parse('$_hashiApiBaseUrl/v1/asset-transfer'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'from': userKey, // Use user's key to authorize the transaction
          'to': mainAccountAddress,
          'amount': amount.toString(),
          'assetId': _websTokenAssetId,
        },
      );

      print('[WEBS_TOKEN] 📊 Deduct Status: ${response.statusCode}');
      print('[WEBS_TOKEN] 📄 Deduct Response: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        if (responseData['error'] == null) {
          print('[WEBS_TOKEN] ✅ Successfully deducted $amount WEBS tokens');
          print('[WEBS_TOKEN] 🔗 Transaction ID: ${responseData['txnId']}');

          // Update user's coins in database
          await _updateUserCoins(userId, amount, 'subtract');
          return true;
        } else {
          print('[WEBS_TOKEN] ❌ Deduct error: ${responseData['error']}');
          return false;
        }
      } else {
        print('[WEBS_TOKEN] ❌ Deduct API failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('[WEBS_TOKEN] ❌ Deduct tokens error: $e');
      return false;
    }
  }

  /// Helper function to update user's coins in database
  static Future<void> _updateUserCoins(
      String userId, int amount, String operation) async {
    try {
      final cosmos = CosmosRestService();

      if (operation == 'add') {
        await cosmos.updateOne('users', userId, {
          r'$inc': {'coins': amount}
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$userId"]'
        });
        print('[WEBS_TOKEN] 📈 Added $amount coins to user database');
      } else if (operation == 'subtract') {
        await cosmos.updateOne('users', userId, {
          r'$inc': {'coins': -amount}
        }, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$userId"]'
        });
        print('[WEBS_TOKEN] 📉 Subtracted $amount coins from user database');
      }
    } catch (e) {
      print('[WEBS_TOKEN] ❌ Database update error: $e');
    }
  }

  /// Get user's current WEBS token balance (from database)
  static Future<int> getUserWebsBalance(String userId) async {
    try {
      final cosmos = CosmosRestService();
      final user = await cosmos.findOne('users', userId);
      if (user != null && user.containsKey('coins')) {
        return user['coins'] ?? 0;
      }
      return 0;
    } catch (e) {
      print('[WEBS_TOKEN] ❌ Get balance error: $e');
      return 0;
    }
  }

  /// Ensure user has opted into WEBS token (performs opt-in if needed)
  /// This replaces the old checkWebsTokenOptIn method
  static Future<bool> ensureWebsTokenOptIn(String userId) async {
    try {
      print('[WEBS_TOKEN] 🔍 Ensuring WEBS token opt-in for user: $userId');

      final cosmos = CosmosRestService();
      final algorandAccount = await cosmos.findOne('algorand_accounts', userId);

      if (algorandAccount == null) {
        print('[WEBS_TOKEN] ❌ User has no Algorand account');
        return false;
      }

      // Check if user has already opted in
      if (algorandAccount['hasWebsTokens'] == true) {
        print('[WEBS_TOKEN] ✅ User already opted into WEBS tokens');
        return true;
      }

      print('[WEBS_TOKEN] 🔄 User not opted in yet, performing opt-in...');

      final userKey = algorandAccount['userKey'];

      // Fund user account specifically for opt-in (needs more balance)
      print(
          '[WEBS_TOKEN] 💰 Pre-funding account for opt-in with adequate balance...');
      bool fundingSuccess = await fundUserAccount(userId, forOptIn: true);
      if (!fundingSuccess) {
        print('[WEBS_TOKEN] ❌ Failed to fund account for opt-in');
        return false;
      }

      // Small delay to ensure funding transaction is processed
      print('[WEBS_TOKEN] ⏳ Waiting for funding to process...');
      await Future.delayed(Duration(seconds: 3));

      // Opt user into WEBS token
      final response = await http.post(
        Uri.parse('$_hashiApiBaseUrl/v1/opt-in-asset'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'from': userKey,
          'assetId': _websTokenAssetId,
        },
      );

      print('[WEBS_TOKEN] 📊 Opt-in Status: ${response.statusCode}');
      print('[WEBS_TOKEN] 📄 Opt-in Response: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final responseData = json.decode(response.body);
        if (responseData['error'] == null) {
          print('[WEBS_TOKEN] ✅ User opted into WEBS tokens successfully');
          print(
              '[WEBS_TOKEN] 🔗 Opt-in Transaction ID: ${responseData['txnId']}');

          // Update database to mark user as opted in
          await cosmos.updateOne(
              'algorand_accounts', userId, {'hasWebsTokens': true},
              extraHeaders: {'x-ms-documentdb-partitionkey': '["$userId"]'});

          print('[WEBS_TOKEN] 📝 Updated database - user now opted in');
          return true;
        } else {
          print('[WEBS_TOKEN] ❌ Opt-in API error: ${responseData['error']}');
          return false;
        }
      } else {
        print('[WEBS_TOKEN] ❌ Opt-in API failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('[WEBS_TOKEN] ❌ Opt-in error: $e');
      return false;
    }
  }

  /// Legacy method - kept for backward compatibility
  /// Use ensureWebsTokenOptIn instead
  static Future<bool> checkWebsTokenOptIn(String userId) async {
    return await ensureWebsTokenOptIn(userId);
  }
}
