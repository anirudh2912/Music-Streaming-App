import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/artist_details.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class SuperfanOrderConfirmationScreen extends StatefulWidget {
  final String artistId;
  final String artistName;
  final String artistImage;
  final Map<String, dynamic> artistData;

  const SuperfanOrderConfirmationScreen({
    super.key,
    required this.artistId,
    required this.artistName,
    required this.artistImage,
    required this.artistData,
  });

  @override
  State<SuperfanOrderConfirmationScreen> createState() =>
      _SuperfanOrderConfirmationScreenState();
}

class _SuperfanOrderConfirmationScreenState
    extends State<SuperfanOrderConfirmationScreen>
    with SingleTickerProviderStateMixin {
  bool _showCongrats = false;
  bool _isProcessing = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 600), () {
      setState(() {
        _showCongrats = true;
      });
    });
  }

Future<void> _saveSuperFanRelationship() async {
  setState(() {
    _isProcessing = true;
  });

  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }

    print('[SUPERFAN][DEBUG] Saving superfan relationship for user: ${user.uid}');
    
    final artistId = widget.artistData['id'] ?? widget.artistData['username'] ?? widget.artistId;
    final artistUsername = widget.artistData['username'] ?? '';
    
    // Add partition key header for the user's document
    final headers = <String, String>{
      'x-ms-documentdb-partitionkey': '["${user.uid}"]'
    };
    
    // Try to get existing superfan document
    Map<String, dynamic>? existingDoc;
    try {
      existingDoc = await _cosmosService.findOne('superfans', user.uid, extraHeaders: headers);
      print('[SUPERFAN][DEBUG] Document found: ${existingDoc != null}');
    } catch (e) {
      print('[SUPERFAN][DEBUG] Document not found (expected for new users): $e');
      existingDoc = null;
    }
    
    if (existingDoc != null && !existingDoc.containsKey('error') && !existingDoc.containsKey('code')) {
      // EXISTING USER - UPDATE DOCUMENT
      print('[SUPERFAN][DEBUG] 🔄 UPDATING existing superfan document for user: ${user.uid}');
      
      final currentArtistIds = List<String>.from(existingDoc['artistIds'] ?? []);
      final currentArtistDetails = Map<String, dynamic>.from(existingDoc['artistDetails'] ?? {});
      
      // Add artist if not already present
      if (!currentArtistIds.contains(artistId)) {
        currentArtistIds.add(artistId);
        currentArtistDetails[artistId] = {
          'artistId': artistId?.toString() ?? '',
          'artistUsername': artistUsername?.toString() ?? '',
          'artistName': widget.artistName?.toString() ?? '',
          'artistImage': widget.artistImage?.toString() ?? '',
          'joinedAt': DateTime.now().toUtc().toIso8601String(),
          'subscriptionType': 'premium',
          'isActive': true,
        };
        
        // Create clean update data without any system fields
        final updateData = <String, dynamic>{
          'artistIds': currentArtistIds,
          'artistDetails': currentArtistDetails,
          'lastUpdated': DateTime.now().toUtc().toIso8601String(),
        };
        
        // Remove any potential error fields
        updateData.removeWhere((key, value) => 
          key.startsWith('_') || 
          key == 'error' || 
          key == 'code' || 
          key == 'message' ||
          value == null
        );
        
        await _cosmosService.updateOne('superfans', user.uid, updateData, extraHeaders: headers);
        
        print('[SUPERFAN][DEBUG] ✅ Successfully UPDATED existing document - added artist: $artistId');
      } else {
        print('[SUPERFAN][DEBUG] ⚠️ User is already a superfan of artist: $artistId');
      }
    } else {
      // NEW USER - CREATE NEW DOCUMENT
      print('[SUPERFAN][DEBUG] 🆕 CREATING new superfan document for first-time user: ${user.uid}');
      
      // Clean document structure without any system or error fields
      final superfanData = <String, dynamic>{
        'id': user.uid.toString(),
        'userId': user.uid.toString(),
        'userEmail': (user.email ?? '').toString(),
        'userName': (user.displayName ?? 'Anonymous').toString(),
        'artistIds': [artistId?.toString() ?? ''],
        'artistDetails': <String, dynamic>{
          (artistId?.toString() ?? ''): <String, dynamic>{
            'artistId': artistId?.toString() ?? '',
            'artistUsername': artistUsername?.toString() ?? '',
            'artistName': widget.artistName?.toString() ?? '',
            'artistImage': widget.artistImage?.toString() ?? '',
            'joinedAt': DateTime.now().toUtc().toIso8601String(),
            'subscriptionType': 'premium',
            'isActive': true,
          }
        },
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'lastUpdated': DateTime.now().toUtc().toIso8601String(),
      };

      // Remove any null or empty values and system fields
      superfanData.removeWhere((key, value) => 
        value == null || 
        value == '' ||
        key.startsWith('_') ||
        key == 'error' ||
        key == 'code' ||
        key == 'message'
      );
      
      await _cosmosService.insertOne('superfans', superfanData, extraHeaders: headers);
      
      print('[SUPERFAN][DEBUG] ✅ Successfully CREATED new document for first-time superfan');
    }

    // CRITICAL FIX: Also update the user document in the users collection
    print('[SUPERFAN][DEBUG] 🔧 UPDATING user document in users collection');
    try {
      // Get current user document
      final userDoc = await _cosmosService.findOne('users', user.uid, extraHeaders: headers);
      
      if (userDoc != null && !userDoc.containsKey('error') && !userDoc.containsKey('code')) {
        // Get current superfans array from user document
        final currentSuperfans = List<String>.from(userDoc['superfans'] ?? []);
        
        // Add artist name if not already present
        if (!currentSuperfans.contains(widget.artistName)) {
          currentSuperfans.add(widget.artistName);
          
          // Update user document with new superfans array
          final userUpdateData = <String, dynamic>{
            'superfans': currentSuperfans,
            'lastUpdated': DateTime.now().toUtc().toIso8601String(),
          };
          
          await _cosmosService.updateOne('users', user.uid, userUpdateData, extraHeaders: headers);
          print('[SUPERFAN][DEBUG] ✅ Successfully updated user document with superfan status');
        } else {
          print('[SUPERFAN][DEBUG] ⚠️ User already has superfan status for artist: ${widget.artistName}');
        }
      } else {
        print('[SUPERFAN][DEBUG] ⚠️ User document not found or contains errors, creating new user document');
        
        // Create new user document with superfan status
        final newUserData = <String, dynamic>{
          'id': user.uid.toString(),
          'uid': user.uid.toString(),
          'email': user.email ?? '',
          'name': user.displayName ?? '',
          'username': user.displayName ?? 'Anonymous',
          'superfans': [widget.artistName],
          'coins': 0,
          'exclusive_coins': 0,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
          'lastUpdated': DateTime.now().toUtc().toIso8601String(),
        };
        
        await _cosmosService.insertOne('users', newUserData, extraHeaders: headers);
        print('[SUPERFAN][DEBUG] ✅ Successfully created new user document with superfan status');
      }
    } catch (e) {
      print('[SUPERFAN][ERROR] Error updating user document: $e');
      // Don't throw here, as the superfan document was already created successfully
    }

    print('[SUPERFAN][DEBUG] ✅ Superfan relationship saved successfully');

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => ArtistDetails(
            artistName: widget.artistName,
            artistImage: widget.artistImage,
            artistData: widget.artistData,
          ),
        ),
        (route) => false,
      );
      
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎉 Welcome to ${widget.artistName}\'s superfan community!'),
              backgroundColor: Colors.purple,
              duration: Duration(seconds: 3),
            ),
          );
        }
      });
    }
  } catch (e) {
    print('[SUPERFAN][ERROR] Error saving SuperFan relationship: $e');
    print('[SUPERFAN][ERROR] Full error details: ${e.toString()}');
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error becoming superfan: Please try again'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 4),
        ),
      );
      
      setState(() {
        _isProcessing = false;
      });
      return;
    }
  } finally {
    if (mounted) {
      setState(() {
        _isProcessing = false;
      });
    }
  }
}

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.08),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),
                Container(
                  width: screenWidth * 0.25,
                  height: screenWidth * 0.25,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.green.shade100,
                  ),
                  child: Center(
                    child: Container(
                      width: screenWidth * 0.18,
                      height: screenWidth * 0.18,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.green,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.check,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.04),
                const Text(
                  'Congratulations!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: screenHeight * 0.03),
                const Text(
                  'Payment Confirmed',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: screenHeight * 0.02),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 800),
                  opacity: _showCongrats ? 1.0 : 0.0,
                  child: Text(
                    'Congratulations on becoming a Super Fan of ${widget.artistName}!',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const Spacer(flex: 3),
                SizedBox(
                  width: screenWidth * 0.5,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _saveSuperFanRelationship,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Done',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.05),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
