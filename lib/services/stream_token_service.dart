import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

class StreamTokenService {
  static String generateStreamToken({
    required String userId,
    required String apiKey,
    required String apiSecret,
  }) {
    final expiration = DateTime.now().add(const Duration(hours: 1));
    final jwt = JWT(
      {
        'user_id': userId,
        'exp': expiration.millisecondsSinceEpoch ~/ 1000,
        'iat': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      },
      issuer: apiKey,
    );
    return jwt.sign(SecretKey(apiSecret));
  }
}
