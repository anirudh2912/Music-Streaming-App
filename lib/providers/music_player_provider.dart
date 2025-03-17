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

    // Play the song
    audioPlayer.setSource(UrlSource(musicFileUrl));
    audioPlayer.resume();

    notifyListeners(); // Notify listeners to update the UI
  }

  void stopSong() {
    audioPlayer.stop();
    currentSongName = null; // Clear the current song when stopped
    notifyListeners(); // Notify listeners to update the UI
  }

  @override
  void dispose() {
    audioPlayer.dispose();
    super.dispose();
  }
}
