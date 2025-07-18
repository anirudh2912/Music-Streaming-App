import 'package:flutter/material.dart';
import 'package:websonix/pages/login/musictype.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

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

  Future<void> _saveProfile() async {
    if (username == null || username!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please enter a username")),
      );
      return;
    }

    if (dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select your date of birth")),
      );
      return;
    }

    // Age validation - check if user is at least 13 years old
    final DateTime now = DateTime.now();
    final int age = now.year -
        dob!.year -
        ((now.month > dob!.month ||
                (now.month == dob!.month && now.day >= dob!.day))
            ? 0
            : 1);

    if (age < 13) {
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
      // Save to database using userId instead of email as document ID
      final cosmosBaseUrl = 'https://websonixsql.documents.azure.com:443/';
      final cosmos = CosmosRestService(baseUrl: cosmosBaseUrl);
      await cosmos.updateOne('users', widget.userId, {
        'username': username,
        'dob': dob?.toIso8601String(),
        'gender': selectedGender,
      }, extraHeaders: {
        'x-ms-documentdb-partitionkey': '["${widget.userId}"]'
      });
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
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Profile save failed: $e")),
      );
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: dob ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != dob) {
      setState(() {
        dob = picked;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // Fetch existing profile data if available
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      final cosmos = CosmosRestService(); // Use .env config
      print(
          '[DEBUG] Fetching user profile for id: \'${widget.userId}\' from users collection');
      final users = await cosmos.find('users', {'id': widget.userId});
      print('[DEBUG] Query result for user: ' + users.toString());
      final user = users.isNotEmpty ? users.first : null;
      if (user != null) {
        setState(() {
          username = user['username'] ?? '';
          if (user['dob'] != null && user['dob'].toString().isNotEmpty) {
            dob = DateTime.parse(user['dob']);
          }
          selectedGender = user['gender'];
        });
      }
    } catch (e) {
      print('[DEBUG] Error fetching profile data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 102,
              ),
              Text(
                "Enter your Profile",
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
              SizedBox(
                height: 25,
              ),
              Text(
                'Username',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                    color: Colors.white),
              ),
              SizedBox(
                height: 12,
              ),
              TextFormField(
                initialValue: username,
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
                  username = value;
                },
              ),
              SizedBox(
                height: 25,
              ),
              Text(
                'DOB',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                    color: Colors.white),
              ),
              SizedBox(
                height: 8,
              ),
              GestureDetector(
                onTap: () => _selectDate(context),
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    dob == null
                        ? 'Select Date of Birth'
                        : dob!.toLocal().toString().split(' ')[0],
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              SizedBox(
                height: 25,
              ),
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
              SizedBox(
                height: 81,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 97,
                  height: 47,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.all(10),
                          backgroundColor: Colors.white),
                      onPressed: _saveProfile,
                      child: Text(
                        'Done',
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
    );
  }
}
