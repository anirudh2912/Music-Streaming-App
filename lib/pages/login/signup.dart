import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';
import 'package:websonix/pages/homepage.dart';
import 'package:websonix/pages/login/musictype.dart';
import 'package:websonix/pages/login/singer.dart';
import 'package:websonix/pages/reward/reward.dart';
import 'package:websonix/services/stream_token_service.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import './profile.dart';
import 'package:websonix/pages/tabs2.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  String? email, password;
  bool isLoginMode = true; // Toggle between login and signup

  // Check if user profile exists
  Future<bool> _checkProfileExists(String userId) async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      
      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        // Check if crucial profile fields exist and are not empty
        return userData.containsKey('username') && 
               userData['username'] != null && 
               userData['username'].toString().isNotEmpty;
      }
      return false;
    } catch (e) {
      print('Error checking profile: $e');
      return false;
    }
  }

  // Check if preferences exist
  Future<bool> _checkPreferencesExist(String userId) async {
    try {
      DocumentSnapshot prefsDoc = await FirebaseFirestore.instance
          .collection('preferences')
          .doc(userId)
          .get();
      
      return prefsDoc.exists;
    } catch (e) {
      print('Error checking preferences: $e');
      return false;
    }
  }

  // Navigate based on user completion status
  Future<void> _navigateBasedOnUserStatus(String userId, String userEmail) async {
    bool hasProfile = await _checkProfileExists(userId);
    bool hasPreferences = await _checkPreferencesExist(userId);

    if (!hasProfile) {
      // User needs to complete profile first
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ProfileScreen(
            email: userEmail,
            profileImage: _auth.currentUser?.photoURL ?? '',
            userId: userId,
          ),
        ),
      );
    } else if (!hasPreferences) {
      // User has profile but needs preferences
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MusictypePage(
            email: userEmail,
            userId: userId,
          ),
        ),
      );
    } else {
      // User has completed everything, go to main app
      await CoinsController.initializeUserCoins();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => TabsScreen()),
      );
    }
  }

  Future<void> _signUpWithEmail() async {
    if (email == null ||
        email!.isEmpty ||
        password == null ||
        password!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please enter email and password")),
      );
      return;
    }

    try {
      // Create new user
      firebase_auth.UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email!,
        password: password!,
      );
      
      // Get the user ID
      String userId = userCredential.user!.uid;
      
      // Send confirmation email
      await userCredential.user?.sendEmailVerification();

      // Create initial user document
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'uid': userId,
        'email': email,
        'createdAt': DateTime.now(),
        'profileImage': '',
        'name': '',
        'coins': 0,
      });

      // Authenticate with Stream Video
      await _authenticateWithStream();

      // Navigate to profile page to complete signup
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ProfileScreen(
            email: email!,
            profileImage: '',
            userId: userId,
          ),
        ),
      );
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Signup failed: $e")),
      );
    }
  }

  Future<void> _signInWithEmail() async {
    if (email == null ||
        email!.isEmpty ||
        password == null ||
        password!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please enter email and password")),
      );
      return;
    }

    try {
      firebase_auth.UserCredential userCredential =
          await _auth.signInWithEmailAndPassword(
        email: email!,
        password: password!,
      );
      
      // Check if email is verified
      firebase_auth.User? user = userCredential.user;
      if (user != null && !user.emailVerified) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Please verify your email before logging in.")));
        return;
      }
      
      String userId = user!.uid;
      
      // Authenticate with Stream Video
      await _authenticateWithStream();
      
      // Navigate based on user completion status
      await _navigateBasedOnUserStatus(userId, email!);
      
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Login failed: $e")),
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User canceled the Google Sign In
        return;
      }
      
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in with the credential
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      
      if (user == null) {
        throw Exception("Failed to sign in with Google");
      }
      
      String userId = user.uid;
      String userEmail = user.email ?? '';
      
      // Check if user exists in Firestore
      bool isNewUser = false;
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
          
      if (!userDoc.exists) {
        isNewUser = true;
        // Create user document with Google profile data
        await FirebaseFirestore.instance.collection('users').doc(userId).set({
          'uid': userId,
          'email': userEmail,
          'createdAt': DateTime.now(),
          'profileImage': user.photoURL ?? '',
          'name': user.displayName ?? '',
          'coins': 0,
        });
      }

      // Authenticate with Stream Video
      await _authenticateWithStream();
      
      // Navigate based on user completion status
      await _navigateBasedOnUserStatus(userId, userEmail);
      
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Google sign-in failed: $e")),
      );
    }
  }

  Future<void> _authenticateWithStream() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    String userId = user.uid;
    String userName = user.displayName ?? 'Test User';

    // Generate a valid custom JWT using your API secret
    final customToken = StreamTokenService.generateStreamToken(
      userId: userId,
      apiKey: '4qn5ju5appyz',
      apiSecret:
          'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27',
    );

    // Initialize the Stream Video client using the custom token
    final client = stream_video.StreamVideo(
      '4qn5ju5appyz',
      user: stream_video.User(
        info: stream_video.UserInfo(
          name: userName,
          id: userId,
          role: 'user',
        ),
      ),
      userToken: customToken,
    );

    print('Authenticated with Stream Video as user: $userName (ID: $userId)');
  }

  @override
  Widget build(BuildContext context) {
    // MediaQuery implementation
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(screenWidth * 0.04), // Responsive padding
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: screenHeight * 0.08), // Responsive spacing
              Stack(children: [
                Lottie.asset(
                    'lib/assets/animations/girl_listening_to_music.json',
                    width: screenWidth * 0.7,
                    height: screenHeight * 0.25),
              ]),
              SizedBox(height: screenHeight * 0.025),
              Text(
                "Your Favourite Artist",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: screenWidth * 0.08),
              ),
              Text(
                "ONLY on WebSoniX",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: screenWidth * 0.055),
              ),
              SizedBox(height: screenHeight * 0.045),
              Container(
                width: screenWidth * 0.9,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withOpacity(0.1),
                ),
                child: TextField(
                  onChanged: (value) {
                    email = value;
                  },
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Email",
                    hintStyle: TextStyle(color: Colors.white70),
                    prefixIcon: Icon(Icons.email, color: Colors.white70),
                    border: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(vertical: 16, horizontal: 10),
                  ),
                ),
              ),
              SizedBox(height: screenHeight * 0.02),
              Container(
                width: screenWidth * 0.9,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withOpacity(0.1),
                ),
                child: TextField(
                  onChanged: (value) {
                    password = value;
                  },
                  obscureText: true,
                  style: TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Password",
                    hintStyle: TextStyle(color: Colors.white70),
                    prefixIcon: Icon(Icons.lock, color: Colors.white70),
                    border: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(vertical: 16, horizontal: 10),
                  ),
                ),
              ),
              SizedBox(height: screenHeight * 0.03),

              // Primary Action Button (Login/Signup)
              GestureDetector(
                onTap: isLoginMode ? _signInWithEmail : _signUpWithEmail,
                child: Container(
                  width: screenWidth * 0.9,
                  height: screenHeight * 0.06,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Center(
                    child: Text(
                      isLoginMode ? "LOG IN" : "SIGN UP",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.045,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: screenHeight * 0.02),

              // Google Sign-in Button
              GestureDetector(
                onTap: _signInWithGoogle,
                child: Container(
                  width: screenWidth * 0.9,
                  height: screenHeight * 0.06,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.network(
                        'https://cdn-icons-png.flaticon.com/512/2991/2991148.png',
                        height: 24,
                        width: 24,
                      ),
                      SizedBox(width: 10),
                      Text(
                        "Continue with Google",
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: screenWidth * 0.04,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: screenHeight * 0.02),

              TextButton(
                onPressed: () {
                  setState(() {
                    isLoginMode = !isLoginMode;
                  });
                },
                child: Text(
                  isLoginMode
                      ? "Don't have an account? Sign Up"
                      : "Already have an account? Log In",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: screenWidth * 0.035,
                  ),
                ),
              ),

              SizedBox(height: screenHeight * 0.04),

              Divider(
                color: Color(0xFF656565),
                thickness: 1,
                indent: screenWidth * 0.18,
                endIndent: screenWidth * 0.18,
              ),

              SizedBox(height: screenHeight * 0.01),
            ],
          ),
        ),
      ),
    );
  }
}