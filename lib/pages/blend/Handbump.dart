import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:location/location.dart';
import 'package:permission_handler/permission_handler.dart' as perm;
import 'package:websonix/components/nearby_Search.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/pages/blend/magnifying_screen.dart';
import 'package:websonix/pages/blend/blend_screen.dart';

class LocationUpdatePage extends StatefulWidget {
  const LocationUpdatePage({Key? key}) : super(key: key);

  @override
  _LocationUpdatePageState createState() => _LocationUpdatePageState();
}

class _LocationUpdatePageState extends State<LocationUpdatePage> {
  late FirebaseFirestore _firestore;
  late FirebaseAuth _auth;
  User? _currentUser;

  final Location _location = Location();
  LocationData? _currentLocation;
  bool _isLoadingLocation = false;

  // Radius in meters (50 meters for this example).
  final double _radiusMeters = 50;

  List<NearbyUser> _nearbyUsers = [];
  StreamSubscription<QuerySnapshot>? _locationSubscription;
  StreamSubscription<DocumentSnapshot>? _joinRequestSubscription;

  // Set to track processed request IDs to avoid processing the same request multiple times
  final Set<String> _processedRequestIds = {};

  @override
  void initState() {
    super.initState();
    _initializePage();
    _listenForJoinRequestResponse();
  }

  Future<void> _initializePage() async {
    _firestore = FirebaseFirestore.instance;
    _auth = FirebaseAuth.instance;
    _currentUser = _auth.currentUser;

    if (_currentUser == null) {
      _showSnackBar('User not authenticated.');
      return;
    }

    // Clear any existing join requests for this user when the page initializes
    await _clearExistingJoinRequests();

    // Mark user as active on the location page.
    await _updatePresence(true);
    // Request location permission.
    await _requestLocationPermission();
    // Get initial location and update Firestore.
    await _getCurrentLocation();
    // Listen for location updates.
    _location.onLocationChanged.listen((LocationData newLocation) {
      setState(() {
        _currentLocation = newLocation;
      });
      _updateLocationInFirestore();
      _queryNearbyLocations();
    });
    // Perform initial query.
    _queryNearbyLocations();
    // Listen for incoming join requests (for this device as host).
    _listenForJoinRequests();
  }

