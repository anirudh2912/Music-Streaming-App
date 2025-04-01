import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:location/location.dart';
import 'package:permission_handler/permission_handler.dart' as perm;
import 'package:websonix/pages/blend/join_blend_screen.dart';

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
    String username =
        _currentUser!.displayName ?? "User-${_currentUser!.uid.substring(0, 5)}";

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
        cos(_degToRad(lat1)) * cos(_degToRad(lat2)) *
            sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _degToRad(double degrees) {
    return degrees * (pi / 180);
  }

  /// When a user taps on a nearby user's name, send a join request.
  Future<void> _sendJoinRequest(String targetUserId, String targetUsername) async {
    if (_currentUser == null) return;
    // Prepare join request data.
    String requesterId = _currentUser!.uid;
    String requesterName = _currentUser!.displayName ?? "User-${requesterId.substring(0, 5)}";

    // Write the join request into a dedicated collection "join_requests".
    // We use the target user's UID as the document id (for simplicity).
    await _firestore.collection('join_requests').doc(targetUserId).set({
      'requesterId': requesterId,
      'requesterName': requesterName,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'pending',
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
        if (data['status'] == 'pending') {
          String requesterId = data['requesterId'];
          String requesterName = data['requesterName'];
          _showJoinRequestDialog(requesterId, requesterName);
        }
      }
    });
  }

  /// Show a popup dialog on the target device asking to accept or decline the join request.
  void _showJoinRequestDialog(String requesterId, String requesterName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Join Request"),
          content: Text("$requesterName wants to join your blend."),
          actions: [
            TextButton(
              onPressed: () {
                _respondToJoinRequest(requesterId, false);
                Navigator.of(context).pop();
              },
              child: Text("Decline"),
            ),
            TextButton(
              onPressed: () {
                _respondToJoinRequest(requesterId, true);
                Navigator.of(context).pop();
                // Optionally, navigate to your blend screen after approval.
              },
              child: Text("Accept"),
            ),
          ],
        );
      },
    );
  }

  /// Respond to the join request by updating its status.
Future<void> _respondToJoinRequest(String requesterId, bool accepted) async {
  if (_currentUser == null) return;
  String acceptorName = _currentUser!.displayName ?? "User-${_currentUser!.uid.substring(0, 5)}";
  await _firestore.collection('join_requests').doc(requesterId).update({
    'status': accepted ? 'accepted' : 'rejected',
    'responseTimestamp': FieldValue.serverTimestamp(),
    'acceptorName': accepted ? acceptorName : null,
  });
  if (accepted) {
    _showSnackBar("You accepted $requesterId's request.");
    // Additional actions upon acceptance
  } else {
    _showSnackBar("You declined $requesterId's request.");
  }
}

void _listenForJoinRequestResponse() {
  if (_currentUser == null) return;

  _firestore.collection('join_requests').doc(_currentUser!.uid).snapshots().listen((snapshot) {
    if (snapshot.exists && snapshot.data() != null) {
      Map<String, dynamic> data = snapshot.data() as Map<String, dynamic>;
      if (data['status'] == 'accepted' && data['acceptorName'] != null) {
        String acceptorName = data['acceptorName'];
        _navigateToJoinBlendScreen(acceptorName);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Location & Nearby Users"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _queryNearbyLocations,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            child: _currentLocation == null
                ? _isLoadingLocation
                    ? const CircularProgressIndicator()
                    : const Text("Location not available")
                : Text(
                    "Your location: ${_currentLocation!.latitude!.toStringAsFixed(4)}, "
                    "${_currentLocation!.longitude!.toStringAsFixed(4)}",
                    style: const TextStyle(fontSize: 16),
                  ),
          ),
          const Divider(),
          Expanded(
            child: _nearbyUsers.isEmpty
                ? const Center(child: Text("No nearby users found."))
                : ListView.builder(
                    itemCount: _nearbyUsers.length,
                    itemBuilder: (context, index) {
                      final user = _nearbyUsers[index];
                      return ListTile(
                        leading:
                            const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(user.username),
                        subtitle: Text(
                            "Distance: ${user.distance.toStringAsFixed(1)} m"),
                        onTap: () {
                          // When tapping on a nearby user's name, send a join request.
                          _sendJoinRequest(user.id, user.username);
                        },
                      );
                    },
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
