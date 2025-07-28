import 'package:flutter/material.dart';
import 'package:websonix/pages/login/musictype.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ProfileScreen extends StatefulWidget {
  final String email;
  final String profileImage;
  final String userId; // Add userId parameter

  const ProfileScreen({
    super.key,
    required this.email,
    required this.profileImage,
    required this.userId, // Add userId parameter
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? username;
  DateTime? dob;
  String? selectedGender;
  String? selectedAgeRange;
  bool hasCompletedProfile = false;
  bool isLoading = true;

  // Text controllers for better form handling
  final TextEditingController usernameController = TextEditingController();

  // Define age ranges for the dropdown
  final List<String> ageRanges = [
    'Under 13',
    '13-17',
    '18-24',
    '25-34',
    '35-44',
    '45-54',
    '55-64',
    '65+',
  ];

  // Helper method to calculate age range from date of birth
  String _calculateAgeRange(DateTime birthDate) {
    final now = DateTime.now();
    final age = now.year - birthDate.year -
        ((now.month < birthDate.month ||
         (now.month == birthDate.month && now.day < birthDate.day)) ? 1 : 0);

    if (age < 13) return 'Under 13';
    if (age <= 17) return '13-17';
    if (age <= 24) return '18-24';
    if (age <= 34) return '25-34';
    if (age <= 44) return '35-44';
    if (age <= 54) return '45-54';
    if (age <= 64) return '55-64';
    return '65+';
  }

  // Check if user has completed profile setup
  bool _isProfileComplete(Map<String, dynamic> user) {
    // Profile is complete if user has username, gender, and ageRange
    return user['username'] != null &&
           user['gender'] != null &&
           user['ageRange'] != null;
  }

  Future<void> _saveProfile() async {
    if (username == null || username!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please enter a username")),
      );
      return;
    }

    if (selectedAgeRange == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select your age range")),
      );
      return;
    }

    // Block users under 13
    if (selectedAgeRange == 'Under 13') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("You must be 13 years or older to use this app"),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select your gender")),
      );
      return;
    }

    try {
      // Let CosmosRestService handle URL normalization - just pass the base value
      final cosmos = CosmosRestService();

      print('[DEBUG] Attempting to save profile...');
      print('[DEBUG] userId: \x1b[32m${widget.userId}\x1b[0m');
      print('[DEBUG] hasCompletedProfile: $hasCompletedProfile');

      // Use $set operator to only update specific fields
      final updateData = {
        r'$set': {
          'username': username,
          'ageRange': selectedAgeRange,
          'gender': selectedGender,
          'updatedAt': DateTime.now().toIso8601String(),
        }
      };

      print('[DEBUG] Updating user profile with data: $updateData');

      await cosmos.updateOne('users', widget.userId, updateData, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.userId}"]'
      });

      print('[DEBUG] Profile save successful.');

      // After saving, go to next page
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MusictypePage(
            email: widget.email,
            userId: widget.userId,
          ),
        ),
      );
    } catch (e) {
      print('[DEBUG] Profile save failed: $e');

      // Additional debugging - let's see what the current document looks like
      try {
        final cosmos = CosmosRestService();
        final currentDoc = await cosmos.findOne('users', widget.userId, extraHeaders: {
          'x-ms-documentdb-partitionkey': '["${widget.userId}"]'
        });
        print('[DEBUG] Current document after error: $currentDoc');

        // Check if the fields were actually updated despite the error
        if (currentDoc != null &&
            currentDoc['username'] == username &&
            currentDoc['gender'] == selectedGender &&
            currentDoc['ageRange'] == selectedAgeRange) {
          print('[DEBUG] Update actually succeeded, continuing to next page');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => MusictypePage(
                email: widget.email,
                userId: widget.userId,
              ),
            ),
          );
          return;
        }
      } catch (debugError) {
        print('[DEBUG] Debug check failed: $debugError');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Profile save failed: $e")),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  @override
  void dispose() {
    usernameController.dispose();
    super.dispose();
  }

  Future<void> _fetchProfileData() async {
    try {
      setState(() {
        isLoading = true;
      });

      // Let CosmosRestService handle URL normalization
      final cosmos = CosmosRestService();

      print('[DEBUG] Fetching user profile for id: \'${widget.userId}\'');

      // Try to get the user by ID
      final user = await cosmos.findOne('users', widget.userId, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.userId}"]'
      });

      print('[DEBUG] Fetched user data: ${user.toString()}');

      if (user != null && !user.containsKey('code')) {
        // User exists in database, check if profile is complete
        final profileComplete = _isProfileComplete(user);

        setState(() {
          hasCompletedProfile = profileComplete;

          if (profileComplete) {
            // Profile is complete, pre-populate form for editing
            username = user['username'] ?? user['name'] ?? '';
            usernameController.text = username ?? '';
            selectedGender = user['gender'];

            // Handle age range
            if (user['ageRange'] != null) {
              selectedAgeRange = user['ageRange'];
            } else if (user['dob'] != null) {
              try {
                String dobString = user['dob'].toString();
                if (dobString.contains('\$date')) {
                  final dateMap = user['dob'] as Map<String, dynamic>;
                  dobString = dateMap['\$date'];
                }
                dob = DateTime.parse(dobString);
                selectedAgeRange = _calculateAgeRange(dob!);
              } catch (e) {
                print('[DEBUG] Error parsing dob: $e');
                selectedAgeRange = null;
              }
            }
          } else {
            // Profile is incomplete, show form with pre-filled name if available
            username = user['name'] ?? '';
            usernameController.text = username ?? '';
            selectedGender = null;
            selectedAgeRange = null;
          }

          isLoading = false;
        });

        print('[DEBUG] Profile complete: $profileComplete');
        print('[DEBUG] Username: $username');
        print('[DEBUG] Gender: $selectedGender');
        print('[DEBUG] Age Range: $selectedAgeRange');
      } else {
        // User doesn't exist - this shouldn't happen in your flow
        setState(() {
          hasCompletedProfile = false;
          isLoading = false;
        });
        print('[DEBUG] User not found in database');
      }
    } catch (e) {
      print('[DEBUG] Error fetching profile data: $e');
      setState(() {
        hasCompletedProfile = false;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Color(0xFF1E102A),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: Colors.white,
              ),
              SizedBox(height: 20),
              Text(
                'Loading profile...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100),
              Color(0xFF000000),
            ],
          ),
        ),
        child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 102),
              Text(
                hasCompletedProfile ? "Update your Profile" : "Complete your Profile",
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 26.49,
                    color: Colors.white),
              ),
              Text("Details",
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 26.49,
                      color: Colors.white)),
              SizedBox(height: 25),

              // Show current status
              Container(
                padding: EdgeInsets.all(12),
                margin: EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: hasCompletedProfile ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                  border: Border.all(
                    color: hasCompletedProfile ? Colors.green : Colors.orange,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      hasCompletedProfile ? Icons.check_circle : Icons.info,
                      color: hasCompletedProfile ? Colors.green : Colors.orange,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasCompletedProfile
                          ? 'Profile completed. You can update your details below.'
                          : 'Please complete your profile to continue.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Text(
                'Username',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                    color: Colors.white),
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: usernameController,
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                    focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          width: 2,
                          color: Colors.white,
                        ),
                        borderRadius: BorderRadius.circular(22)),
                    hintText: "Your name",
                    hintStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: Color(0xFF858585)),
                    border: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Color(0xFF6F6F6F),
                        ),
                        borderRadius: BorderRadius.circular(22))),
                onChanged: (value) {
                  setState(() {
                    username = value;
                  });
                },
              ),
              SizedBox(height: 25),
              Text(
                'Please select age range',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                    color: Colors.white),
              ),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: selectedAgeRange,
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  filled: true,
                  fillColor: Colors.transparent,
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white, width: 2),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  hintText: 'Select Age Range',
                  hintStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 18,
                      color: Color(0xFF858585)),
                ),
                dropdownColor: Color(0xFF1E102A),
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18),
                items: ageRanges.map((range) {
                  return DropdownMenuItem<String>(
                    value: range,
                    child: Text(range, style: TextStyle(color: Colors.white)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedAgeRange = value;
                  });
                },
                menuMaxHeight: 5 * 48.0,
              ),
              SizedBox(height: 25),
              Text("Gender",
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      activeColor: Color(0xFFE817BB),
                      title: Text(
                        "Male",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600),
                      ),
                      value: "Male",
                      groupValue: selectedGender,
                      onChanged: (value) {
                        setState(() {
                          selectedGender = value;
                        });
                      },
                    ),
                  ),

                  // Female Radio Button
                  Expanded(
                    child: RadioListTile<String>(
                      activeColor: Color(0xFFE817BB),
                      title: Text(
                        "Female",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600),
                      ),
                      value: "Female",
                      groupValue: selectedGender,
                      onChanged: (value) {
                        setState(() {
                          selectedGender = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 81),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 120,
                  height: 47,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.all(10),
                          backgroundColor: Color(0xFFEC8136)),
                      onPressed: _saveProfile,
                      child: Text(
                        hasCompletedProfile ? 'Update' : 'Complete',
                        style: TextStyle(
                            color: Colors.black,
                            fontSize: 18,
                            fontWeight: FontWeight.w600),
                      )),
                ),
              )
            ],
          ),
        ),
        ),
      ),
    );
  }
}
