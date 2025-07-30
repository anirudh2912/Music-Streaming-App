import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class BuzzCuratedPage extends StatefulWidget {
  final String sessionId;
  final String? controllerId;
  final String currentUserId;
  final int initialTimeLeft;

  const BuzzCuratedPage({
    super.key,
    required this.sessionId,
    this.controllerId,
    required this.currentUserId,
    required this.initialTimeLeft,
  });

  @override
  State<BuzzCuratedPage> createState() => _BuzzCuratedPageState();
}

class _BuzzCuratedPageState extends State<BuzzCuratedPage> {
  final CosmosRestService _cosmosService = CosmosRestService();

  List<Map<String, dynamic>> _playlist = [];
  int _currentSongIndex = 0;
  Map<String, dynamic>? _currentSong;
  bool _isLoading = true;
  bool _isHost = false;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _loadPlaylistAndStatus();
  }

  Future<void> _loadPlaylistAndStatus() async {
    final sessions = await _cosmosService.find('buzz_sessions', {'id': widget.sessionId});
    if (sessions.isEmpty) return;

    final session = sessions.first;
    final users = (session['users'] as List?) ?? [];
    _isHost = widget.controllerId != null
        ? widget.controllerId == widget.currentUserId
        : users.isNotEmpty && users[0] == widget.currentUserId;

    setState(() {
      _playlist = (session['playlist'] ?? []).cast<Map<String, dynamic>>();
      _currentSongIndex = session['currentSongIndex'] ?? 0;
      _currentSong = session['currentSong'] as Map<String, dynamic>?;
      _isPlaying = session['isPlaying'] ?? false;
      _isLoading = false;
    });
  }

  Future<void> _selectSong(int index) async {
    final song = _playlist[index];

    await _cosmosService.updateOne(
      'buzz_sessions',
      widget.sessionId,
      {
        'currentSong': buzzMetaFromNft(song),
        'currentSongIndex': index,
        'isPlaying': true,
        'paused': false,
        'currentSong.startedAt': DateTime.now().toUtc().toIso8601String(),
      },
      extraHeaders: {
        'x-ms-partitionkey': '["${widget.sessionId}"]',
      },
    );

    setState(() {
      _currentSongIndex = index;
      _currentSong = buzzMetaFromNft(song);
      _isPlaying = true;
    });
  }

  Future<void> _togglePlayPause() async {
    if (!_isHost) return;

    await _cosmosService.updateOne(
      'buzz_sessions',
      widget.sessionId,
      {
        'isPlaying': !_isPlaying,
        'paused': _isPlaying,
      },
      extraHeaders: {
        'x-ms-partitionkey': '["${widget.sessionId}"]',
      },
    );

    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  Future<void> _playPrevious() async {
    if (!_isHost) return;
    if (_currentSongIndex > 0) {
      await _selectSong(_currentSongIndex - 1);
    }
  }

  Future<void> _playNext() async {
    if (!_isHost) return;
    if (_currentSongIndex < _playlist.length - 1) {
      await _selectSong(_currentSongIndex + 1);
    }
  }

  Widget _buildSongTile(Map<String, dynamic> song, bool isCurrent) {
    String title = song['title'] ?? song['name'] ?? "Unknown Song";
    String artist = song['artist'] ?? song['metadata']?['artist'] ?? 'Unknown Artist';
    String? imgUrl = song['coverUrl'] ?? song['metadata']?['image'];

    return ListTile(
      selected: isCurrent,
      leading: imgUrl != null && imgUrl.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(
                imgUrl,
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.music_note),
              ),
            )
          : const CircleAvatar(child: Icon(Icons.music_note)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(artist),
      onTap: _isHost ? () => _selectSong(_playlist.indexOf(song)) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Curated Playlist')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Curated Playlist')),
      body: Column(
        children: [
          if (_currentSong != null)
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              color: Colors.blue[50],
              child: Row(
                children: [
                  if (_currentSong!['coverUrl'] != null &&
                      (_currentSong!['coverUrl'] as String).isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _currentSong!['coverUrl'],
                        fit: BoxFit.cover,
                        width: 70,
                        height: 70,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.music_note, size: 50),
                      ),
                    )
                  else if (_currentSong!['metadata'] != null &&
                      ((_currentSong!['metadata']?['image'] ?? '') as String)
                          .isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _currentSong!['metadata']['image'],
                        fit: BoxFit.cover,
                        width: 70,
                        height: 70,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.music_note, size: 50),
                      ),
                    )
                  else
                    const CircleAvatar(radius: 35, child: Icon(Icons.music_note)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_currentSong!['title'] ?? 'Unknown Title',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        Text(_currentSong!['artist'] ?? 'Unknown Artist'),
                        if (_isHost)
                          Text(_isPlaying ? 'Playing' : 'Paused',
                              style: TextStyle(
                                  color: _isPlaying ? Colors.green : Colors.red)),
                      ],
                    ),
                  ),
                  if (_isHost)
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.skip_previous),
                          onPressed: _currentSongIndex > 0 ? _playPrevious : null,
                        ),
                        IconButton(
                          icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                          onPressed: _togglePlayPause,
                        ),
                        IconButton(
                          icon: const Icon(Icons.skip_next),
                          onPressed:
                              _currentSongIndex < _playlist.length - 1 ? _playNext : null,
                        ),
                      ],
                    )
                ],
              ),
            ),
          const Divider(),
          Expanded(
            child: _playlist.isEmpty
                ? const Center(child: Text('No songs in the playlist'))
                : ListView.builder(
                    itemCount: _playlist.length,
                    itemBuilder: (context, index) {
                      final song = _playlist[index];
                      return _buildSongTile(song, index == _currentSongIndex);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // Helper mapping NFT song to session song info structure
  Map<String, dynamic> buzzMetaFromNft(Map<String, dynamic> song) {
    return {
      'title': song['metadata']?['name'] ?? song['name'],
      'artist': song['metadata']?['artist'] ?? song['artist'],
      'coverUrl': song['metadata']?['coverUrl'] ?? song['coverUrl'] ?? song['metadata']?['image'] ?? '',
      'audioUrl': song['musicFileUrl'],
      'startedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }
}
