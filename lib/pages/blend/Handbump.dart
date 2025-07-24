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
  bool _isLocationSavedInDb = false;

  // Radius in meters (50 meters for this example).
  final double _radiusMeters = 50;

  List<NearbyUser> _nearbyUsers = [];
  StreamSubscription? _locationSubscription;
  Timer? _pollingTimer;
  Timer? _nearbyUsersTimer;

  // Set to track processed request IDs to avoid processing the same request multiple times
  final Set<String> _processedRequestIds = {};

  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _initializePage();
  }

  Future<void> _initializePage() async {
    _auth = FirebaseAuth.instance;
    _currentUser = _auth.currentUser;

    if (_currentUser == null) {
      _showSnackBar('User not authenticated.');
      return;
    }

    print('[BLEND][DEBUG] Initializing page for user: ${_currentUser!.uid}');

    await _clearExistingJoinRequests();
    await _requestLocationPermission();
    await _getCurrentLocation();
    
    // Start location tracking
    _startLocationTracking();
    
    // Start polling for nearby users every 5 seconds
    _startNearbyUsersPolling();
    
    // Start polling for join requests every 3 seconds
    _startPollingForJoinRequests();
  }

  void _startLocationTracking() {
    _locationSubscription = _location.onLocationChanged.listen((LocationData newLocation) {
      print('[BLEND][DEBUG] Location changed: ${newLocation.latitude}, ${newLocation.longitude}');
      setState(() {
        _currentLocation = newLocation;
      });
      _updateLocationInDb();
    });
  }

  void _startNearbyUsersPolling() {
    // Query immediately
    _queryNearbyLocations();
    
    // Then query every 5 seconds for real-time updates
    _nearbyUsersTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      print('[BLEND][DEBUG] 🔄 5-second polling for nearby users...');
      _queryNearbyLocations();
    });
  }

  Future<void> _clearExistingJoinRequests() async {
    if (_currentUser == null) return;
    try {
      print('[BLEND][DEBUG] Clearing existing join requests for user: ${_currentUser!.uid}');
      
      // Find all requests for this user
      final requests = await _cosmosService.find('join_requests');
      
      int clearedCount = 0;
      for (var req in requests) {
        if (req['requesterId'] == _currentUser!.uid || req['targetUserId'] == _currentUser!.uid) {
          final requestId = req['id'];
          if (requestId != null) {
            try {
              await _cosmosService.deleteOne('join_requests', requestId.toString());
              clearedCount++;
            } catch (e) {
              print('[BLEND][ERROR] Error deleting request ${requestId}: $e');
            }
          }
        }
      }
      
      print('[BLEND][DEBUG] Cleared $clearedCount existing join requests');
    } catch (e) {
      print('[BLEND][ERROR] Error clearing existing join requests: $e');
    }
  }

  Future<void> _requestLocationPermission() async {
    var status = await perm.Permission.location.status;
    if (!status.isGranted) {
      status = await perm.Permission.location.request();
      if (!status.isGranted) {
        _showSnackBar("Location permission denied.");
        return;
      }
    }
    print('[BLEND][DEBUG] ✅ Location permission granted');
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
    });
    
    try {
      print('[BLEND][DEBUG] Getting current location...');
      _currentLocation = await _location.getLocation();
      print('[BLEND][DEBUG] ✅ Location obtained: ${_currentLocation!.latitude}, ${_currentLocation!.longitude}');
      
      await _updateLocationInDb();
      
    } catch (e) {
      print('[BLEND][ERROR] Failed to get location: $e');
      _showSnackBar("Failed to get location: $e");
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

Future<void> _updateLocationInDb() async {
  if (_currentUser == null || _currentLocation == null) {
    print('[BLEND][ERROR] Cannot update location - user or location is null');
    return;
  }
  
  try {
    String username = _currentUser!.displayName ?? "User-${_currentUser!.uid.substring(0, 5)}";
    
    final locationData = {
      'id': _currentUser!.uid, // This will be used as the document ID and partition key
      'location': {
        'latitude': _currentLocation!.latitude,
        'longitude': _currentLocation!.longitude,
      },
      'lastUpdated': DateTime.now().toIso8601String(),
      'inLocationPage': true,
      'username': username,
      'userId': _currentUser!.uid, // Keep this for backwards compatibility
      'email': _currentUser!.email ?? '',
    };

    print('[BLEND][DEBUG] 💾 Saving to "location" collection: ${locationData.toString()}');

    // Check if document exists first
    try {
      final existingDoc = await _cosmosService.findOne('location', _currentUser!.uid);
      
      if (existingDoc == null || existingDoc.containsKey('code')) {
        // Document doesn't exist or has error, insert new one
        print('[BLEND][DEBUG] 📝 Inserting new location document');
        
        // Ensure partition key header is set correctly for insert
        final insertHeaders = <String, String>{
          'x-ms-documentdb-partitionkey': '["${_currentUser!.uid}"]'
        };
        
        final result = await _cosmosService.insertOne('location', locationData, extraHeaders: insertHeaders);
        print('[BLEND][DEBUG] ✅ Location inserted successfully: $result');
        
        setState(() {
          _isLocationSavedInDb = true;
        });
      } else {
        // Document exists, update it
        print('[BLEND][DEBUG] 🔄 Updating existing location document');
        
        // Ensure partition key header is set correctly for update
        final updateHeaders = <String, String>{
          'x-ms-documentdb-partitionkey': '["${_currentUser!.uid}"]'
        };
        
        await _cosmosService.updateOne('location', _currentUser!.uid, {
          'location': {
            'latitude': _currentLocation!.latitude,
            'longitude': _currentLocation!.longitude,
          },
          'lastUpdated': DateTime.now().toIso8601String(),
          'inLocationPage': true,
          'username': username,
        }, extraHeaders: updateHeaders);
        
        print('[BLEND][DEBUG] ✅ Location updated successfully');
        
        setState(() {
          _isLocationSavedInDb = true;
        });
      }
      
    } catch (findError) {
      print('[BLEND][DEBUG] 📝 Document not found, inserting new one. Error: $findError');
      
      // If findOne fails, try to insert
      final insertHeaders = <String, String>{
        'x-ms-documentdb-partitionkey': '["${_currentUser!.uid}"]'
      };
      
      final result = await _cosmosService.insertOne('location', locationData, extraHeaders: insertHeaders);
      print('[BLEND][DEBUG] ✅ Location inserted successfully after find error: $result');
      
      setState(() {
        _isLocationSavedInDb = true;
      });
    }
    
  } catch (e) {
    print('[BLEND][ERROR] ❌ Error saving to "location" collection: $e');
    _showSnackBar("Error saving location: $e");
    setState(() {
      _isLocationSavedInDb = false;
    });
  }
}


  Future<void> _queryNearbyLocations() async {
    if (_currentLocation == null || _currentUser == null) {
      print('[BLEND][DEBUG] Cannot query nearby - current location or user is null');
      return;
    }
    
    try {
      print('[BLEND][DEBUG] 🔍 Querying "location" collection for nearby users...');
      
      // Get all users from "location" collection
      final users = await _cosmosService.find('location');
      print('[BLEND][DEBUG] 📊 Found ${users.length} total location records in "location" collection');
      
      List<NearbyUser> nearby = [];
      int activeUsersCount = 0;
      
      for (var user in users) {
        final userId = user['id'] ?? user['userId'];
        
        // Skip current user
        if (userId == _currentUser!.uid) {
          print('[BLEND][DEBUG] ⏭️ Skipping current user: $userId');
          continue;
        }
        
        // Only include users currently in location page
        if (user['inLocationPage'] != true) {
          print('[BLEND][DEBUG] 👤 User $userId not in location page');
          continue;
        }
        
        activeUsersCount++;
        
        // Check if location data exists
        if (user['location'] != null) {
          final loc = user['location'];
          double distance = _calculateDistance(
            _currentLocation!.latitude!,
            _currentLocation!.longitude!,
            loc['latitude'],
            loc['longitude'],
          );
          
          print('[BLEND][DEBUG] 📏 User ${user['username']} distance: ${distance.toStringAsFixed(1)}m');
          
          if (distance <= _radiusMeters) {
            nearby.add(NearbyUser(
              id: userId,
              username: user['username'] ?? 'Unknown',
              distance: distance,
              location: loc,
            ));
            print('[BLEND][DEBUG] ✅ Added nearby user: ${user['username']} (${distance.toStringAsFixed(1)}m)');
          }
        }
      }
      
      nearby.sort((a, b) => a.distance.compareTo(b.distance));
      
      print('[BLEND][DEBUG] 🎯 Active users in location page: $activeUsersCount');
      print('[BLEND][DEBUG] 📍 Found ${nearby.length} nearby users within ${_radiusMeters}m');
      
      setState(() {
        _nearbyUsers = nearby;
      });
      
    } catch (e) {
      print('[BLEND][ERROR] ❌ Error querying nearby locations from "location" collection: $e');
    }
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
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

  Future<void> _sendJoinRequest(String targetUserId, String targetUsername) async {
    if (_currentUser == null) return;
    
    try {
      String requesterId = _currentUser!.uid;
      String requesterName = _currentUser!.displayName ?? "User-${requesterId.substring(0, 5)}";
      String requestId = DateTime.now().millisecondsSinceEpoch.toString();
      
      final requestData = {
        'id': requestId, // Use timestamp as document ID
        'targetUserId': targetUserId,
        'requesterId': requesterId,
        'requesterName': requesterName,
        'targetUsername': targetUsername,
        'timestamp': DateTime.now().toIso8601String(),
        'status': 'pending',
        'requestId': requestId,
      };

      print('[BLEND][DEBUG] 📤 Sending join request: ${requestData.toString()}');

      await _cosmosService.insertOne('join_requests', requestData);
      
      print('[BLEND][DEBUG] ✅ Join request sent successfully');
      _showSnackBar("Join request sent to $targetUsername");
    } catch (e) {
      print('[BLEND][ERROR] ❌ Error sending join request: $e');
      _showSnackBar("Error sending request: $e");
    }
  }

  void _startPollingForJoinRequests() {
    _pollingTimer = Timer.periodic(Duration(seconds: 3), (timer) {
      _checkForJoinRequests();
    });
  }

  void _checkForJoinRequests() async {
    if (_currentUser == null) return;
    
    try {
      // Check for requests where current user is the target
      final requests = await _cosmosService.find('join_requests');
      
      for (var request in requests) {
        if (request['targetUserId'] == _currentUser!.uid && 
            request['status'] == 'pending' &&
            !_processedRequestIds.contains(request['requestId'])) {
          
          print('[BLEND][DEBUG] 📨 Found pending join request: ${request.toString()}');
          
          _processedRequestIds.add(request['requestId']);
          _showJoinRequestDialog(
            request['requesterId'],
            request['requesterName'],
            request['requestId'],
          );
        }
      }
    } catch (e) {
      print('[BLEND][ERROR] ❌ Error checking for join requests: $e');
    }
  }

  void _showJoinRequestDialog(String requesterId, String requesterName, String requestId) {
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
                            requesterName.isNotEmpty ? requesterName[0].toUpperCase() : "U",
                            style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Color(0xFFF5B73E),
                        child: Text(
                          _currentUser?.displayName?.isNotEmpty == true 
                              ? _currentUser!.displayName![0].toUpperCase() 
                              : "M",
                          style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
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
                    Navigator.of(context).pop();
                    _respondToJoinRequest(requesterId, true, requestId);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MagnifyingScreen(
                          matchPercentage: 70,
                          senderUsername: requesterName,
                          currentUserEmail: _currentUser?.email ?? "unknown@email.com",
                        ),
                      ),
                    );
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
                    Navigator.of(context).pop();
                    _respondToJoinRequest(requesterId, false, requestId);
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

  Future<void> _respondToJoinRequest(String requesterId, bool accepted, String requestId) async {
    if (_currentUser == null) return;
    
    try {
      String acceptorId = _currentUser!.uid;
      String acceptorName = _currentUser!.displayName ?? "User-${acceptorId.substring(0, 5)}";
      
      print('[BLEND][DEBUG] 📝 Responding to join request: $requestId, accepted: $accepted');

      // Update the join request
      await _cosmosService.updateOne('join_requests', requestId, {
        'status': accepted ? 'accepted' : 'rejected',
        'responseTimestamp': DateTime.now().toIso8601String(),
        'acceptorId': acceptorId,
        'acceptorName': accepted ? acceptorName : null,
      });

      if (accepted) {
        _showSnackBar("You accepted the blend request!");
      } else {
        _showSnackBar("You declined the request.");
        // Clean up rejected request after a delay
        Future.delayed(Duration(seconds: 5), () {
          _cosmosService.deleteOne('join_requests', requestId).catchError((e) {
            print('[BLEND][ERROR] Error deleting rejected request: $e');
          });
        });
      }
      
      print('[BLEND][DEBUG] ✅ Join request response sent successfully');
    } catch (e) {
      print('[BLEND][ERROR] ❌ Error responding to join request: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: 3),
      ),
    );
  }

@override
void dispose() {
  _locationSubscription?.cancel();
  _pollingTimer?.cancel();
  _nearbyUsersTimer?.cancel();
  
  // Update presence to false when leaving page
  if (_currentUser != null) {
    final disposeHeaders = <String, String>{
      'x-ms-documentdb-partitionkey': '["${_currentUser!.uid}"]'
    };
    
    _cosmosService.updateOne('location', _currentUser!.uid, {
      'inLocationPage': false,
      'lastUpdated': DateTime.now().toIso8601String(),
    }, extraHeaders: disposeHeaders).catchError((e) {
      print('[BLEND][ERROR] Error updating presence on dispose: $e');
    });
  }
  
  super.dispose();
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Center(child: AnimatedRippleEffect()),
          const SizedBox(height: 20),
          Column(
            children: [
              Text(
                _isLoadingLocation ? "Getting your location..." : "Searching for nearby users...",
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
              ),
              SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isLocationSavedInDb ? Icons.cloud_done : Icons.cloud_off,
                    color: _isLocationSavedInDb ? Colors.green : Colors.red,
                    size: 16,
                  ),
                  SizedBox(width: 4),
                  Text(
                    _isLocationSavedInDb ? "Location saved to DB" : "Location not saved",
                    style: TextStyle(
                      fontSize: 12,
                      color: _isLocationSavedInDb ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 300,
            height: 150,
            child: _nearbyUsers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.location_searching, 
                             color: Colors.black54, size: 32),
                        SizedBox(height: 8),
                        Text("No nearby users found.",
                            style: TextStyle(color: Colors.black54)),
                        Text("Scanning every 5 seconds...",
                            style: TextStyle(color: Colors.black38, fontSize: 12)),
                      ],
                    ))
                : ListView.builder(
                    itemCount: _nearbyUsers.length,
                    itemBuilder: (context, index) {
                      final user = _nearbyUsers[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(0xFFE04DD6),
                          child: Text(
                            user.username.isNotEmpty 
                                ? user.username[0].toUpperCase() 
                                : "U",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(user.username,
                            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w500)),
                        subtitle: Text(
                            "Distance: ${user.distance.toStringAsFixed(1)} m",
                            style: TextStyle(color: Colors.black54)),
                        onTap: () => _sendJoinRequest(user.id, user.username),
                        trailing: Icon(Icons.music_note, color: Color(0xFFE04DD6)),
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
