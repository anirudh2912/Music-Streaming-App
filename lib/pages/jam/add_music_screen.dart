import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:websonix/pages/jam/jam_room_screen.dart';

class AddMusicScreen extends StatefulWidget {
  final List<Song> availableSongs;
  final List<Playlist> availablePlaylists;

  const AddMusicScreen({
    super.key,
    required this.availableSongs,
    required this.availablePlaylists,
  });

  @override
  State<AddMusicScreen> createState() => _AddMusicScreenState();
}

class _AddMusicScreenState extends State<AddMusicScreen> {
  List<Song> selectedSongs = [];
  bool isPlaylistSelected = true;

  void toggleSelection(Song song) {
    setState(() {
      if (selectedSongs.contains(song)) {
        selectedSongs.remove(song);
      } else {
        selectedSongs.add(song);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1134),
      appBar: AppBar(
        title: const Text("Add Music"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Playlist and Music selection buttons
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        isPlaylistSelected = true;
                      });
                    },
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white),
                        borderRadius: BorderRadius.circular(30),
                        color: isPlaylistSelected ? Colors.white : null,
                      ),
                      child: Center(
                        child: Text(
                          "Playlist",
                          style: TextStyle(
                            color: isPlaylistSelected
                                ? Colors.black
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        isPlaylistSelected = false;
                      });
                    },
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white),
                        borderRadius: BorderRadius.circular(30),
                        color: !isPlaylistSelected ? Colors.white : null,
                      ),
                      child: Center(
                        child: Text(
                          "Music",
                          style: TextStyle(
                              color: !isPlaylistSelected
                                  ? Colors.black
                                  : Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Content based on selection
            Expanded(
              child: isPlaylistSelected
                  ? ListView.builder(
                      itemCount: widget.availablePlaylists.length,
                      itemBuilder: (context, index) {
                        final playlist = widget.availablePlaylists[index];
                        return ListTile(
                          leading: Container(
                            width: 50,
                            height: 50,
                            child: CachedNetworkImage(
                              imageUrl: playlist.imagePath,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[800],
                              ),
                              errorWidget: (context, url, error) => Icon(
                                Icons.music_note,
                                color: Colors.grey[400],
                              ),
                            ),
                          ),
                          title: Text(
                            playlist.name,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            "${playlist.songCount} songs",
                            style: const TextStyle(color: Colors.white54),
                          ),
                          onTap: () {
                            // Handle playlist selection
                          },
                        );
                      },
                    )
                  : ListView.builder(
                      itemCount: widget.availableSongs.length,
                      itemBuilder: (context, index) {
                        final song = widget.availableSongs[index];
                        return ListTile(
                          leading: Container(
                            width: 50,
                            height: 50,
                            child: CachedNetworkImage(
                              imageUrl: song.imagePath,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[800],
                              ),
                              errorWidget: (context, url, error) => Icon(
                                Icons.music_note,
                                color: Colors.grey[400],
                              ),
                            ),
                          ),
                          title: Text(
                            song.songName,
                            style: const TextStyle(color: Colors.white),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            song.artistName,
                            style: const TextStyle(color: Colors.white54),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              selectedSongs.contains(song)
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: selectedSongs.contains(song)
                                  ? Colors.pink
                                  : Colors.grey,
                            ),
                            onPressed: () {
                              toggleSelection(song);
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pop(context, selectedSongs);
        },
        backgroundColor: Colors.pink,
        child: const Icon(Icons.add),
      ),
    );
  }
}