  // Add this new method to clear existing join requests
  Future<void> _clearExistingJoinRequests() async {
    if (_currentUser == null) return;

    try {
      // Check if there are any requests where this user is the requester
      QuerySnapshot requestsAsRequester = await _firestore
          .collection('join_requests')
          .where('requesterId', isEqualTo: _currentUser!.uid)
          .get();

      // Delete any requests where this user is the requester
      for (var doc in requestsAsRequester.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      print("Error clearing existing join requests: $e");
    }
  }

  Future<void> _requestLocationPermission() async {
    var status = await perm.Permission.location.status;
    if (!status.isGranted) {
      status = await perm.Permission.location.request();
      if (!status.isGranted) {
        _showSnackBar("Location permission denied.");
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
    });
    try {
      _currentLocation = await _location.getLocation();
      await _updateLocationInFirestore();
    } catch (e) {
      _showSnackBar("Failed to get location: $e");
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  /// Updates (or creates/merges) the location document in the 'location' collection.
  Future<void> _updateLocationInFirestore() async {
    if (_currentUser == null || _currentLocation == null) return;
    String username = _currentUser!.displayName ??
        "User-${_currentUser!.uid.substring(0, 5)}";

    await _firestore.collection('location').doc(_currentUser!.uid).set({
      'location': GeoPoint(
        _currentLocation!.latitude!,
        _currentLocation!.longitude!,
      ),
      'lastUpdated': FieldValue.serverTimestamp(),
      'inLocationPage': true,
      'username': username,
    }, SetOptions(merge: true));
  }

  /// Update the user's presence flag.
  Future<void> _updatePresence(bool inPage) async {
    if (_currentUser == null) return;
    await _firestore.collection('location').doc(_currentUser!.uid).set({
      'inLocationPage': inPage,
    }, SetOptions(merge: true));
  }

  /// Query the 'location' collection for users currently on the location page.
  void _queryNearbyLocations() async {
    if (_currentLocation == null || _currentUser == null) return;

    await _locationSubscription?.cancel();

    _locationSubscription = _firestore
        .collection('location')
        .where('inLocationPage', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
      List<NearbyUser> users = [];
      for (var doc in snapshot.docs) {
        // Skip self.
        if (doc.id == _currentUser!.uid) continue;
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        if (data['location'] != null) {
          GeoPoint otherLoc = data['location'];
          double distance = _calculateDistance(
            _currentLocation!.latitude!,
            _currentLocation!.longitude!,
            otherLoc.latitude,
            otherLoc.longitude,
          );
          if (distance <= _radiusMeters) {
            users.add(NearbyUser(
              id: doc.id,
              username: data['username'] ?? 'Unknown',
              distance: distance,
              location: otherLoc,
            ));
          }
        }
      }
      users.sort((a, b) => a.distance.compareTo(b.distance));
      setState(() {
        _nearbyUsers = users;
      });
    });
  }

  // Calculate distance using the Haversine formula.
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371000; // meters
    double dLat = _degToRad(lat2 - lat1);
    double dLon = _degToRad(lon2 - lon1);
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _degToRad(double degrees) {
    return degrees * (pi / 180);
  }

  /// When a user taps on a nearby user's name, send a join request.
  Future<void> _sendJoinRequest(
      String targetUserId, String targetUsername) async {
    if (_currentUser == null) return;
    // Prepare join request data.
    String requesterId = _currentUser!.uid;
    String requesterName =
        _currentUser!.displayName ?? "User-${requesterId.substring(0, 5)}";

    // Generate a unique request ID
    String requestId = DateTime.now().millisecondsSinceEpoch.toString();

    // Write the join request into a dedicated collection "join_requests".
    // We use the target user's UID as the document id (they're the host)
    await _firestore.collection('join_requests').doc(targetUserId).set({
      'requesterId': requesterId,
      'requesterName': requesterName,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'pending',
      'requestId': requestId,
    });
    _showSnackBar("Join request sent to $targetUsername");
  }

  /// Listen for incoming join requests for the current device.
  void _listenForJoinRequests() {
    if (_currentUser == null) return;

    _joinRequestSubscription = _firestore
        .collection('join_requests')
        .doc(_currentUser!.uid)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        Map<String, dynamic> data = snapshot.data() as Map<String, dynamic>;

        // Check if this is a pending request
        if (data['status'] == 'pending') {
          String requesterId = data['requesterId'];
          String requesterName = data['requesterName'];
          String requestId = data['requestId'] ?? '';

          // Only show the dialog if we haven't processed this request yet
          if (!_processedRequestIds.contains(requestId)) {
            _showJoinRequestDialog(requesterId, requesterName, requestId);
          }
        }
      }
    });
  }

  /// Show a popup dialog on the target device asking to accept or decline the join request.
  // void _showJoinRequestDialog(String requesterId, String requesterName, String requestId) {
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (BuildContext context) {
  //       return AlertDialog(

  //         title: Text("Join Request"),
  //         content: Text("$requesterName wants to join your blend."),
  //         actions: [
  //           TextButton(
  //             onPressed: () {
  //               _respondToJoinRequest(requesterId, false, requestId);
  //               Navigator.of(context).pop();
  //             },
  //             child: Text("Decline"),
  //           ),
  //           TextButton(
  //             onPressed: () {
  //               _respondToJoinRequest(requesterId, true, requestId);
  //               Navigator.of(context).pop();
  //             },
  //             child: Text("Accept"),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  void _showJoinRequestDialog(
      String requesterId, String requesterName, String requestId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Color(0xFF0B0620), // Dark background
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Overlapping Avatars
                Container(
                  width: 200, // or MediaQuery.of(context).size.width * 0.6
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      Positioned(
                        left: 80,
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Color(0xFF5BA38F),
                          child: Text(
                            "V",
                            style: TextStyle(
                                fontSize: 40, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Color(0xFFF5B73E),
                        child: Text(
                          "A",
                          style: TextStyle(
                              fontSize: 40, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 32),

                // Text
                Text(
                  "$requesterName wants to join\nthe Blend",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 40),

                // Join Button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFE04DD6),
                    padding: EdgeInsets.symmetric(horizontal: 50, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(40),
                    ),
                  ),
                  onPressed: () {
                    _respondToJoinRequest(requesterId, true, requestId);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MagnifyingScreen(
                              matchPercentage: 70,
                              senderUsername: "Username",
                              currentUserEmail: " currentUserEmail"),
                        ));
                  },
                  child: Text(
                    "Join",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
                SizedBox(height: 20),

                // Reject Button
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.white, width: 2),
                    padding: EdgeInsets.symmetric(horizontal: 50, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(40),
                    ),
                  ),
                  onPressed: () {
                    _respondToJoinRequest(requesterId, false, requestId);
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    "Reject",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Respond to the join request by updating its status.
  Future<void> _respondToJoinRequest(
      String requesterId, bool accepted, String requestId) async {
    if (_currentUser == null) return;

    // Mark this request as processed
    _processedRequestIds.add(requestId);

    String acceptorId = _currentUser!.uid;
    String acceptorName =
        _currentUser!.displayName ?? "User-${acceptorId.substring(0, 5)}";
    String requesterName =
        _currentUser!.displayName ?? "User-${requesterId.substring(0, 5)}";

    // Update the document with the response
    await _firestore.collection('join_requests').doc(_currentUser!.uid).update({
      'status': accepted ? 'accepted' : 'rejected',
      'responseTimestamp': FieldValue.serverTimestamp(),
      'acceptorId': acceptorId,
      'acceptorName': accepted ? acceptorName : null,
    });

    if (accepted) {
      _showSnackBar("You accepted $requesterName's request.");
      // No navigation here - the requester will navigate when they see the response
    } else {
      _showSnackBar("You declined the request.");
      // Clean up rejected requests
      await _firestore
          .collection('join_requests')
          .doc(_currentUser!.uid)
          .delete();
    }
  }

  void _listenForJoinRequestResponse() {
    if (_currentUser == null) return;

    // Listen for responses to requests WHERE I AM THE REQUESTER
    _firestore
        .collection('join_requests')
        .where('requesterId', isEqualTo: _currentUser!.uid)
        .where('status', isEqualTo: 'accepted')
        .snapshots()
        .listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        for (var doc in snapshot.docs) {
          Map<String, dynamic> data = doc.data();
          String requestId = data['requestId'] ?? '';

          // Only process if this is a new request (not one we've already handled)
          if (!_processedRequestIds.contains(requestId)) {
            // Mark this request as processed
            _processedRequestIds.add(requestId);

            String acceptorName = data['acceptorName'] ?? 'Unknown';

            // Navigate to join blend screen because my request was accepted
            _navigateToJoinBlendScreen(acceptorName);

            // Clean up the request document after it's been processed
            doc.reference.delete();
          }
        }
      }
    });
  }

  void _navigateToJoinBlendScreen(String acceptorName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => JoinBlendScreen(username: acceptorName),
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _joinRequestSubscription?.cancel();
    _updatePresence(false);
    super.dispose();
  }

  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Center(child: AnimatedRippleEffect()),
          const SizedBox(height: 20),
          const Text(
            "Loading....",
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 300,
            height: 150,
            child: _nearbyUsers.isEmpty
                ? const Center(
                    child: Text("No nearby users found.",
                        style: TextStyle(color: Colors.black54)))
                : ListView.builder(
                    itemCount: _nearbyUsers.length,
                    itemBuilder: (context, index) {
                      final user = _nearbyUsers[index];
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(user.username,
                            style: TextStyle(color: Colors.black)),
                        subtitle: Text(
                            "Distance: ${user.distance.toStringAsFixed(1)} m",
                            style: TextStyle(color: Colors.black54)),
                        onTap: () => _sendJoinRequest(user.id, user.username),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 30),
          Row(
            children: const [
              Expanded(child: Divider(thickness: 1, indent: 40, endIndent: 10)),
              Text(
                "or",
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black),
              ),
              Expanded(child: Divider(thickness: 1, indent: 10, endIndent: 40)),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "Invite Friends Through Link Sharing",
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
                side: const BorderSide(color: Colors.purple),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BlendScreen(),
                ),
              );
            },
            child: const Text(
              "Share Link",
              style: TextStyle(color: Colors.purple, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class NearbyUser {
  final String id;
  final String username;
  final double distance;
  final GeoPoint location;

  NearbyUser({
    required this.id,
    required this.username,
    required this.distance,
    required this.location,
  });
}
