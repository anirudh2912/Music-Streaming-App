import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class SharedProfileView extends StatefulWidget {
  final String username;

  const SharedProfileView({super.key, required this.username});

  @override
  State<SharedProfileView> createState() => _SharedProfileViewState();
}

class _SharedProfileViewState extends State<SharedProfileView> {
  bool isLoading = true;
  String userId = '';
  String email = '';
  String profileImageUrl = '';
  Color profileColor = const Color(0xFFE57373);
  int matchPercentage = 0;
  List<Map<String, dynamic>> playlists = [];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final cosmos = CosmosRestService();
      final userDoc = await cosmos.queryCosmos(
        url: '/users?username=${Uri.encodeComponent(widget.username)}',
        method: 'GET',
      );
      final user = (userDoc is List && userDoc.isNotEmpty) ? userDoc.first : userDoc;
      if (user == null) {
        setState(() {
          isLoading = false;
        });
        return;
      }
      userId = user['_id']?.toString() ?? '';
      email = user['email'] ?? '';
      profileImageUrl = user['profileImage'] ?? '';
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await _calculateMatchPercentage(currentUser.email!, email);
      }
      await _fetchUserPlaylists(email);
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching user data: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _calculateMatchPercentage(
      String currentUserEmail, String sharedUserEmail) async {
    try {
      final cosmos = CosmosRestService();
      final currentUserPrefs = await cosmos.queryCosmos(
        url: '/preferences/${Uri.encodeComponent(currentUserEmail)}',
        method: 'GET',
      );
      final sharedUserPrefs = await cosmos.queryCosmos(
        url: '/preferences/${Uri.encodeComponent(sharedUserEmail)}',
        method: 'GET',
      );
      if (currentUserPrefs == null || sharedUserPrefs == null) {
        setState(() {
          matchPercentage = 0;
        });
        return;
      }
      final currentUserArtists =
          List<String>.from(currentUserPrefs['selectedArtists'] ?? []);
      final currentUserGenres =
          List<String>.from(currentUserPrefs['selectedGenres'] ?? []);
      final sharedUserArtists =
          List<String>.from(sharedUserPrefs['selectedArtists'] ?? []);
      final sharedUserGenres =
          List<String>.from(sharedUserPrefs['selectedGenres'] ?? []);
      final artistMatches =
          _calculateMatch(currentUserArtists, sharedUserArtists);
      final genreMatches = _calculateMatch(currentUserGenres, sharedUserGenres);
      final totalMatch = (artistMatches * 0.6) + (genreMatches * 0.4);
      setState(() {
        matchPercentage = totalMatch.round();
      });
    } catch (e) {
      print('Error calculating match: $e');
      setState(() {
        matchPercentage = 0;
      });
    }
  }

  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty && list2.isEmpty) return 0.0;

    final commonItems = list1.toSet().intersection(list2.toSet()).length;
    final maxLength = list1.length > list2.length ? list1.length : list2.length;

    return (commonItems / maxLength) * 100;
  }

  Future<void> _fetchUserPlaylists(String userEmail) async {
    try {
      final cosmos = CosmosRestService();
      final docs = await cosmos.queryCosmos(
        url: '/playlists?createdBy=${Uri.encodeComponent(userEmail)}',
        method: 'GET',
      );
      setState(() {
        playlists = List<Map<String, dynamic>>.from(docs.map((doc) => {
              'id': doc['_id']?.toString() ?? '',
              'name': doc['name'],
              'image': 'lib/assets/chaleya.png',
              'songs': doc['songs'] ?? [],
            }));
      });
    } catch (e) {
      print("Error fetching playlists: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.username),
        backgroundColor: const Color(0xFF120A22),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              profileColor,
              const Color(0xFF120A22),
              const Color(0xFF120A22),
            ],
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  const SizedBox(height: 30),

                  // Profile section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color:
                                profileImageUrl.isEmpty ? profileColor : null,
                            shape: BoxShape.circle,
                          ),
                          child: profileImageUrl.isNotEmpty
                              ? ClipOval(
                                  child: Image.network(
                                    profileImageUrl,
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Center(
                                        child: Text(
                                          widget.username.isNotEmpty
                                              ? widget.username[0].toUpperCase()
                                              : "A",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    widget.username.isNotEmpty
                                        ? widget.username[0].toUpperCase()
                                        : "A",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 20),

                        // Username and match percentage
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.username,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                "$matchPercentage% Match",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Blend button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE04DD6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              JoinBlendScreen(username: widget.username),
                        ),
                      );
                    },
                    child: const Text(
                      "Join Blend",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Playlist label
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Playlists",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  // Playlist list
                  Expanded(
                    child: playlists.isEmpty
                        ? const Center(
                            child: Text(
                              "No playlists to show",
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : ListView.builder(
                            itemCount: playlists.length,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemBuilder: (context, index) {
                              final playlist = playlists[index];
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8.0),
                                child: Row(
                                  children: [
                                    // Playlist image
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: Image.asset(
                                        'lib/assets/chaleya.png',
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Playlist info
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            playlist['name'],
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Playlist • ${playlist['songs']?.length ?? 0} songs",
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
