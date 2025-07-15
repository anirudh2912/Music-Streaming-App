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
  const CollectiblesPage(
      {Key? key, this.initialTab = 0, required this.artistId})
      : super(key: key);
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
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    final userDocs = await _cosmosService.find('users', {'uid': userId});
    if (userDocs.isNotEmpty) {
      final userDoc = userDocs.first;
      setState(() {
        claimedCollectibles =
            List<String>.from(userDoc['claimed_collectibles'] ?? []);
      });
    }
  }

  Future<void> fetchArtistCollectibles() async {
    final docs = await _cosmosService
        .find('collectibles', {'artistId': widget.artistId});
    setState(() {
      artistCollectibles = docs.map<Map<String, dynamic>>((doc) {
        final data = Map<String, dynamic>.from(doc);
        data['id'] = doc['_id'].toString();
        return data;
      }).toList();
      isLoading = false;
    });
  }

  Future<void> _handleBuyNow(Map<String, dynamic> item) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CollectiblePaymentPage(
          id: item['id'],
          title: item['name'] ?? '',
          artistName: '',
          imageUrl: item['mediaUrl'] ?? '',
          itemPrice: item['price'] ?? 0,
          tax: 0,
          shipping: 0,
          total: item['price'] ?? 0,
        ),
      ),
    );
    if (result == true) {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null) {
        await _cosmosService.updateOne(
          'users',
          userId,
          {
            r'$push': {'claimed_collectibles': item['id']},
            r'$set': {
              'claimed_collectibles_details.${item['id']}': {
                'claimedAt': DateTime.now().toIso8601String(),
                'price': item['price'],
                'editionType': item['editionType'],
                'name': item['name'],
                'mediaUrl': item['mediaUrl'],
                'artistId': item['artistId'],
                'dropTime': item['dropTime'],
                'createdAt': item['createdAt'],
              }
            }
          },
        );
        await fetchClaimedCollectibles();
        setState(() {});
      }
    }
  }

  Future<Map<String, dynamic>> getClaimedCollectibleDetails(
      String collectibleId, Map<String, dynamic> claimedDoc) async {
    if (claimedDoc.containsKey('name') && claimedDoc.containsKey('mediaUrl')) {
      return claimedDoc;
    }
    final docs =
        await _cosmosService.find('collectibles', {'_id': collectibleId});
    if (docs.isNotEmpty) {
      return {...docs.first, ...claimedDoc};
    }
    return claimedDoc;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(
                builder: (context) => SfcsContent(artistId: widget.artistId)),
          ),
        ),
        title: const Text('Collectibles',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTabButton('Normal Collectibles', 0),
                const SizedBox(width: 8),
                _buildTabButton('Artist Collectibles', 1),
              ],
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: GridView.builder(
                      padding: const EdgeInsets.all(0),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.65,
                      ),
                      itemCount:
                          selectedTab == 0 ? 0 : artistCollectibles.length,
                      itemBuilder: (context, index) {
                        if (selectedTab == 0) {
                          // TODO: Implement Normal Collectibles logic if needed
                          return const SizedBox();
                        }
                        final item = artistCollectibles[index];
                        final editionType = item['editionType'] ?? '';
                        final badge =
                            editionType == 'Platinum' ? 'Rare' : 'Common';
                        final isClaimed =
                            claimedCollectibles.contains(item['id']);
                        final dropTime = (item['dropTime'] is DateTime)
                            ? item['dropTime']
                            : null;
                        final createdAt = (item['createdAt'] is DateTime)
                            ? item['createdAt']
                            : null;
                        final now = DateTime.now();
                        final isAvailable =
                            dropTime != null && now.isAfter(dropTime);
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          margin: const EdgeInsets.all(0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(8),
                                      topRight: Radius.circular(8),
                                    ),
                                    child: item['mediaUrl'] != null &&
                                            item['mediaUrl']
                                                .toString()
                                                .isNotEmpty
                                        ? Image.network(
                                            item['mediaUrl'],
                                            height: 80,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          )
                                        : Container(
                                            height: 80,
                                            width: double.infinity,
                                            color: Colors.grey[300],
                                          ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: badge == 'Rare'
                                            ? Colors.pink
                                            : Colors.grey,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(
                                        badge,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Text(item['name'] ?? '',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15)),
                              ),
                              const SizedBox(height: 4),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8.0),
                                child: dropTime != null && !isAvailable
                                    ? Text('Available ${_formatDate(dropTime)}',
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.black54))
                                    : createdAt != null
                                        ? Text(
                                            'Created on ${_formatDate(createdAt)}',
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Colors.black54))
                                        : const SizedBox(),
                              ),
                              if (dropTime != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8.0, vertical: 2),
                                  child: Text(
                                    'Drop Time: ${_formatDate(dropTime)}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.black87),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8.0, vertical: 2),
                                child: Text(
                                  'Redemption: ${item['redemptionPeriod'] == true ? 'Yes' : 'No'}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black87),
                                ),
                              ),
                              const Spacer(),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8.0),
                                child: SizedBox(
                                  height: 36,
                                  width: double.infinity,
                                  child: isClaimed
                                      ? FutureBuilder<Map<String, dynamic>>(
                                          future: getClaimedCollectibleDetails(
                                              item['id'], item),
                                          builder: (context, snapshot) {
                                            if (!snapshot.hasData) {
                                              return Center(
                                                  child:
                                                      CircularProgressIndicator());
                                            }
                                            final claimedItem = snapshot.data!;
                                            final editionType =
                                                claimedItem['editionType'] ??
                                                    '';
                                            final badge =
                                                editionType == 'Platinum'
                                                    ? 'Rare'
                                                    : 'Common';
                                            final dropTime =
                                                (claimedItem['dropTime']
                                                        is DateTime)
                                                    ? claimedItem['dropTime']
                                                    : null;
                                            final createdAt =
                                                (claimedItem['createdAt']
                                                        is DateTime)
                                                    ? claimedItem['createdAt']
                                                    : null;
                                            return ElevatedButton(
                                              onPressed: null,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.grey,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(22),
                                                ),
                                                elevation: 0,
                                                padding: EdgeInsets.zero,
                                              ),
                                              child: Text(
                                                'Claimed',
                                                style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            );
                                          },
                                        )
                                      : ElevatedButton(
                                          onPressed: isAvailable
                                              ? () => _handleBuyNow(item)
                                              : null,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.pink,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                            ),
                                            elevation: 0,
                                            padding: EdgeInsets.zero,
                                          ),
                                          child: Text(
                                              isAvailable
                                                  ? 'Buy Now'
                                                  : 'Buy Now',
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar:
          _BottomNavBar(selectedIndex: 2, artistId: widget.artistId!),
    );
  }

  Widget _buildTabButton(String label, int tabIndex) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedTab = tabIndex;
          });
        },
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: selectedTab == tabIndex ? Colors.pink : Colors.grey[200],
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selectedTab == tabIndex ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold,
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
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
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
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavBarItem(
            icon: Icons.add,
            label: 'Live',
            selected: selectedIndex == 0,
            onTap: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                    builder: (context) =>
                        AskMeAnythingScreen(artistId: artistId)),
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
                    builder: (context) =>
                        CommunityChatRoom(artistId: artistId)),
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
  const _NavBarItem(
      {required this.icon,
      required this.label,
      this.selected = false,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: selected
            ? BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(8),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28, color: Colors.black),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.black)),
          ],
        ),
      ),
    );
  }
}
