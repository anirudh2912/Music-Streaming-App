import 'package:flutter/material.dart';
import 'package:websonix/services/exclusive_drops_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ExclusiveDropsScreen extends StatefulWidget {
  const ExclusiveDropsScreen({super.key});

  @override
  State<ExclusiveDropsScreen> createState() => _ExclusiveDropsScreenState();
}

class _ExclusiveDropsScreenState extends State<ExclusiveDropsScreen> {
  final ExclusiveDropsService _exclusiveDropsService = ExclusiveDropsService();
  List<Map<String, dynamic>> _exclusiveDrops = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _testConnection();
    _fetchExclusiveDrops();
  }

  Future<void> _testConnection() async {
    try {
      print('[ExclusiveDropsScreen] Testing Cosmos DB connection...');
      
      // Test with the service method
      final testResult = await _exclusiveDropsService.testConnection();
      
      if (testResult['success']) {
        print('[ExclusiveDropsScreen] Connection test successful. Found ${testResult['songsCount']} songs.');
        
        // Show sample data for debugging
        if (testResult['sampleData'] != null) {
          print('[ExclusiveDropsScreen] Sample data: ${testResult['sampleData']}');
        }
      } else {
        print('[ExclusiveDropsScreen] Connection test failed: ${testResult['error']}');
      }
    } catch (e) {
      print('[ExclusiveDropsScreen] Connection test failed: $e');
    }
  }

  Future<void> _fetchExclusiveDrops() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      print('[ExclusiveDropsScreen] Starting to fetch exclusive drops...');

      // Fetch exclusive drops from the Songs container
      final drops = await _exclusiveDropsService.fetchExclusiveDrops();

      print('[ExclusiveDropsScreen] Fetched ${drops.length} drops');

      setState(() {
        _exclusiveDrops = drops;
        _isLoading = false;
      });

      print('[ExclusiveDropsScreen] State updated with ${_exclusiveDrops.length} drops');
    } catch (e) {
      print('[ExclusiveDropsScreen] Error fetching exclusive drops: $e');
      setState(() {
        _error = 'Error fetching exclusive drops: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _searchDrops(String query) async {
    if (query.isEmpty) {
      await _fetchExclusiveDrops();
      return;
    }

    try {
      setState(() {
        _isLoading = true;
      });

      final searchResults = await _exclusiveDropsService.searchExclusiveDrops(query);
      
      setState(() {
        _exclusiveDrops = searchResults;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error searching drops: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _filterDrops(String filter) async {
    try {
      setState(() {
        _isLoading = true;
        _selectedFilter = filter;
      });

      List<Map<String, dynamic>> filteredDrops;

      switch (filter) {
        case 'Trending':
          filteredDrops = await _exclusiveDropsService.fetchTrendingExclusiveDrops();
          break;
        case 'Latest':
          filteredDrops = await _exclusiveDropsService.fetchLatestExclusiveDrops();
          break;
        case 'All':
        default:
          filteredDrops = await _exclusiveDropsService.fetchExclusiveDrops();
          break;
      }

      setState(() {
        _exclusiveDrops = filteredDrops;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error filtering drops: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF140A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF140A20),
        elevation: 0,
        title: const Text(
          'Exclusive Drops',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchExclusiveDrops,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  onChanged: (value) {
                    _searchQuery = value;
                    _searchDrops(value);
                  },
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search exclusive drops...',
                    hintStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.search, color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF1E102A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Filter Buttons
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Trending'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Latest'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Content
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String filter) {
    final isSelected = _selectedFilter == filter;
    return FilterChip(
      label: Text(
        filter,
        style: TextStyle(
          color: isSelected ? Colors.black : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          _filterDrops(filter);
        }
      },
      backgroundColor: const Color(0xFF1E102A),
      selectedColor: const Color(0xFFDCB44A),
      checkmarkColor: Colors.black,
      side: BorderSide(
        color: isSelected ? const Color(0xFFDCB44A) : Colors.white70,
        width: 1,
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Colors.white,
            ),
            SizedBox(height: 16),
            Text(
              'Loading exclusive drops...',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchExclusiveDrops,
              child: const Text('Retry'),
            ),
            const SizedBox(height: 16),
            // Debug info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Text(
                    'Debug Info:',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Drops loaded: ${_exclusiveDrops.length}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Search query: "$_searchQuery"',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Selected filter: $_selectedFilter',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_exclusiveDrops.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.music_note,
              color: Colors.white70,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              'No exclusive drops available',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            // Debug info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Text(
                    'Debug Info:',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Drops loaded: ${_exclusiveDrops.length}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Search query: "$_searchQuery"',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Selected filter: $_selectedFilter',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      print('[ExclusiveDropsScreen] Manual refresh triggered');
                      _fetchExclusiveDrops();
                    },
                    child: const Text('Refresh Data'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchExclusiveDrops,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _exclusiveDrops.length,
        itemBuilder: (context, index) {
          final drop = _exclusiveDrops[index];
          return _buildExclusiveDropCard(drop);
        },
      ),
    );
  }

  Widget _buildExclusiveDropCard(Map<String, dynamic> drop) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E102A),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: drop['coverImageUrl'] != null && drop['coverImageUrl'].isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: drop['coverImageUrl'],
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[800],
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[800],
                        child: const Icon(
                          Icons.music_note,
                          color: Colors.white70,
                          size: 48,
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.grey[800],
                      child: const Icon(
                        Icons.music_note,
                        color: Colors.white70,
                        size: 48,
                      ),
                    ),
            ),
          ),
          
          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title and Price
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        drop['title'] ?? 'Unknown Title',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCB44A),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${drop['price']} coins',
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                // Artist
                Text(
                  drop['artist'] ?? 'Unknown Artist',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                
                const SizedBox(height: 4),
                
                // Genre and Stats
                Row(
                  children: [
                    if (drop['genre'] != null && drop['genre'].isNotEmpty)
                      Expanded(
                        child: Text(
                          drop['genre'],
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if (drop['plays'] != null && drop['plays'] > 0)
                      Row(
                        children: [
                          const Icon(Icons.play_arrow, color: Colors.white54, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${drop['plays']}',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _playPreview(drop),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7A45E5),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Preview'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _purchaseDrop(drop),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDCB44A),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Purchase'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _playPreview(Map<String, dynamic> drop) {
    // TODO: Implement preview functionality
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Preview: ${drop['title']}'),
        backgroundColor: const Color(0xFF7A45E5),
      ),
    );
  }

  void _purchaseDrop(Map<String, dynamic> drop) {
    // TODO: Implement purchase functionality
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E102A),
        title: Text(
          'Purchase ${drop['title']}?',
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          'This will cost ${drop['price']} coins. Continue?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement actual purchase logic
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Purchased: ${drop['title']}'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDCB44A),
              foregroundColor: Colors.black,
            ),
            child: const Text('Purchase'),
          ),
        ],
      ),
    );
  }
} 