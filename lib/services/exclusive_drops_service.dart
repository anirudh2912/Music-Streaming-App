import 'package:websonix/services/cosmos_rest_service.dart';

class ExclusiveDropsService {
  final CosmosRestService _cosmosService = CosmosRestService();

  /// Fetches exclusive drops from the Songs container in Cosmos DB
  Future<List<Map<String, dynamic>>> fetchExclusiveDrops() async {
    try {
      print('[ExclusiveDropsService] Starting to fetch exclusive drops...');
      
      // Fetch songs from the Songs container with no filter (get all)
      final songs = await _cosmosService.find('Songs');
      
      print('[ExclusiveDropsService] Raw songs data: ${songs.length} items found');
      
      if (songs.isEmpty) {
        print('[ExclusiveDropsService] No songs found in the Songs container');
        return [];
      }

      // Transform songs into exclusive drops format
      final exclusiveDrops = songs.map((song) {
        final data = song as Map<String, dynamic>;
        print('[ExclusiveDropsService] Processing song: ${data['title'] ?? 'Unknown'}');
        
        return {
          'id': data['id'] ?? '',
          'title': data['title'] ?? 'Unknown Title',
          'coverImageUrl': data['coverImageUrl'] ?? '',
          'mp3Url': data['mp3Url'] ?? '',
          'uploadedAt': data['uploadedAt'] ?? '',
          'artist': data['artist'] ?? 'Unknown Artist',
          'genre': data['genre'] ?? 'Unknown Genre',
          'price': data['price'] ?? 10, // Default price
          'isExclusive': data['isExclusive'] ?? true,
          'dropTime': data['dropTime'] ?? DateTime.now().toIso8601String(),
          'description': data['description'] ?? '',
          'duration': data['duration'] ?? 0,
          'plays': data['plays'] ?? 0,
          'likes': data['likes'] ?? 0,
        };
      }).toList();

      print('[ExclusiveDropsService] Transformed ${exclusiveDrops.length} exclusive drops');
      return exclusiveDrops;
    } catch (e) {
      print('[ExclusiveDropsService] Error fetching exclusive drops: $e');
      rethrow;
    }
  }

  /// Fetches exclusive drops with filtering options
  Future<List<Map<String, dynamic>>> fetchExclusiveDropsWithFilter({
    String? artist,
    String? genre,
    bool? isExclusive,
    int? minPrice,
    int? maxPrice,
  }) async {
    try {
      final allDrops = await fetchExclusiveDrops();
      
      return allDrops.where((drop) {
        // Filter by artist
        if (artist != null && artist.isNotEmpty) {
          if (!drop['artist'].toString().toLowerCase().contains(artist.toLowerCase())) {
            return false;
          }
        }
        
        // Filter by genre
        if (genre != null && genre.isNotEmpty) {
          if (!drop['genre'].toString().toLowerCase().contains(genre.toLowerCase())) {
            return false;
          }
        }
        
        // Filter by exclusive status
        if (isExclusive != null) {
          if (drop['isExclusive'] != isExclusive) {
            return false;
          }
        }
        
        // Filter by price range
        if (minPrice != null) {
          if (drop['price'] < minPrice) {
            return false;
          }
        }
        
        if (maxPrice != null) {
          if (drop['price'] > maxPrice) {
            return false;
          }
        }
        
        return true;
      }).toList();
    } catch (e) {
      print('Error fetching exclusive drops with filter: $e');
      rethrow;
    }
  }

  /// Fetches a specific exclusive drop by ID
  Future<Map<String, dynamic>?> fetchExclusiveDropById(String id) async {
    try {
      final songs = await _cosmosService.find('Songs', {'id': id});
      
      if (songs.isEmpty) {
        return null;
      }

      final data = songs.first as Map<String, dynamic>;
      return {
        'id': data['id'] ?? '',
        'title': data['title'] ?? 'Unknown Title',
        'coverImageUrl': data['coverImageUrl'] ?? '',
        'mp3Url': data['mp3Url'] ?? '',
        'uploadedAt': data['uploadedAt'] ?? '',
        'artist': data['artist'] ?? 'Unknown Artist',
        'genre': data['genre'] ?? 'Unknown Genre',
        'price': data['price'] ?? 10,
        'isExclusive': data['isExclusive'] ?? true,
        'dropTime': data['dropTime'] ?? DateTime.now().toIso8601String(),
        'description': data['description'] ?? '',
        'duration': data['duration'] ?? 0,
        'plays': data['plays'] ?? 0,
        'likes': data['likes'] ?? 0,
      };
    } catch (e) {
      print('Error fetching exclusive drop by ID: $e');
      rethrow;
    }
  }

