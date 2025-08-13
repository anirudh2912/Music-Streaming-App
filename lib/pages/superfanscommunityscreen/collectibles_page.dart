import 'package:flutter/material.dart';
import 'sfcsscreen.dart';
import 'ask_me_anything_screen.dart';
import 'community_chatroom.dart';
import 'collectible_payment_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class CollectiblesPage extends StatefulWidget {
  final int initialTab;
  final String artistId;
  final bool showBottomNav;
  
  const CollectiblesPage({
    Key? key,
    this.initialTab = 0,
    required this.artistId,
    this.showBottomNav = true,
  }) : super(key: key);
  
  @override
  _CollectiblesPageState createState() => _CollectiblesPageState();
}

class _CollectiblesPageState extends State<CollectiblesPage> {
  int selectedTab = 0; // 0: Normal, 1: Artist
  List<String> claimedCollectibles = [];
  List<Map<String, dynamic>> artistCollectibles = [];
  bool isLoading = true;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    selectedTab = widget.initialTab;
    fetchClaimedCollectibles();
    fetchArtistCollectibles();
  }

  Future<void> fetchClaimedCollectibles() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        print('[Collectibles] No user logged in');
        setState(() => claimedCollectibles = []);
        return;
      }
      
      // Use findOne without manual partition key - let the service handle it
      final userDoc = await _cosmosService.findOne('users', userId);
      
      if (userDoc != null) {
        setState(() {
          claimedCollectibles = List<String>.from(userDoc['claimed_collectibles'] ?? []);
          print('[Collectibles] Fetched ${claimedCollectibles.length} claimed collectibles');
        });
      } else {
        print('[Collectibles] User document not found: $userId');
        setState(() => claimedCollectibles = []);
      }
    } catch (e) {
      print('[Collectibles] Error fetching claimed collectibles: $e');
      setState(() => claimedCollectibles = []);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load your collectibles. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

Future<void> fetchArtistCollectibles() async {
  try {
    setState(() => isLoading = true);
    
    // Get all collectibles and filter by artistId
    final allCollectibles = await _cosmosService.find('collectibles');
    
    print('[Collectibles] Total collectibles found: ${allCollectibles.length}');
    
    // Filter for this specific artist
    final filteredCollectibles = allCollectibles.where((doc) {
      final docArtistId = doc['artistId'];
      final matches = docArtistId == widget.artistId;
      if (matches) {
        print('[Collectibles] Found matching collectible: ${doc['name']} for artist: $docArtistId');
      }
      return matches;
    }).toList();
    
    print('[Collectibles] Filtered collectibles for artist ${widget.artistId}: ${filteredCollectibles.length}');
    
    setState(() {
      artistCollectibles = filteredCollectibles.map<Map<String, dynamic>>((doc) {
        final data = Map<String, dynamic>.from(doc);
        // Ensure we have a proper ID field
        data['id'] = doc['id'] ?? doc['_id']?.toString() ?? '';
        
        // Handle dropTime - support both string and MongoDB date object formats
        if (data['dropTime'] != null) {
          if (data['dropTime'] is String) {
            try {
              data['dropTime'] = DateTime.parse(data['dropTime']);
            } catch (e) {
              print('[Collectibles] Error parsing dropTime string: $e');
              data['dropTime'] = null;
            }
          } else if (data['dropTime'] is Map<String, dynamic>) {
            // Handle MongoDB-style date: {"$date": "2025-07-01T15:32:00.000Z"}
            final dateMap = data['dropTime'] as Map<String, dynamic>;
            if (dateMap.containsKey('\$date') && dateMap['\$date'] is String) {
              try {
                data['dropTime'] = DateTime.parse(dateMap['\$date']);
                print('[Collectibles] Parsed MongoDB dropTime: ${data['dropTime']}');
              } catch (e) {
                print('[Collectibles] Error parsing MongoDB dropTime: $e');
                data['dropTime'] = null;
              }
            } else {
              data['dropTime'] = null;
            }
          }
        }
        
        // Handle createdAt - support both string and MongoDB date object formats
        if (data['createdAt'] != null) {
          if (data['createdAt'] is String) {
            try {
              data['createdAt'] = DateTime.parse(data['createdAt']);
            } catch (e) {
              print('[Collectibles] Error parsing createdAt string: $e');
              data['createdAt'] = DateTime.now();
            }
          } else if (data['createdAt'] is Map<String, dynamic>) {
            // Handle MongoDB-style date: {"$date": "2025-06-30T15:32:14.141Z"}
            final dateMap = data['createdAt'] as Map<String, dynamic>;
            if (dateMap.containsKey('\$date') && dateMap['\$date'] is String) {
              try {
                data['createdAt'] = DateTime.parse(dateMap['\$date']);
                print('[Collectibles] Parsed MongoDB createdAt: ${data['createdAt']}');
              } catch (e) {
                print('[Collectibles] Error parsing MongoDB createdAt: $e');
                data['createdAt'] = DateTime.now();
              }
            } else {
              data['createdAt'] = DateTime.now();
            }
          }
        } else {
          data['createdAt'] = DateTime.now();
        }
        
        return data;
      }).toList();
      
      print('[Collectibles] Processed ${artistCollectibles.length} collectibles for artist ${widget.artistId}');
      
      // Debug: Print each collectible's details
      for (int i = 0; i < artistCollectibles.length; i++) {
        final item = artistCollectibles[i];
        print('[Collectibles] Item $i: ${item['name']} - ID: ${item['id']} - Artist: ${item['artistId']}');
      }
    });
  } catch (e) {
    print('[Collectibles] Error fetching artist collectibles: $e');
    setState(() => artistCollectibles = []);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load collectibles. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } finally {
    if (mounted) {
      setState(() => isLoading = false);
    }
  }
}


  Future<void> _handleBuyNow(Map<String, dynamic> item) async {
    try {
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CollectiblePaymentPage(
            id: item['id'] ?? '',
            title: item['name']?.toString() ?? 'Collectible',
            artistName: '',
            imageUrl: item['mediaUrl']?.toString() ?? '',
            itemPrice: (item['price'] as num?)?.toDouble() ?? 0.0,
            tax: 0,
            shipping: 0,
            total: (item['price'] as num?)?.toDouble() ?? 0.0,
          ),
        ),
      );

      if (result == true) {
        final userId = FirebaseAuth.instance.currentUser?.uid;
        if (userId == null) {
          throw Exception('User not logged in');
        }

        // Get the current user document first
        final currentUserDoc = await _cosmosService.findOne('users', userId);
        if (currentUserDoc == null) {
          throw Exception('User document not found');
        }

        // Update claimed collectibles list
        final currentClaimedList = List<String>.from(currentUserDoc['claimed_collectibles'] ?? []);
        if (!currentClaimedList.contains(item['id'])) {
          currentClaimedList.add(item['id']);
        }

        // Update claimed collectibles details
        final currentClaimedDetails = Map<String, dynamic>.from(currentUserDoc['claimed_collectibles_details'] ?? {});
        currentClaimedDetails[item['id']] = {
          'claimedAt': DateTime.now().toIso8601String(),
          'price': item['price'],
          'editionType': item['editionType'],
          'name': item['name'],
          'mediaUrl': item['mediaUrl'],
          'artistId': item['artistId'],
          'dropTime': item['dropTime']?.toIso8601String(),
          'createdAt': item['createdAt']?.toIso8601String() ?? DateTime.now().toIso8601String(),
          'lastUpdated': DateTime.now().toIso8601String(),
        };

        // Prepare the complete update data - using direct field updates instead of MongoDB operators
        final updateData = {
          'claimed_collectibles': currentClaimedList,
          'claimed_collectibles_details': currentClaimedDetails,
          'lastUpdated': DateTime.now().toIso8601String(),
        };

        print('[Collectibles] Updating user document with: $updateData');

        // Update the user document
        await _cosmosService.updateOne('users', userId, updateData);

        // Refresh the UI
        await fetchClaimedCollectibles();
        
        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Collectible claimed successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      print('[Collectibles] Error claiming collectible: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to claim collectible: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handlePlaceholderBuyNow(Map<String, dynamic> item) async {
    try {
      // Navigate to payment page with placeholder data
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CollectiblePaymentPage(
            id: item['id'] ?? '',
            title: item['name']?.toString() ?? 'Collectible',
            artistName: 'Artist Name',
            imageUrl: item['mediaUrl']?.toString() ?? '',
            itemPrice: (item['price'] as num?)?.toDouble() ?? 99.99,
            tax: 5.99,
            shipping: 2.99,
            total: ((item['price'] as num?)?.toDouble() ?? 99.99) + 5.99 + 2.99,
          ),
        ),
      );

      if (result == true) {
        // Show success message for placeholder purchase
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Placeholder collectible purchased successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      print('[Collectibles] Error handling placeholder purchase: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to process placeholder purchase: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<Map<String, dynamic>> getClaimedCollectibleDetails(
      String collectibleId, Map<String, dynamic> claimedDoc) async {
    // If we already have the necessary details, return them
    if (claimedDoc.containsKey('name') && claimedDoc.containsKey('mediaUrl')) {
      return claimedDoc;
    }
    
    try {
      // Try to find the collectible details
      final allCollectibles = await _cosmosService.find('collectibles');
      final collectibleDoc = allCollectibles.firstWhere(
        (doc) => doc['id'] == collectibleId || doc['_id'] == collectibleId,
        orElse: () => <String, dynamic>{},
      );
      
      if (collectibleDoc.isNotEmpty) {
        return {...collectibleDoc, ...claimedDoc};
      }
    } catch (e) {
      print('[Collectibles] Error fetching collectible details: $e');
    }
    
    return claimedDoc;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => Scaffold(
                backgroundColor: Colors.white,
                body: SfcsContent(artistId: widget.artistId),
                bottomNavigationBar: widget.showBottomNav
                    ? _BottomNavBar(selectedIndex: 2, artistId: widget.artistId!)
                    : null,
              ),
            ),
          ),
        ),
        title: const Text(
          'Collectibles',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Tab selector
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                _buildTabButton('Normal Collectibles', 0),
                _buildTabButton('Artist Collectibles', 1),
              ],
            ),
          ),
          
          // Content
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.pink),
                    ),
                  )
                : _buildContent(),
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? _BottomNavBar(selectedIndex: 2, artistId: widget.artistId!)
          : null,
    );
  }

  // Placeholder items to display Figma-like grid when backend has no data
  List<Map<String, dynamic>> _placeholderItems() {
    final now = DateTime.now();
    return List.generate(8, (i) => {
          '__placeholder__': true,
          'id': 'placeholder_$i',
          'name': i % 2 == 0 ? 'Soundcheck Pass - June 2025' : 'Backstage Pass - July 2025',
          'mediaUrl': '',
          'editionType': i % 3 == 0 ? 'Platinum' : 'Standard',
          'dropTime': now.add(Duration(days: 7 + i)),
          'createdAt': now.subtract(Duration(days: 2 + i)),
        });
  }

  Widget _buildContent() {
    // Always show the grid UI per Figma. If no data, fill with placeholders.
    final items = selectedTab == 0
        ? _placeholderItems()
        : (artistCollectibles.isEmpty ? _placeholderItems() : artistCollectibles);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        padding: const EdgeInsets.only(bottom: 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.75,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final editionType = item['editionType'] ?? '';
          final badge = editionType == 'Platinum' ? 'Rare' : 'Common';
          final isPlaceholder = item['__placeholder__'] == true;
          final isClaimed = !isPlaceholder && claimedCollectibles.contains(item['id']);
          final dropTime = item['dropTime'] as DateTime?;
          final createdAt = item['createdAt'] as DateTime?;
          final now = DateTime.now();
          final isAvailable = dropTime == null || now.isAfter(dropTime);

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image with badge
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: item['mediaUrl'] != null && item['mediaUrl'].toString().isNotEmpty
                          ? Image.network(
                              item['mediaUrl'],
                              height: 110,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  height: 110,
                                  color: Colors.grey[300],
                                  child: const Icon(Icons.image_not_supported, size: 40),
                                );
                              },
                            )
                          : Container(
                              height: 110,
                              width: double.infinity,
                              color: Colors.grey[300],
                              child: const Icon(Icons.image, size: 40),
                            ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: badge == 'Rare' ? Color(0xFF7E57C2) : Colors.grey[600],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Name
                         Text(
                           item['name'] ?? 'Soundcheck Pass - June 2025',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        
                        const SizedBox(height: 6),
                        
                        // Single availability line like Figma
                        Text(
                          dropTime != null
                              ? 'Available ${_formatDate(dropTime)}'
                              : createdAt != null
                                  ? 'Available ${_formatDate(createdAt)}'
                                  : 'Available soon',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        
                        // Price
                        if (item['price'] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '\$${item['price']}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                        
                        const Spacer(),
                        
                        // Action button
                        SizedBox(
                          width: double.infinity,
                          height: 36,
                          child: isPlaceholder
                              ? GestureDetector(
                                  onTap: () => _handlePlaceholderBuyNow(item),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF36215A), Color(0xFFEC8136)],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'Buy Now',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : isClaimed
                              ? ElevatedButton(
                                  onPressed: null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.grey[400],
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Claimed',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: isAvailable ? () => _handleBuyNow(item) : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: Ink(
                                    decoration: BoxDecoration(
                                      gradient: isAvailable
                                          ? const LinearGradient(
                                              colors: [Color(0xFF36215A), Color(0xFFEC8136)],
                                              begin: Alignment.centerLeft,
                                              end: Alignment.centerRight,
                                            )
                                          : null,
                                      color: isAvailable ? null : Colors.grey[400],
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Container(
                                      alignment: Alignment.center,
                                      child: Text(
                                        isAvailable ? 'Buy Now' : 'Coming Soon',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabButton(String label, int tabIndex) {
    final isSelected = selectedTab == tabIndex;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedTab = tabIndex;
          });
        },
        child: Container(
          height: 40,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.black87,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return "${_monthName(date.month)} ${date.day}, ${date.year}";
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }
}

class _BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final String artistId;
  
  const _BottomNavBar({required this.selectedIndex, required this.artistId});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavBarItem(
            icon: Icons.live_tv,
            label: 'Live',
            selected: selectedIndex == 0,
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => AskMeAnythingScreen(artistId: artistId),
                ),
              );
            },
          ),
          _NavBarItem(
            icon: Icons.chat_bubble_outline,
            label: 'Chatroom',
            selected: selectedIndex == 1,
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => CommunityChatRoom(artistId: artistId),
                ),
              );
            },
          ),
          _NavBarItem(
            icon: Icons.card_giftcard,
            label: 'Collectibles',
            selected: selectedIndex == 2,
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  
  const _NavBarItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: selected
            ? BoxDecoration(
                color: Colors.pink[50],
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: selected ? Colors.pink : Colors.grey[600],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: selected ? Colors.pink : Colors.grey[600],
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
