import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:location/location.dart';
import 'package:permission_handler/permission_handler.dart' as perm;
import 'package:websonix/components/nearby_Search.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:websonix/pages/blend/magnifying_screen.dart';
import 'package:websonix/pages/blend/blend_screen.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class LocationUpdatePage extends StatefulWidget {
  const LocationUpdatePage({Key? key}) : super(key: key);

  @override
  _LocationUpdatePageState createState() => _LocationUpdatePageState();
}

class _LocationUpdatePageState extends State<LocationUpdatePage> {
  late FirebaseAuth _auth;
  User? _currentUser;

  final Location _location = Location();
  LocationData? _currentLocation;
  bool _isLoadingLocation = false;

  // Radius in meters (50 meters for this example).
  final double _radiusMeters = 50;

  List<NearbyUser> _nearbyUsers = [];
  StreamSubscription? _locationSubscription;
  StreamSubscription? _joinRequestSubscription;

  // Set to track processed request IDs to avoid processing the same request multiple times
  final Set<String> _processedRequestIds = {};

  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _initializePage();
    _listenForJoinRequestResponse();
  }

  Future<void> _initializePage() async {
    _auth = FirebaseAuth.instance;
    _currentUser = _auth.currentUser;

    if (_currentUser == null) {
      _showSnackBar('User not authenticated.');
      return;
    }

    await _clearExistingJoinRequests();
    await _updatePresence(true);
    await _requestLocationPermission();
    await _getCurrentLocation();
    _location.onLocationChanged.listen((LocationData newLocation) {
      setState(() {
        _currentLocation = newLocation;
      });
      _updateLocationInDb();
      _queryNearbyLocations();
    });
    _queryNearbyLocations();
    _listenForJoinRequests();
  }

  Future<void> _clearExistingJoinRequests() async {
    if (_currentUser == null) return;
    try {
      final requests = await _cosmosService
          .find('join_requests', {'requesterId': _currentUser!.uid});
      for (var req in requests) {
        await _cosmosService
            .updateOne('join_requests', req['_id'], {'delete': true});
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
      await _updateLocationInDb();
    } catch (e) {
      _showSnackBar("Failed to get location: $e");
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  Future<void> _updateLocationInDb() async {
    if (_currentUser == null || _currentLocation == null) return;
    String username = _currentUser!.displayName ??
        "User- ${_currentUser!.uid.substring(0, 5)}";
    await _cosmosService.updateOne(
      'location',
      _currentUser!.uid,
      {
        r'$set': {
          'location': {
            'latitude': _currentLocation!.latitude,
            'longitude': _currentLocation!.longitude,
          },
          'lastUpdated': DateTime.now().toIso8601String(),
          'inLocationPage': true,
          'username': username,
        }
      },
    );
  }

  Future<void> _updatePresence(bool inPage) async {
    if (_currentUser == null) return;
    await _cosmosService.updateOne(
      'location',
      _currentUser!.uid,
      {
        r'$set': {'inLocationPage': inPage}
      },
    );
  }

  void _queryNearbyLocations() async {
    if (_currentLocation == null || _currentUser == null) return;
    final users =
        await _cosmosService.find('location', {'inLocationPage': true});
    List<NearbyUser> nearby = [];
    for (var user in users) {
      if (user['_id'] == _currentUser!.uid) continue;
      if (user['location'] != null) {
        final loc = user['location'];
        double distance = _calculateDistance(
          _currentLocation!.latitude!,
          _currentLocation!.longitude!,
          loc['latitude'],
          loc['longitude'],
        );
        if (distance <= _radiusMeters) {
          nearby.add(NearbyUser(
            id: user['_id'],
            username: user['username'] ?? 'Unknown',
            distance: distance,
            location: loc,
          ));
        }
      }
    }
    nearby.sort((a, b) => a.distance.compareTo(b.distance));
    setState(() {
      _nearbyUsers = nearby;
    });
  }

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

  Future<void> _sendJoinRequest(
      String targetUserId, String targetUsername) async {
    if (_currentUser == null) return;
    String requesterId = _currentUser!.uid;
    String requesterName =
        _currentUser!.displayName ?? "User- ${requesterId.substring(0, 5)}";
    String requestId = DateTime.now().millisecondsSinceEpoch.toString();
    await _cosmosService.updateOne(
      'join_requests',
      targetUserId,
      {
        r'$set': {
          'requesterId': requesterId,
          'requesterName': requesterName,
          'timestamp': DateTime.now().toIso8601String(),
          'status': 'pending',
          'requestId': requestId,
        }
      },
    );
    _showSnackBar("Join request sent to $targetUsername");
  }

  void _listenForJoinRequests() async {
    if (_currentUser == null) return;
    // Real-time listeners are not supported in CosmosRestService. Implement polling or another mechanism if needed.
  }

  void _showJoinRequestDialog(
      String requesterId, String requesterName, String requestId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Color(0xFF0B0620),
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 200,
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

  Future<void> _respondToJoinRequest(
      String requesterId, bool accepted, String requestId) async {
    if (_currentUser == null) return;
    _processedRequestIds.add(requestId);
    String acceptorId = _currentUser!.uid;
    String acceptorName =
        _currentUser!.displayName ?? "User- ${acceptorId.substring(0, 5)}";
    String requesterName =
        _currentUser!.displayName ?? "User- ${requesterId.substring(0, 5)}";
    await _cosmosService.updateOne(
      'join_requests',
      _currentUser!.uid,
      {
        r'$set': {
          'status': accepted ? 'accepted' : 'rejected',
          'responseTimestamp': DateTime.now().toIso8601String(),
          'acceptorId': acceptorId,
          'acceptorName': accepted ? acceptorName : null,
        }
      },
    );
    if (accepted) {
      _showSnackBar("You accepted $requesterName's request.");
    } else {
      _showSnackBar("You declined the request.");
      await _cosmosService.updateOne(
        'join_requests',
        _currentUser!.uid,
        {'delete': true},
      );
    }
  }

  void _listenForJoinRequestResponse() async {
    if (_currentUser == null) return;
    // Real-time listeners are not supported in CosmosRestService. Implement polling or another mechanism if needed.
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
                            "Distance:  ${user.distance.toStringAsFixed(1)} m",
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
  final Map<String, dynamic> location;

  NearbyUser({
    required this.id,
    required this.username,
    required this.distance,
    required this.location,
  });
}
