import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class BlendPlaylistScreen extends StatelessWidget {
  final String user1;
  final String user2;
  final List<String> commonArtists;

  const BlendPlaylistScreen({
    super.key,
    required this.user1,
    required this.user2,
    required this.commonArtists,
  });

  Future<List<Map<String, dynamic>>> _getSongsForCommonArtists() async {
    final cosmos = CosmosRestService();
    final allNfts = await cosmos.find('nfts');
    final results = <Map<String, dynamic>>[];
    for (final nft in allNfts) {
      final artistField = nft['artist'] ?? '';
      final allArtists = artistField.split(',').map((a) => a.trim()).toSet();
      if (commonArtists.any((c) => allArtists.contains(c))) {
        results.add(nft);
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 24, 8, 45),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 255, 255, 0),
        elevation: 0,
        toolbarHeight: 56,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _getSongsForCommonArtists(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final playlist = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: MediaQuery.of(context).size.width,
                height: 120,
                decoration: const BoxDecoration(
                  color: Color.fromARGB(255, 255, 255, 0),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.center,
                  children: [
                    Container(color: const Color.fromARGB(255, 255, 255, 0)),
                    Image.asset(
                      "lib/assets/blend_image.jpg",
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      top: 10,
                      child: Center(
                        child: Text(
                          "$user1 + $user2",
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  "Your Blend Music For $user1 + $user2",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
              Expanded(
                child: playlist.isEmpty
                    ? const Center(child: Text("No Songs Found", style: TextStyle(color: Colors.white)))
                    : ListView.builder(
                        itemCount: playlist.length,
                        itemExtent: 60,
                        itemBuilder: (context, index) {
                          final song = playlist[index];
                          return ListTile(
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                image: DecorationImage(
                                  image: NetworkImage(song['image'] ?? ""),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            title: Text(
                              song['name'] ?? 'Unknown',
                              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              song['artist'] ?? "",
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.play_arrow, color: Colors.white),
                              onPressed: () {
                                // Play the song (implement your logic)
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
