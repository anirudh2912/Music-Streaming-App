import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PlaylistScreen extends StatefulWidget {
  final List<String> songs;

  const PlaylistScreen({Key? key, required this.songs}) : super(key: key);

  @override
  _PlaylistScreenState createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  /// We will fetch NFTs for each song and store them in a list of documents.
  late Future<List<DocumentSnapshot>> _futureNFTDocs;

  @override
  void initState() {
    super.initState();
    _futureNFTDocs = _fetchNFTsForSongs(widget.songs);
  }

  /// Fetch NFT documents from Firestore that match each of the song names.
  Future<List<DocumentSnapshot>> _fetchNFTsForSongs(List<String> songs) async {
    // This will hold all the matched NFT docs for all songs.
    List<DocumentSnapshot> allMatchedDocs = [];

    // If you have many songs, you may want to use "whereIn" in Firestore 
    // (but note the 10-item limit on 'whereIn').
    // Otherwise, you can do multiple queries, one per song, as below:

    for (String song in songs) {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('nfts')
          // Adjust the field below if your 'name' is stored differently, e.g. 'metadata.name'
          .where('metadata.name', isEqualTo: song)
          .get();

      // Add any documents found to the combined list
      allMatchedDocs.addAll(querySnapshot.docs);
    }

    return allMatchedDocs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Suggested Playlist"),
      ),
      body: FutureBuilder<List<DocumentSnapshot>>(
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
              // Adjust your fields below according to your Firestore structure
              final metadata = doc['metadata'];
              final name = metadata['name'] ?? 'Unknown Name';
              final description = metadata['description'] ?? 'No description';
              // This could be your image or animation URL
              final imageUrl = doc['animation_url'] ?? '';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: imageUrl.isNotEmpty
                      ? Image.network(imageUrl, width: 50, fit: BoxFit.cover)
                      : const Icon(Icons.music_note),
                  title: Text(name),
                  subtitle: Text(description),
                  // If you also have an 'artist' field, you could show it here
                ),
              );
            },
          );
        },
      ),
    );
  }
}
