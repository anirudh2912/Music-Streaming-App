// singer.dart
import 'package:flutter/material.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class SingerPage extends StatefulWidget {
  final String email;
  final String userId;

  const SingerPage({
    super.key,
    required this.email,
    required this.userId,
  });

  @override
  State<SingerPage> createState() => _SingerPageState();
}

class _SingerPageState extends State<SingerPage> with TickerProviderStateMixin {
  List<int> selectedArtists = [];
  bool isLoading = true;
  bool prefExists = false;
  Map<String, dynamic>? existingPrefsDoc;
  bool isSaving = false;
  late AnimationController _buttonAnimationController;
  late Animation<double> _buttonScaleAnimation;

  // Replace hardcoded artists list with dynamic data from Cosmos DB
  List<Map<String, dynamic>> artists = [];

  @override
  void initState() {
    super.initState();
    _buttonAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _buttonScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _buttonAnimationController,
      curve: Curves.easeInOut,
    ));
    _fetchArtistsAndPreferences();
  }

  @override
  void dispose() {
    _buttonAnimationController.dispose();
    super.dispose();
  }

  Future<void> _fetchArtistsAndPreferences() async {
    try {
      // First fetch artists from Cosmos DB
      await _fetchArtists();
      // Then fetch user preferences
      await _fetchPreferences();
    } catch (e) {
      print('[SINGER] Error in initialization: $e');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _fetchArtists() async {
    try {
      final cosmos = CosmosRestService();
      print('[ARTISTS] Fetching artists from Cosmos DB...');
      
      // Get all artists from the collection - pass null to get all documents
      final artistsData = await cosmos.find('artists');

      print('[ARTISTS] Found ${artistsData.length} artists');

      if (artistsData.isNotEmpty) {
        setState(() {
          artists = artistsData
              .where((artist) => 
                  artist['username'] != null || 
                  artist['stageName'] != null ||
                  artist['artistName'] != null) // Filter out documents without artist names
              .map((artist) => {
                'username': artist['username'] ?? artist['stageName'] ?? artist['artistName'] ?? 'Unknown Artist',
                'profilePicture': artist['profilePicture'] ?? '',
                'id': artist['id'] ?? '',
              }).toList();
        });
      } else {
        // Fallback to some default artists if none found
        setState(() {
          artists = [
            {'username': 'WebSoniX', 'profilePicture': '', 'id': 'default1'},
            {'username': 'Music Artist', 'profilePicture': '', 'id': 'default2'},
            {'username': 'Singer', 'profilePicture': '', 'id': 'default3'},
            {'username': 'Musician', 'profilePicture': '', 'id': 'default4'},
            {'username': 'Artist', 'profilePicture': '', 'id': 'default5'},
          ];
        });
      }
    } catch (e) {
      print('[ARTISTS] Error fetching artists: $e');
      // Fallback to default artists on error
      setState(() {
        artists = [
          {'username': 'WebSoniX', 'profilePicture': '', 'id': 'default1'},
          {'username': 'Music Artist', 'profilePicture': '', 'id': 'default2'},
          {'username': 'Singer', 'profilePicture': '', 'id': 'default3'},
          {'username': 'Musician', 'profilePicture': '', 'id': 'default4'},
          {'username': 'Artist', 'profilePicture': '', 'id': 'default5'},
        ];
      });
    }
  }

  Future<void> _fetchPreferences() async {
    try {
      final cosmos = CosmosRestService();
      final documentId = widget.userId;

      print('[PREFERENCES] Fetching preferences for id: $documentId');

      final prefsDoc = await cosmos.findOne(
        'preferences',
        documentId,
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$documentId"]'
        },
      );

      print('[PREFERENCES] Fetch result: $prefsDoc');

      // Document exists if we get a valid response without error codes
      if (prefsDoc != null &&
          !prefsDoc.containsKey('code') &&
          !prefsDoc.containsKey('message') &&
          prefsDoc.containsKey('id')) {
        prefExists = true;
        existingPrefsDoc = prefsDoc; // Store the entire document
        
        final List<dynamic>? saved = prefsDoc['selectedArtists'];
        if (saved != null) {
          // Map saved artist names to their indices in the new artists list
          selectedArtists = saved
              .map((name) => artists.indexWhere((artist) => artist['username'] == name))
              .where((i) => i >= 0)
              .cast<int>()
              .toList();
        }
        print('[PREFERENCES] Found existing preferences with ${selectedArtists.length} artists');
        print('[PREFERENCES] Existing document has genres: ${prefsDoc['selectedGenres']?.length ?? 0}');
      } else {
        prefExists = false;
        existingPrefsDoc = null;
        print('[PREFERENCES] No existing preferences - will create new document');
      }
    } catch (e, stackTrace) {
      print('[PREFERENCES] Error fetching preferences: $e');
      print('[PREFERENCES] Stack trace: $stackTrace');
      prefExists = false;
      existingPrefsDoc = null;
    }
  }

  Future<void> _saveSelectedArtists() async {
    if (selectedArtists.length < 5) {
      _showSnackBar(
        "Please select at least 5 artists",
        isError: true,
      );
      return;
    }

    setState(() => isSaving = true);
    _buttonAnimationController.forward();

    // Get artist usernames from the selected indices
    final names = selectedArtists.map((i) => artists[i]['username']).toList();
    final documentId = widget.userId;
    final now = DateTime.now().toIso8601String();

    try {
      final cosmos = CosmosRestService();

      print('[PREFERENCES] Saving preferences for id: $documentId');
      print('[PREFERENCES] prefExists: $prefExists');
      print('[PREFERENCES] Selected artists: $names');
      print('[PREFERENCES] Will use: ${prefExists ? "UPDATE" : "INSERT"}');

      if (prefExists && existingPrefsDoc != null) {
        // Document exists - UPDATE it (without $set operator)
        print('[PREFERENCES] UPDATING existing preferences');
        
        // Create updated document with preserved data
        final updateData = {
          'selectedArtists': names,
          'updatedAt': now,
          // Preserve existing fields
          'selectedGenres': existingPrefsDoc!['selectedGenres'] ?? [],
          'email': existingPrefsDoc!['email'] ?? widget.email,
          'userId': existingPrefsDoc!['userId'] ?? widget.userId,
          'createdAt': existingPrefsDoc!['createdAt'] ?? now,
        };
        
        await cosmos.updateOne(
          'preferences',
          documentId,
          updateData, // Direct field updates, no $set
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$documentId"]'
          },
        );
        print('[PREFERENCES] UPDATE completed successfully');
      } else {
        // Document doesn't exist - CREATE it with all necessary fields
        print('[PREFERENCES] INSERTING new preferences document');
        
        // Try to get any existing data one more time to be safe
        Map<String, dynamic>? fallbackDoc;
        try {
          fallbackDoc = await cosmos.findOne(
            'preferences',
            documentId,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$documentId"]'}
          );
          print('[PREFERENCES] Fallback check found: ${fallbackDoc != null}');
        } catch (e) {
          print('[PREFERENCES] Fallback check failed (expected): $e');
        }
        
        final newDocument = {
          'id': documentId,
          'userId': widget.userId,
          'email': widget.email,
          'selectedArtists': names,
          'selectedGenres': fallbackDoc?['selectedGenres'] ?? 
                           existingPrefsDoc?['selectedGenres'] ?? 
                           [], // Preserve existing genres from any source
          'createdAt': now,
          'updatedAt': now,
        };
        
        print('[PREFERENCES] Creating document with data: $newDocument');
        
        await cosmos.insertOne(
          'preferences',
          newDocument,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$documentId"]'
          },
        );
        print('[PREFERENCES] INSERT completed successfully');
      }

      // Show success message
      _showSnackBar(
        prefExists ? 'Artist preferences updated!' : 'Artist preferences saved!',
        isError: false,
      );

      // Navigate to homepage after a brief delay
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const TabsScreen()),
        );
      }

    } catch (e, stackTrace) {
      print('[PREFERENCES] Save operation failed: $e');
      print('[PREFERENCES] Stack trace: $stackTrace');
      
      _showSnackBar(
        "Failed to save preferences. Please try again.",
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
        _buttonAnimationController.reverse();
      }
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError 
            ? const Color(0xFFD32F2F)
            : const Color(0xFF388E3C),
        duration: Duration(seconds: isError ? 3 : 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF1E102A),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  color: const Color(0xFFE817BB),
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Loading artists and preferences...',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (artists.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF1E102A),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                color: Colors.white.withOpacity(0.6),
                size: 64,
              ),
              const SizedBox(height: 24),
              Text(
                'No artists found',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Please check your connection and try again',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100),
              Color(0xFF000000),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header Section
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      "Choose your Favorite Artists",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Status indicator
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: prefExists 
                            ? const Color(0xFF1976D2).withOpacity(0.2) 
                            : const Color(0xFF388E3C).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: prefExists 
                              ? const Color(0xFF1976D2).withOpacity(0.5)
                              : const Color(0xFF388E3C).withOpacity(0.5),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            prefExists ? Icons.edit : Icons.add_circle,
                            color: prefExists ? const Color(0xFF1976D2) : const Color(0xFF388E3C),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            prefExists ? 'Updating preferences' : 'Setting up preferences',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Selection counter
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: selectedArtists.length >= 5 
                                ? const Color(0xFFE817BB).withOpacity(0.2)
                                : Colors.grey.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Text(
                            "${selectedArtists.length}/5+ selected",
                            style: TextStyle(
                              color: selectedArtists.length >= 5 
                                  ? const Color(0xFFE817BB)
                                  : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          "Select at least 5 artists",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Artists Grid
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.builder(
                    itemCount: artists.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisExtent: 140,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                    ),
                    itemBuilder: (ctx, i) {
                      final isSel = selectedArtists.contains(i);
                      final canSelect = !isSel && selectedArtists.length < 15;
                      
                      return GestureDetector(
                        onTap: () {
                          if (isSel) {
                            setState(() => selectedArtists.remove(i));
                          } else if (canSelect) {
                            setState(() => selectedArtists.add(i));
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          child: Column(
                            children: [
                              Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: isSel
                                      ? const LinearGradient(
                                          colors: [Color(0xFFE817BB), Color(0xFFFF6B9D)],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        )
                                      : LinearGradient(
                                          colors: [
                                            Colors.grey.withOpacity(0.3),
                                            Colors.grey.withOpacity(0.1)
                                          ],
                                        ),
                                  boxShadow: isSel
                                      ? [
                                          BoxShadow(
                                            color: const Color(0xFFE817BB).withOpacity(0.3),
                                            blurRadius: 15,
                                            spreadRadius: 2,
                                          )
                                        ]
                                      : [],
                                ),
                                child: Container(
                                  margin: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    image: DecorationImage(
                                      image: artists[i]['profilePicture'] != null && artists[i]['profilePicture'].toString().isNotEmpty
                                          ? NetworkImage(artists[i]['profilePicture'])
                                          : const AssetImage("lib/assets/hindi music.png"),
                                      fit: BoxFit.cover,
                                      onError: (exception, stackTrace) {
                                        print('[ARTISTS] Error loading profile picture for ${artists[i]['username']}: $exception');
                                      },
                                    ),
                                  ),
                                  child: isSel
                                      ? Container(
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: const Color(0xFFE817BB).withOpacity(0.8),
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 28,
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                artists[i]['username'],
                                style: TextStyle(
                                  color: isSel ? const Color(0xFFE817BB) : Colors.white,
                                  fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 13,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              
              // Bottom Button Section
              Container(
                padding: const EdgeInsets.all(24),
                child: AnimatedBuilder(
                  animation: _buttonScaleAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _buttonScaleAnimation.value,
                      child: Container(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: (selectedArtists.length >= 5 && !isSaving) 
                              ? _saveSelectedArtists 
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedArtists.length >= 5 
                                ? const Color(0xFFE817BB)
                                : Colors.grey.withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            elevation: selectedArtists.length >= 5 ? 8 : 0,
                            shadowColor: const Color(0xFFE817BB).withOpacity(0.3),
                          ),
                          child: isSaving
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      "Saving...",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  selectedArtists.length >= 5 
                                      ? (prefExists ? "Update & Continue" : "Save & Continue")
                                      : "Select ${5 - selectedArtists.length} more artist${5 - selectedArtists.length == 1 ? '' : 's'}",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

