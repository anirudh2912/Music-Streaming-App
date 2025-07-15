import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class PlaylistScreen extends StatefulWidget {
  final List<String> songs;

  const PlaylistScreen({Key? key, required this.songs}) : super(key: key);

  @override
  _PlaylistScreenState createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  /// We will fetch NFTs for each song and store them in a list of documents.
  late Future<List<Map<String, dynamic>>> _futureNFTDocs;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _futureNFTDocs = _fetchNFTsForSongs(widget.songs);
  }

  /// Fetch NFT documents from CosmosDB that match each of the song names.
  Future<List<Map<String, dynamic>>> _fetchNFTsForSongs(
      List<String> songs) async {
    List<Map<String, dynamic>> allMatchedDocs = [];

    for (String song in songs) {
      try {
        // Query for NFTs with matching song name
        final docs = await _cosmosService.find('nfts', {'metadata.name': song});
        allMatchedDocs.addAll(docs);
      } catch (e) {
        print('Error fetching NFTs for song $song: $e');
      }
    }
    return allMatchedDocs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Suggested Playlist"),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureNFTDocs,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No matching NFTs found."));
          }

          final nftDocs = snapshot.data!;
          return ListView.builder(
            itemCount: nftDocs.length,
            itemBuilder: (context, index) {
              final doc = nftDocs[index];
              final metadata = doc['metadata'] ?? {};
              final name = metadata['name'] ?? 'Unknown Name';
              final description = metadata['description'] ?? 'No description';
              final imageUrl = metadata['image'] ?? '';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: imageUrl.isNotEmpty
                      ? Image.network(imageUrl, width: 50, fit: BoxFit.cover)
                      : const Icon(Icons.music_note),
                  title: Text(name),
                  subtitle: Text(description),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
