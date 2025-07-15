import 'package:flutter/material.dart';

class PastTab extends StatelessWidget {
  final String? artistId;
  const PastTab({super.key, this.artistId});

  Future<String> fetchArtistName(String? artistId) async {
    if (artistId == null) return 'Artist Name';
    // await CosmosDbService.connect(); // This line is removed as per the edit hint.
    // final coll = CosmosDbService.db.collection('artists'); // This line is removed as per the edit hint.
    // final doc = await coll.findOne({'_id': artistId}); // This line is removed as per the edit hint.
    return 'Artist Name'; // Placeholder return as CosmosDbService is removed.
  }

  @override
  Widget build(BuildContext context) {
    // For demo, use a placeholder artistId. Replace with real event data if available.
    final String demoArtistId = artistId ?? 'varunpadha';
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: List.generate(
            6,
            (index) => FutureBuilder<String>(
                  future: fetchArtistName(demoArtistId),
                  builder: (context, snapshot) {
                    final artistName = snapshot.data ?? 'Artist Name';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('12 days ago',
                                    style: TextStyle(
                                        color: Colors.black54, fontSize: 15)),
                                const SizedBox(height: 4),
                                Text(artistName,
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18)),
                                const SizedBox(height: 4),
                                const Text('Event Name',
                                    style: TextStyle(
                                        color: Colors.black54, fontSize: 15)),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 28, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.black,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: const Text('Play',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                )),
      ),
    );
  }
}
