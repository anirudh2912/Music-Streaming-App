import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/pages/artist_details.dart';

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
  State<SuperfanOrderConfirmationScreen> createState() => _SuperfanOrderConfirmationScreenState();
}

class _SuperfanOrderConfirmationScreenState extends State<SuperfanOrderConfirmationScreen> with SingleTickerProviderStateMixin {
  bool _showCongrats = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Delay the appearance for animation effect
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

      // Get current user document
      final userDoc = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final userSnapshot = await userDoc.get();

      if (userSnapshot.exists) {
        // Get existing superfans array or create new one
        List<String> superfans = List<String>.from(userSnapshot.data()?['superfans'] ?? []);
        
        // Add the artist if not already in the list
        if (!superfans.contains(widget.artistId)) {
          superfans.add(widget.artistId);
          
          // Update the user document
          await userDoc.update({
            'superfans': superfans,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }
      } else {
        // Create new user document with superfans array
        await userDoc.set({
          'superfans': [widget.artistId],
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }

      // Navigate to artist details page and show snackbar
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
        // Show snackbar after a short delay to ensure the page is built
        Future.delayed(const Duration(milliseconds: 500), () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Enjoy the superfans community'),
              backgroundColor: Colors.purple,
            ),
          );
        });
      }
    } catch (e) {
      print('Error saving SuperFan relationship: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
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

                // Check icon with nested circles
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

                // Congratulations Title
                const Text(
                  'Congratulations!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),

                SizedBox(height: screenHeight * 0.03),

                // Payment Confirmed
                const Text(
                  'Payment Confirmed',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),

                SizedBox(height: screenHeight * 0.02),

                // Animated Congratulations message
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

                // Done button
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
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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
