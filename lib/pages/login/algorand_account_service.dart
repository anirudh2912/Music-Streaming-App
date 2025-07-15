import 'package:algorand_dart/algorand_dart.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

/// Generates a new Algorand account (Testnet) and stores it in database.
/// [userId] is a unique ID (for example, from Firebase Authentication) for the user.
Future<void> generateAndStoreAlgorandAccount(String userId) async {
  try {
    // Use the full Cosmos DB base URL for Algorand accounts
    final cosmosBaseUrl = 'https://websonixsql.documents.azure.com:443/';
    final cosmos = CosmosRestService(baseUrl: cosmosBaseUrl);

    // Check if account already exists by 'id'
    final accounts = await cosmos.find('algorand_accounts', {'id': userId});
    if (accounts.isNotEmpty) {
      print('Algorand account already exists for user $userId');
      return;
    }

    // Create a new account using the algorand_dart package.
    final Account account = await Account.random();
    final String publicAddress = account.publicAddress;
    final List<String> seedWords = await account.seedPhrase;
    final String seedPhrase = seedWords.join(" ");
    final Map<String, dynamic> algorandAccountData = {
      'id': userId, // Set 'id' to userId for Cosmos DB
      'publicAddress': publicAddress,
      'seedPhrase': seedPhrase, // Consider encrypting this value.
      'createdAt': DateTime.now().toIso8601String(),
    };
    await cosmos.insertOne('algorand_accounts', algorandAccountData);
    print('Algorand account generated and stored for user $userId');
  } catch (e) {
    print('Error generating/storing Algorand account: $e');
    throw e;
  }
}
