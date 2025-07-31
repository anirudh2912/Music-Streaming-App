import 'package:flutter/material.dart';
import 'package:websonix/components/profile_avatar.dart';
import 'dart:math';
import 'blend_success_screen.dart';
import 'package:websonix/pages/blend/magnifying_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/user_provider.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class JoinBlendScreen extends StatefulWidget {
  final String? username;

  const JoinBlendScreen({super.key, required this.username});

  @override
  _JoinBlendScreenState createState() => _JoinBlendScreenState();
}

class _JoinBlendScreenState extends State<JoinBlendScreen> {
  String senderUserId = '';
  String senderUsername = '';
  double matchPercentage = 0.0;
  bool isLoading = false;
  final CosmosRestService _cosmosService = CosmosRestService();
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    
    print('[JOIN_BLEND][DEBUG] 🚀 Initializing JoinBlendScreen with:');
    print('[JOIN_BLEND][DEBUG] 👤 Target Username: ${widget.username}');
    print('[JOIN_BLEND][DEBUG] 👤 Current User UUID: ${_currentUser?.uid}');
    
    if (widget.username != null && _currentUser != null) {
      fetchSenderUserData();
    }
  }

  Future<void> fetchSenderUserData() async {
    try {
      print('[JOIN_BLEND][DEBUG] 🔍 Fetching sender user data for username: ${widget.username}');
      
      // Find the sender user by username
      final users = await _cosmosService.find('users', {'username': widget.username});
      
      if (users.isNotEmpty) {
        final senderUser = users.first;
        senderUserId = senderUser['id'] ?? senderUser['_id'] ?? '';
        senderUsername = senderUser['username'] ?? widget.username ?? '';
        
        print('[JOIN_BLEND][DEBUG] ✅ Found sender user:');
        print('[JOIN_BLEND][DEBUG] 👤 Sender UUID: $senderUserId');
        print('[JOIN_BLEND][DEBUG] 👤 Sender Username: $senderUsername');
        
        if (senderUserId.isNotEmpty && _currentUser != null) {
          // Calculate match percentage between current user and sender
          matchPercentage = await calculateMatchPercentage(senderUserId, _currentUser!.uid);
          print('[JOIN_BLEND][DEBUG] 📊 Calculated match percentage: ${matchPercentage.toStringAsFixed(1)}%');
        }
        
        if (mounted) {
          setState(() {});
        }
      } else {
        print('[JOIN_BLEND][DEBUG] ❌ No user found with username: ${widget.username}');
      }
    } catch (e) {
      print('[JOIN_BLEND][ERROR] ❌ Error fetching sender user data: $e');
    }
  }

  Future<double> calculateMatchPercentage(String senderUserId, String currentUserId) async {
    try {
      print('[JOIN_BLEND][DEBUG] 🔄 Calculating match percentage between:');
      print('[JOIN_BLEND][DEBUG] 👤 Sender UUID: $senderUserId');
      print('[JOIN_BLEND][DEBUG] 👤 Current UUID: $currentUserId');
      
      // Fetch preferences for both users
      final senderPrefsList = await _cosmosService.find('preferences', {'id': senderUserId});
      final currentPrefsList = await _cosmosService.find('preferences', {'id': currentUserId});

      print('[JOIN_BLEND][DEBUG] 📊 Sender preferences found: ${senderPrefsList.length}');
      print('[JOIN_BLEND][DEBUG] 📊 Current preferences found: ${currentPrefsList.length}');

      // If preferences missing for either user, return 0
      if (senderPrefsList.isEmpty || currentPrefsList.isEmpty) {
        print('[JOIN_BLEND][DEBUG] ⚠️ Missing preferences for one or both users');
        return 0.0;
      }

      final senderPrefs = senderPrefsList.first;
      final currentPrefs = currentPrefsList.first;

      // Extract selected artists and genres
      final List<String> senderArtists = List<String>.from(senderPrefs['selectedArtists'] ?? []);
      final List<String> senderGenres = List<String>.from(senderPrefs['selectedGenres'] ?? []);
      final List<String> currentArtists = List<String>.from(currentPrefs['selectedArtists'] ?? []);
      final List<String> currentGenres = List<String>.from(currentPrefs['selectedGenres'] ?? []);

      print('[JOIN_BLEND][DEBUG] 🎵 Sender Artists: ${senderArtists.length} items');
      print('[JOIN_BLEND][DEBUG] 🎵 Sender Genres: ${senderGenres.length} items');
      print('[JOIN_BLEND][DEBUG] 🎵 Current Artists: ${currentArtists.length} items');
      print('[JOIN_BLEND][DEBUG] 🎵 Current Genres: ${currentGenres.length} items');

      // Calculate weighted match percentage: 60% artists + 40% genres
      final artistMatchScore = _calculateMatch(senderArtists, currentArtists);
      final genreMatchScore = _calculateMatch(senderGenres, currentGenres);
      final totalMatchScore = (artistMatchScore * 0.6) + (genreMatchScore * 0.4);

      print('[JOIN_BLEND][DEBUG] 📊 Artist Match Score: ${artistMatchScore.toStringAsFixed(1)}%');
      print('[JOIN_BLEND][DEBUG] 📊 Genre Match Score: ${genreMatchScore.toStringAsFixed(1)}%');
      print('[JOIN_BLEND][DEBUG] 📊 Total Match Score: ${totalMatchScore.toStringAsFixed(1)}%');

      return totalMatchScore;
    } catch (e) {
      print('[JOIN_BLEND][ERROR] ❌ Error calculating match percentage: $e');
      return 0.0;
    }
  }

  /// Computes the percentage of items that match between two lists
  /// Returns value 0 to 100
  double _calculateMatch(List<String> list1, List<String> list2) {
    if (list1.isEmpty || list2.isEmpty) return 0.0;
    
    final set1 = list1.map((item) => item.toLowerCase().trim()).toSet();
    final set2 = list2.map((item) => item.toLowerCase().trim()).toSet();
    
    final commonItemsCount = set1.intersection(set2).length;
    final maxLength = max(list1.length, list2.length);
    
    return (commonItemsCount / maxLength) * 100;
  }

  void onJoinPressed() async {
    if (_currentUser == null) {
      print('[JOIN_BLEND][ERROR] ❌ No current user found');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User not authenticated')),
      );
      return;
    }

    if (senderUserId.isEmpty) {
      print('[JOIN_BLEND][ERROR] ❌ Sender user ID is empty');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to find the sender user')),
      );
      return;
    }

    // Validate that we're not trying to blend with ourselves
    if (senderUserId == _currentUser!.uid) {
      print('[JOIN_BLEND][ERROR] ❌ Attempted to join own blend');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot join your own blend')),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // Refresh sender data and match calculation
      await fetchSenderUserData();

      print('[JOIN_BLEND][DEBUG] 🚀 Navigating to MagnifyingScreen with:');
      print('[JOIN_BLEND][DEBUG] 👤 Sender Username: $senderUsername');
      print('[JOIN_BLEND][DEBUG] 👤 Requester UUID (sender): $senderUserId');
      print('[JOIN_BLEND][DEBUG] 👤 Acceptor UUID (current): ${_currentUser!.uid}');

      setState(() {
        isLoading = false;
      });

Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => MagnifyingScreen(
      senderUsername: senderUsername,
      requesterUserId: senderUserId,
      acceptorUserId: _currentUser!.uid,
      isLinkBasedBlend: true,  // Mark as link-based
    ),
  ),
);
    } catch (e) {
      print('[JOIN_BLEND][ERROR] ❌ Error in onJoinPressed: $e');
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining blend: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text("Create a Blend"),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: isLoading
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEC8136)),
                      ),
                      SizedBox(height: 16),
                      Text(
                        "Preparing your blend...",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 170,
                        height: 120,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: Builder(
                                builder: (context) {
                                  final userProvider = Provider.of<UserProvider>(context);
                                  final profileImage = userProvider.profileImage ?? '';
                                  final username = userProvider.username ?? '';
                                  if (profileImage.isNotEmpty) {
                                    return CircleAvatar(
                                      backgroundImage: NetworkImage(profileImage),
                                      radius: 50,
                                    );
                                  } else {
                                    return ProfileAvatar(
                                      letter: username.isNotEmpty
                                          ? username[0].toUpperCase()
                                          : "U",
                                      color: Colors.green,
                                      radius: 50,
                                    );
                                  }
                                },
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: ProfileAvatar(
                                letter: widget.username?.isNotEmpty == true
                                    ? widget.username![0].toUpperCase()
                                    : "S",
                                color: Colors.yellow,
                                radius: 50,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Join This Blend by ${widget.username ?? 'Unknown User'}",
                        style: TextStyle(
                          fontSize: 30,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Blend gives you social recommendations based on the music tastes.",
                        style: TextStyle(
                          fontSize: 15,
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      
                      // Show match percentage if calculated
                      if (matchPercentage > 0) ...[
                        SizedBox(height: 16),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Color(0xFFEC8136).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Color(0xFFEC8136), width: 1),
                          ),
                          child: Text(
                            "Predicted Match: ${matchPercentage.toStringAsFixed(0)}%",
                            style: TextStyle(
                              color: Color(0xFFEC8136),
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      
                      SizedBox(height: 20),
                      Row(
                        children: [
                          Icon(
                            Icons.play_arrow,
                            size: 30,
                            color: Color(0xFFEC8136),
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Invite up to 10 friends to a Blend",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.play_arrow,
                            size: 30,
                            color: Color(0xFFEC8136),
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              "Your friends will be able to add their friends",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: senderUserId.isNotEmpty ? onJoinPressed : null,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                          decoration: BoxDecoration(
                            color: senderUserId.isNotEmpty 
                                ? Color(0xFFEC8136) 
                                : Colors.grey,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Text(
                            senderUserId.isNotEmpty ? "Join" : "Loading...",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Joined",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 60,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: friends.length,
                            itemBuilder: (context, index) => Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: ProfileAvatarWithName(
                                title: friends[index],
                                color: getRandomColor(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Color getRandomColor() {
    final Random random = Random();
    return Color.fromARGB(
      255,
      random.nextInt(256),
      random.nextInt(256),
      random.nextInt(256),
    );
  }
}

class ProfileAvatarWithName extends StatelessWidget {
  final String title;
  final Color color;
  const ProfileAvatarWithName(
      {super.key, required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ProfileAvatar(letter: title[0], color: color, radius: 15),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 7,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

List<String> friends = [
  "Amit",
  "Pratyush",
  "Ayushman",
];
