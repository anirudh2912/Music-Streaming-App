import 'dart:async';
import 'package:websonix/pages/login/algorand_account_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:lottie/lottie.dart';
import 'package:websonix/pages/homepage.dart';
import 'package:websonix/pages/login/musictype.dart';
import 'package:websonix/pages/login/singer.dart';
import 'package:websonix/pages/reward/reward.dart';
import 'package:websonix/services/stream_token_service.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import './profile.dart';
import 'package:websonix/pages/tabs2.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  String? email, password;
  bool isLoginMode = false; // Start with signup mode
  bool isVerificationSent = false;

  // Check if user document exists (not profile completion)
  Future<bool> _checkUserExists(String userId) async {
    try {
      print('[LOGIN] Checking if user document exists for userId: $userId');
      final cosmos = CosmosRestService();
      final query = 'SELECT * FROM c WHERE c.id = "$userId"';
      final url = '${cosmos.baseUrl.endsWith('/') ? cosmos.baseUrl : cosmos.baseUrl + '/'}dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/users/docs';
      final users = await cosmos.queryCosmos(
        url: url,
        method: 'POST',
        body: {'query': query},
      );
      final docs = users['Documents'] ?? [];
      print('[LOGIN] User document exists: ${docs.isNotEmpty}');
      return docs.isNotEmpty;
    } catch (e) {
      print('Error checking user existence: $e');
      return false;
    }
  }

  // Check if user profile is COMPLETE (has all required fields)
  Future<bool> _checkProfileExists(String userId) async {
    try {
      print('[LOGIN] Checking user profile completeness for userId: $userId');
      final cosmos = CosmosRestService(); // Use .env config
      final query = 'SELECT * FROM c WHERE c.id = "$userId"';
      print('[LOGIN] Cosmos SQL Query: $query');
      final url = '${cosmos.baseUrl.endsWith('/') ? cosmos.baseUrl : cosmos.baseUrl + '/'}dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/users/docs';
      final users = await cosmos.queryCosmos(
        url: url,
        method: 'POST',
        body: {'query': query},
      );
      print('[LOGIN] User query result: $users');
      final docs = users['Documents'] ?? [];
      final user = docs.isNotEmpty ? docs.first : null;
      
      if (user == null) {
        print('[LOGIN] User document not found');
        return false;
      }
      
      // Check if profile is COMPLETE (has all required fields)
      bool isComplete = user['username'] != null && 
                       user['gender'] != null && 
                       user['ageRange'] != null;
      
      print('[LOGIN] User document found: ${user != null}');
      print('[LOGIN] Profile complete: $isComplete');
      print('[LOGIN] User has username: ${user['username'] != null}');
      print('[LOGIN] User has gender: ${user['gender'] != null}');
      print('[LOGIN] User has ageRange: ${user['ageRange'] != null}');
      
      return isComplete;
    } catch (e) {
      print('Error checking profile: $e');
      return false;
    }
  }

  // Check if preferences exist using SQL query
  Future<bool> _checkPreferencesExist(String userId) async {
    try {
      print('[LOGIN] Checking preferences for userId: $userId');
      final cosmos = CosmosRestService(); // Use .env config
      final query = 'SELECT * FROM c WHERE c.id = "$userId"';
      print('[LOGIN] Cosmos SQL Query: $query');
      final url = '${cosmos.baseUrl.endsWith('/') ? cosmos.baseUrl : cosmos.baseUrl + '/'}dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/preferences/docs';
      final prefs = await cosmos.queryCosmos(
        url: url,
        method: 'POST',
        body: {'query': query},
      );
      print('[LOGIN] Preferences query result: $prefs');
      final docs = prefs['Documents'] ?? [];
      print('[LOGIN] Preferences found: ${docs.isNotEmpty}');
      if (docs.isNotEmpty) print('[LOGIN] Preferences data: ${docs.first}');
      return docs.isNotEmpty;
    } catch (e) {
      print('Error checking preferences: $e');
      return false;
    }
  }

  Future<bool> _checkSingersExist(String userId) async {
    final cosmos = CosmosRestService();
    final prefs = await cosmos.findOne('preferences', userId, extraHeaders: {
      'x-ms-documentdb-partitionkey': '["$userId"]'
    });
    print('[DEBUG] prefs for $userId: $prefs');
    if (prefs != null && prefs['selectedArtists'] is List && (prefs['selectedArtists'] as List).isNotEmpty) {
      return true;
    }
    return false;
  }

  // Navigate based on user completion status
  Future<void> _navigateBasedOnUserStatus(
      String userId, String userEmail) async {
    bool hasProfile = await _checkProfileExists(userId);
    bool hasPreferences = await _checkPreferencesExist(userId);
    bool hasSingers = await _checkSingersExist(userId);

    print('[LOGIN] Navigation check - hasProfile: $hasProfile, hasPreferences: $hasPreferences, hasSingers: $hasSingers');

    if (!hasProfile) {
      print('[LOGIN] Redirecting to ProfileScreen');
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
      print('[LOGIN] Redirecting to MusictypePage');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MusictypePage(
            email: userEmail,
            userId: userId,
          ),
        ),
      );
    } else if (!hasSingers) {
      print('[LOGIN] Redirecting to SingerPage');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SingerPage(
            email: userEmail,
            userId: userId,
          ),
        ),
      );
    } else {
      print('[LOGIN] Redirecting to TabsScreen (homepage)');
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

      // Check if user document exists (not profile completion)
      final exists = await _checkUserExists(userId);
      if (!exists) {
        final cosmos = CosmosRestService();
        await cosmos.insertOne('users', {
          'id': userId,
          'uid': userId,
          'email': email,
          'createdAt': DateTime.now().toIso8601String(),
          'profileImage': '',
          'name': '',
          'coins': 0,
          // Note: NOT setting username, gender, ageRange - these will be set in ProfileScreen
        });
        await generateAndStoreAlgorandAccount(userId);
      } else {
        print('[LOGIN] User already exists in Cosmos DB, skipping insert.');
      }

      // Show verification message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              "Please check your email and verify your account before logging in"),
          duration: Duration(seconds: 5),
        ),
      );

      // Set verification sent flag
      setState(() {
        isVerificationSent = true;
        isLoginMode = true; // Switch to login mode
      });

      // Sign out to force verification
      await _auth.signOut();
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
        // Sign out the user since they shouldn't be logged in yet
        await _auth.signOut();

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "Please verify your email before logging in. Check your inbox for a verification link."),
          duration: Duration(seconds: 5),
        ));
        return;
      }

      String userId = user!.uid;
      print('[LOGIN] User ID after login: $userId');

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

  Future<void> _resendVerificationEmail() async {
    if (email == null || email!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please enter your email address")),
      );
      return;
    }

    try {
      // Get users with this email
      var methods = await _auth.fetchSignInMethodsForEmail(email!);

      if (methods.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("No account found with this email")),
        );
        return;
      }

      // Need to sign in first to get user object
      if (password == null || password!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
              Text("Please enter your password to resend verification")),
        );
        return;
      }

      // Try to sign in first to get user object
      firebase_auth.UserCredential userCredential =
      await _auth.signInWithEmailAndPassword(
        email: email!,
        password: password!,
      );

      await userCredential.user?.sendEmailVerification();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Verification email sent to $email")),
      );

      // Sign out again since they shouldn't be logged in yet
      await _auth.signOut();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Could not send verification email: $e")),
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
      
      // Check if user document exists (not profile completion)
      final userExists = await _checkUserExists(userId);
      if (!userExists) {
        print('[LOGIN] Creating new user document');
        final cosmos = CosmosRestService();
        await cosmos.insertOne('users', {
          'id': userId, // Set both id and uid to the Firebase UID
          'uid': userId,
          'email': userEmail,
          'createdAt': DateTime.now().toIso8601String(),
          'profileImage': user.photoURL ?? '',
          'name': user.displayName ?? '',
          'coins': 0,
          // Note: NOT setting username, gender, ageRange - these will be set in ProfileScreen
        });
        await generateAndStoreAlgorandAccount(userId);
      } else {
        print('[LOGIN] User document already exists, updating lastLogin');
        // Update last login time for existing user
        final cosmos = CosmosRestService();
        try {
          await cosmos.updateOne('users', userId, {
            'lastLogin': DateTime.now().toIso8601String(),
          }, extraHeaders: {
            'x-ms-documentdb-partitionkey': '["$userId"]'
          });
        } catch (e) {
          print('[LOGIN] Error updating lastLogin: $e');
          // Don't fail the whole login process if this fails
        }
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

  Widget _buildResendVerificationButton() {
    return TextButton(
      onPressed: () async {
        if (email == null || email!.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Please enter your email address")),
          );
          return;
        }

        try {
          // Try to sign in first to get user object
          firebase_auth.UserCredential userCredential =
          await _auth.signInWithEmailAndPassword(
            email: email!,
            password: password ?? '', // Password is needed for signing in
          );

          await userCredential.user?.sendEmailVerification();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Verification email sent to $email")),
          );

          // Sign out again since they shouldn't be logged in yet
          await _auth.signOut();
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Could not send verification email: $e")),
          );
        }
      },
      child: Text(
        "Resend verification email",
        style: TextStyle(
          color: Colors.blue,
          fontSize: MediaQuery.of(context).size.width * 0.035,
        ),
      ),
    );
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
          role: 'host',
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
      backgroundColor: Color(0xFF1E102A),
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

              // Show verification message if just signed up
              if (isVerificationSent && isLoginMode)
                Container(
                  padding: EdgeInsets.all(16),
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "A verification email has been sent. Please check your inbox and verify your email before logging in.",
                    style: TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),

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

              if (isLoginMode) _buildResendVerificationButton(),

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
                    isVerificationSent = false; // Reset flag when toggling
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
