import 'package:stream_video/stream_video.dart' as stream_video;
import 'package:websonix/services/stream_token_service.dart';

Future<void> refreshStreamToken(String userId, String userName, String role) async {
  final customToken = StreamTokenService.generateStreamToken(
    userId: userId,
    apiKey: '4qn5ju5appyz',
    apiSecret: 'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27',
    role: role,
  );

  final client = stream_video.StreamVideo.instance;
  // Disconnect and reinitialize to apply new token
  await client.disconnect();
  stream_video.StreamVideo(
    '4qn5ju5appyz',
    user: stream_video.User(
      info: stream_video.UserInfo(
        name: userName,
        id: userId,
        role: role,
      ),
    ),
    userToken: customToken,
  );
  print('Refreshed Stream Video token for user: $userName (ID: $userId, Role: $role)');
}