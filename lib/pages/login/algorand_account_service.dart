import 'package:algorand_dart/algorand_dart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Generates a new Algorand account (Testnet) and stores it in Firestore.
/// [userId] is a unique ID (for example, from Firebase Authentication) for the user.
Future<void> generateAndStoreAlgorandAccount(String userId) async {
  try {
    // Create a new account using the algorand_dart package.
    final Account account = await Account.random();

    // Retrieve the public address and the 25-word mnemonic (seed phrase).
    final String publicAddress = account.publicAddress;
    final List<String> seedWords = await account.seedPhrase;
final String seedPhrase = seedWords.join(" ");

    // You may also retrieve the secret key if needed (caution: handle securely).
    // final List<int> privateKey = account.privateKey;

    // Prepare the data to be stored.
    // IMPORTANT: In production, do not store sensitive information (seedPhrase/privateKey)
    // in plaintext. Encrypt before saving to a database.
    final Map<String, dynamic> algorandAccountData = {
      'publicAddress': publicAddress,
      'seedPhrase': seedPhrase, // Consider encrypting this value.
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Store the account details in Firestore under a collection for Algorand accounts.
    await FirebaseFirestore.instance
        .collection('algorand_accounts')
        .doc(userId)
        .set(algorandAccountData);

    print('Algorand account generated and stored for user $userId');
  } catch (e) {
    print('Error generating/storing Algorand account: $e');
    throw e;
  }
}