  /// Fetches exclusive drops by artist
  Future<List<Map<String, dynamic>>> fetchExclusiveDropsByArtist(String artist) async {
    return fetchExclusiveDropsWithFilter(artist: artist);
  }

  /// Fetches exclusive drops by genre
  Future<List<Map<String, dynamic>>> fetchExclusiveDropsByGenre(String genre) async {
    return fetchExclusiveDropsWithFilter(genre: genre);
  }

  /// Fetches trending exclusive drops (sorted by plays)
  Future<List<Map<String, dynamic>>> fetchTrendingExclusiveDrops({int limit = 10}) async {
    try {
      final allDrops = await fetchExclusiveDrops();
      
      // Sort by plays (descending) and take top results
      allDrops.sort((a, b) => (b['plays'] ?? 0).compareTo(a['plays'] ?? 0));
      
      return allDrops.take(limit).toList();
    } catch (e) {
      print('Error fetching trending exclusive drops: $e');
      rethrow;
    }
  }

  /// Fetches latest exclusive drops (sorted by upload date)
  Future<List<Map<String, dynamic>>> fetchLatestExclusiveDrops({int limit = 10}) async {
    try {
      final allDrops = await fetchExclusiveDrops();
      
      // Sort by uploadedAt (descending) and take top results
      allDrops.sort((a, b) {
        final dateA = DateTime.tryParse(a['uploadedAt'] ?? '') ?? DateTime.now();
        final dateB = DateTime.tryParse(b['uploadedAt'] ?? '') ?? DateTime.now();
        return dateB.compareTo(dateA);
      });
      
      return allDrops.take(limit).toList();
    } catch (e) {
      print('Error fetching latest exclusive drops: $e');
      rethrow;
    }
  }

  /// Searches exclusive drops by title or artist
  Future<List<Map<String, dynamic>>> searchExclusiveDrops(String query) async {
    try {
      final allDrops = await fetchExclusiveDrops();
      
      return allDrops.where((drop) {
        final title = drop['title']?.toString().toLowerCase() ?? '';
        final artist = drop['artist']?.toString().toLowerCase() ?? '';
        final searchQuery = query.toLowerCase();
        
        return title.contains(searchQuery) || artist.contains(searchQuery);
      }).toList();
    } catch (e) {
      print('Error searching exclusive drops: $e');
      rethrow;
    }
  }

  /// Test method to verify Cosmos DB connection
  Future<Map<String, dynamic>> testConnection() async {
    try {
      print('[ExclusiveDropsService] Testing Cosmos DB connection...');
      
      // Test with a simple query to see if we can connect
      final songs = await _cosmosService.find('Songs');
      
      print('[ExclusiveDropsService] Connection test successful!');
      print('[ExclusiveDropsService] Found ${songs.length} songs in Songs container');
      
      // Show sample data if available
      if (songs.isNotEmpty) {
        final sampleSong = songs.first as Map<String, dynamic>;
        print('[ExclusiveDropsService] Sample song data:');
        print('[ExclusiveDropsService] - ID: ${sampleSong['id']}');
        print('[ExclusiveDropsService] - Title: ${sampleSong['title']}');
        print('[ExclusiveDropsService] - Artist: ${sampleSong['artist']}');
        print('[ExclusiveDropsService] - Cover URL: ${sampleSong['coverImageUrl']}');
        print('[ExclusiveDropsService] - MP3 URL: ${sampleSong['mp3Url']}');
      }
      
      return {
        'success': true,
        'songsCount': songs.length,
        'sampleData': songs.isNotEmpty ? songs.first : null,
      };
    } catch (e) {
      print('[ExclusiveDropsService] Connection test failed: $e');
      return {
        'success': false,
        'error': e.toString(),
        'songsCount': 0,
      };
    }
  }
} 