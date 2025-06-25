import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

class StreamTokenService {
  static String generateStreamToken({
    required String userId,
    required String apiKey,
    required String apiSecret,
    String role = 'host', // Default to 'user', override for 'host'
  }) {
    final expiration = DateTime.now().add(const Duration(hours: 1));
    final jwt = JWT(
      {
        'user_id': userId,
        'role': role, // Include role in payload
        'exp': expiration.millisecondsSinceEpoch ~/ 1000,
        'iat': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      },
      issuer: apiKey,
    );
    final token = jwt.sign(SecretKey(apiSecret));
    print('Generated token for user: $userId, role: $role, token: $token');
    return token;
  }
}