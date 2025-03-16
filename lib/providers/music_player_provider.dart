import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

class MusicPlayerProvider extends ChangeNotifier {
  final AudioPlayer audioPlayer = AudioPlayer();
  String? currentSongName;
  String? currentArtistName;
  String? currentImageUrl;
  String? currentMusicFileUrl;

  void playSong(String songName, String artistName, String imageUrl,
      String musicFileUrl) {
    currentSongName = songName;
    currentArtistName = artistName;
    currentImageUrl = imageUrl;
    currentMusicFileUrl = musicFileUrl;
    notifyListeners();
  }

  @override
  void dispose() {
    audioPlayer.dispose();
    super.dispose();
  }
}
