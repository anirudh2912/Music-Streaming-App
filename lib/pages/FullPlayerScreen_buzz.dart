import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:audioplayers/audioplayers.dart';

class FullPlayerScreen extends StatefulWidget {
  final String sessionId;
  final String currentUserId;
  final String? controllerId;

  const FullPlayerScreen({
    Key? key,
    required this.sessionId,
    required this.currentUserId,
    this.controllerId,
  }) : super(key: key);

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> {
  final CosmosRestService _cosmosService = CosmosRestService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<Map<String, dynamic>> _playlist = [];
  int _currentSongIndex = 0;
  Map<String, dynamic>? _currentSong;
  bool _isPlaying = false;
  String? _currentPlayingUrl;

  bool get isController => widget.controllerId == widget.currentUserId;

  @override
  void initState() {
    super.initState();
    _loadPlaylistAndSong();

    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state == PlayerState.playing;
      });
    });
  }

  Future<void> _loadPlaylistAndSong() async {
    final sessions = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
    if (sessions.isNotEmpty) {
      final session = sessions.first;
      if (!mounted) return;
      setState(() {
        _playlist = (session['playlist'] ?? []).cast<Map<String, dynamic>>();
        _currentSongIndex = session['currentSongIndex'] ?? 0;
        _currentSong = session['currentSong'];
        _isPlaying = session['isPlaying'] ?? false;
      });

      final url = _currentSong?['audioUrl'] ?? "";
      if (url.isNotEmpty) {
        try {
          await _audioPlayer.play(UrlSource(url));
          _currentPlayingUrl = url;
        } catch (e) {
          print('Error playing audio: $e');
        }
      }
    }
  }

  Future<void> _selectSong(int index) async {
    final song = _playlist[index];
    final data = buzzMetaFromNft(song);
    final playing = _audioPlayer.state == PlayerState.playing;

    try {
      await _cosmosService.updateOne(
        'buzz_sessions',
        widget.sessionId,
        {
          'currentSong': data,
          'currentSongIndex': index,
          'isPlaying': !playing,
          'paused': playing,
          'currentSong.startedAt': DateTime.now().toUtc().toIso8601String(),
        },
        extraHeaders: {'x-ms-documentdb-partitionkey': '["${widget.sessionId}"]'},
      );

      if (!mounted) return;
      setState(() {
        _currentSong = data;
        _currentSongIndex = index;
        _isPlaying = true;
      });

      await _audioPlayer.play(UrlSource(data['audioUrl']));
      _currentPlayingUrl = data['audioUrl'];
    } catch (e) {
      print('Error selecting song: $e');
    }
  }

  Future<void> _togglePlay() async {
    if (!isController) return;

    try {
      final playing = _audioPlayer.state == PlayerState.playing;

      await _cosmosService.updateOne(
        'buzz_sessions',
        widget.sessionId,
        {
          'isPlaying': !playing,
          'paused': playing,
        },
        extraHeaders: {'x-ms-documentdb-partitionkey': '["${widget.sessionId}"]'},
      );

      if (playing) {
        await _audioPlayer.pause();
      } else {
        if (_currentPlayingUrl != (_currentSong?['audioUrl'] ?? '')) {
          await _audioPlayer.play(UrlSource(_currentSong?['audioUrl'] ?? ''));
          _currentPlayingUrl = _currentSong?['audioUrl'];
        } else {
          await _audioPlayer.resume();
        }
      }
    } catch (e) {
      print('Error toggling play/pause: $e');
    }
  }

  Future<void> _playNext() async {
    if (!isController) return;
    if (_currentSongIndex < _playlist.length - 1) {
      await _selectSong(_currentSongIndex + 1);
    }
  }

  Future<void> _playPrevious() async {
    if (!isController) return;
    if (_currentSongIndex > 0) {
      await _selectSong(_currentSongIndex - 1);
    }
  }

  Map<String, dynamic> buzzMetaFromNft(Map<String, dynamic> song) {
    return {
      'title': song['metadata']?['name'] ?? song['name'] ?? '',
      'artist': song['metadata']?['artist'] ?? song['artist'] ?? '',
      'coverUrl': song['metadata']?['image'] ?? song['coverUrl'] ?? '',
      'audioUrl': song['musicFile'] ?? song['musicFileUrl'] ?? '',
      'startedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Now Playing'),
      ),
      body: _currentSong == null
          ? const Center(child: Text("No song is playing"))
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if ((_currentSong?['coverUrl'] ?? '').isNotEmpty)
                        Image.network(
                          _currentSong!['coverUrl'],
                          width: 250,
                          height: 250,
                          fit: BoxFit.cover,
                          errorBuilder: (context, _, __) =>
                              const Icon(Icons.music_note, size: 150),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        _currentSong?['title'] ?? "Unknown Title",
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _currentSong?['artist'] ?? "Unknown Artist",
                        style: const TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isPlaying ? "Playing" : "Paused",
                        style: TextStyle(
                          fontSize: 16,
                          color: _isPlaying ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (isController)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.skip_previous),
                              iconSize: 40,
                              onPressed: _currentSongIndex > 0 ? _playPrevious : null,
                            ),
                            IconButton(
                              icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                              iconSize: 50,
                              onPressed: _togglePlay,
                            ),
                            IconButton(
                              icon: const Icon(Icons.skip_next),
                              iconSize: 40,
                              onPressed: _currentSongIndex < _playlist.length - 1 ? _playNext : null,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Scrollbar(
                    child: ListView.builder(
                      itemCount: _playlist.length,
                      itemBuilder: (context, index) {
                        final song = _playlist[index];
                        final selected = index == _currentSongIndex;
                        return ListTile(
                          selected: selected,
                          leading: (song['coverUrl'] ?? '').isNotEmpty
                              ? Image.network(song['coverUrl'],
                                  width: 50, height: 50, fit: BoxFit.cover)
                              : const Icon(Icons.music_note),
                          title: Text(song['title'] ?? "Unknown"),
                          subtitle: Text(song['artist'] ?? ""),
                          onTap: isController ? () => _selectSong(index) : null,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
