import 'package:flutter/material.dart';
import 'package:websonix/pages/login/singer.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class MusictypePage extends StatefulWidget {
  final String email;
  final String userId;

  const MusictypePage({
    super.key,
    required this.email,
    required this.userId,
  });

  @override
  State<MusictypePage> createState() => _MusictypePageState();
}

class _MusictypePageState extends State<MusictypePage> with TickerProviderStateMixin {
  List<int> selectedGenres = [];
  bool isLoading = true;
  bool isSaving = false;
  bool prefExists = false;
  Map<String, dynamic>? existingPrefsDoc;
  late AnimationController _buttonAnimationController;
  late Animation<double> _buttonScaleAnimation;

  final List<String> genres = [
    "Pop",
    "Rock",
    "Hip-Hop",
    "Jazz",
    "Classical",
    "Country",
    "Reggae",
    "Electronic",
    "Bollywood",
    "K-Pop",
    "Latin",
    "Afrobeats",
  ];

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
    _loadExistingPreferences();
  }

  @override
  void dispose() {
    _buttonAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingPreferences() async {
    try {
      final cosmos = CosmosRestService();
      final documentId = widget.userId;

      print('[MUSICTYPE] Loading existing preferences for id: $documentId');

      final prefsDoc = await cosmos.findOne(
        'preferences',
        documentId,
        extraHeaders: {
          'x-ms-documentdb-partitionkey': '["$documentId"]'
        },
      );

      print('[MUSICTYPE] Preferences document: $prefsDoc');

      // Document exists if we get a valid response without error codes
      if (prefsDoc != null &&
          !prefsDoc.containsKey('code') &&
          !prefsDoc.containsKey('message') &&
          prefsDoc.containsKey('id')) {
        prefExists = true;
        existingPrefsDoc = prefsDoc;
        
        // Load existing selected genres if they exist
        if (prefsDoc['selectedGenres'] != null) {
          final List<dynamic> savedGenres = prefsDoc['selectedGenres'];
          selectedGenres = savedGenres
              .map((genre) => genres.indexOf(genre.toString()))
              .where((index) => index != -1)
              .toList();
          print('[MUSICTYPE] Loaded ${selectedGenres.length} existing genres');
        }
        print('[MUSICTYPE] Existing document has artists: ${prefsDoc['selectedArtists']?.length ?? 0}');
      } else {
        prefExists = false;
        existingPrefsDoc = null;
        print('[MUSICTYPE] No existing preferences found');
      }
    } catch (e, stackTrace) {
      print('[MUSICTYPE] Error loading preferences: $e');
      print('[MUSICTYPE] Stack trace: $stackTrace');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _savePreferences() async {
    if (selectedGenres.length < 5) {
      _showSnackBar(
        "Please select at least 5 music types",
        isError: true,
      );
      return;
    }

    setState(() => isSaving = true);
    _buttonAnimationController.forward();

    final selectedGenreNames = selectedGenres.map((index) => genres[index]).toList();
    final documentId = widget.userId;
    final now = DateTime.now().toIso8601String();

    try {
      final cosmos = CosmosRestService();

      print('[MUSICTYPE] Saving preferences for id: $documentId');
      print('[MUSICTYPE] Selected genres: $selectedGenreNames');
      print('[MUSICTYPE] prefExists: $prefExists');
      print('[MUSICTYPE] Will use: ${prefExists ? "UPDATE" : "INSERT"}');

      if (prefExists && existingPrefsDoc != null) {
        // Document exists - UPDATE it with preserved data
        print('[MUSICTYPE] Updating existing preferences document');
        
        final updateData = {
          'selectedGenres': selectedGenreNames,
          'updatedAt': now,
          // Preserve existing fields
          'selectedArtists': existingPrefsDoc!['selectedArtists'] ?? [],
          'email': existingPrefsDoc!['email'] ?? widget.email,
          'userId': existingPrefsDoc!['userId'] ?? widget.userId,
          'createdAt': existingPrefsDoc!['createdAt'] ?? now,
        };
        
        await cosmos.updateOne(
          'preferences',
          documentId,
          updateData,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$documentId"]'
          },
        );
        print('[MUSICTYPE] UPDATE completed successfully');
      } else {
        // Document doesn't exist - CREATE it
        print('[MUSICTYPE] Creating new preferences document');
        
        // Try to get any existing data one more time to be safe
        Map<String, dynamic>? fallbackDoc;
        try {
          fallbackDoc = await cosmos.findOne(
            'preferences',
            documentId,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$documentId"]'}
          );
          print('[MUSICTYPE] Fallback check found: ${fallbackDoc != null}');
        } catch (e) {
          print('[MUSICTYPE] Fallback check failed (expected): $e');
        }
        
        final preferencesData = {
          'id': documentId,
          'userId': widget.userId,
          'email': widget.email,
          'selectedGenres': selectedGenreNames,
          'selectedArtists': fallbackDoc?['selectedArtists'] ?? 
                            existingPrefsDoc?['selectedArtists'] ?? 
                            [], // Preserve existing artists from any source
          'createdAt': now,
          'updatedAt': now,
        };

        print('[MUSICTYPE] Creating document with data: $preferencesData');

        await cosmos.insertOne(
          'preferences',
          preferencesData,
          extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$documentId"]'
          },
        );
        print('[MUSICTYPE] INSERT completed successfully');
      }

      // Show success message
      _showSnackBar(
        prefExists ? 'Music preferences updated!' : 'Music preferences saved!',
        isError: false,
      );

      // Navigate to SingerPage after a brief delay
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => SingerPage(
              email: widget.email,
              userId: widget.userId,
            ),
          ),
        );
      }

    } catch (e, stackTrace) {
      print('[MUSICTYPE] Save failed: $e');
      print('[MUSICTYPE] Stack trace: $stackTrace');
      
      _showSnackBar(
        "Failed to save music preferences. Please try again.",
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
        _buttonAnimationController.reverse();
      }
    }
  }

  String _getImageForGenre(String genre) {
    switch (genre) {
      case "Pop":
        return "lib/assets/1.jpeg";
      case "Rock":
        return "lib/assets/2.jpeg";
      case "Hip-Hop":
        return "lib/assets/3.png";
      case "Jazz":
        return "lib/assets/4.avif";
      case "Classical":
        return "lib/assets/5.jpg";
      case "Country":
        return "lib/assets/6.jpg";
      case "Reggae":
        return "lib/assets/7.jpg";
      case "Electronic":
        return "lib/assets/8.jpeg";
      case "Bollywood":
        return "lib/assets/9.webp";
      case "K-Pop":
        return "lib/assets/10.jpeg";
      case "Latin":
        return "lib/assets/11.png";
      case "Afrobeats":
        return "lib/assets/12.jpeg";
      default:
        return "lib/assets/hindi music.png";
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
                'Loading your music preferences...',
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
                      "Choose at least 5 Music Types",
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
                            prefExists ? 'Updating music preferences' : 'Setting up music preferences',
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
                            color: selectedGenres.length >= 5 
                                ? const Color(0xFFE817BB).withOpacity(0.2)
                                : Colors.grey.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Text(
                            "${selectedGenres.length}/5+ selected",
                            style: TextStyle(
                              color: selectedGenres.length >= 5 
                                  ? const Color(0xFFE817BB)
                                  : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          "Select at least 5 music types",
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
              
              // Genres Grid
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.builder(
                    itemCount: genres.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 2.2,
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      final bool isSelected = selectedGenres.contains(index);

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              selectedGenres.remove(index);
                            } else {
                              selectedGenres.add(index);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: isSelected
                                ? Border.all(color: const Color(0xFFE817BB), width: 2)
                                : Border.all(
                                    color: Colors.white.withOpacity(0.1),
                                    width: 1,
                                  ),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isSelected
                                  ? [
                                      const Color(0xFFE817BB).withOpacity(0.3),
                                      const Color(0xFFFF6B9D).withOpacity(0.2),
                                    ]
                                  : [
                                      Colors.white.withOpacity(0.05),
                                      Colors.white.withOpacity(0.02),
                                    ],
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFFE817BB).withOpacity(0.3),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    )
                                  ]
                                : [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                      spreadRadius: 0,
                                    )
                                  ],
                            image: DecorationImage(
                              image: AssetImage(_getImageForGenre(genres[index])),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(
                                isSelected 
                                    ? Colors.black.withOpacity(0.6)
                                    : Colors.black.withOpacity(0.3),
                                BlendMode.darken,
                              ),
                            ),
                          ),
                          child: Stack(
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  genres[index],
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected 
                                        ? const Color(0xFFE817BB) 
                                        : Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withOpacity(0.8),
                                        blurRadius: 4,
                                        offset: const Offset(1, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Align(
                                  alignment: Alignment.topRight,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE817BB),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.3),
                                          blurRadius: 4,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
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
                          onPressed: (selectedGenres.length >= 5 && !isSaving) 
                              ? _savePreferences 
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedGenres.length >= 5
                                ? const Color(0xFFE817BB)
                                : Colors.grey.withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            elevation: selectedGenres.length >= 5 ? 8 : 0,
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
                                  selectedGenres.length >= 5
                                      ? "Continue to Artists"
                                      : "Select ${5 - selectedGenres.length} more",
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
