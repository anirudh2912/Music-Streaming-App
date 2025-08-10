import 'dart:async';
import 'package:websonix/pages/login/algorand_account_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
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
import 'package:url_launcher/url_launcher.dart';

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
  bool agreedToTerms = false; // Checkbox state for terms and conditions
  bool _obscurePassword = true; // Password visibility toggle

  // Check if user profile exists using SQL query
  Future<bool> _checkProfileExists(String userId) async {
    try {
      print('[LOGIN] Checking user profile for userId: $userId');
      final cosmos = CosmosRestService(); // Use .env config
      final query = 'SELECT * FROM c WHERE c.id = "$userId"';
      print('[LOGIN] Cosmos SQL Query: $query');
      final url =
          '${cosmos.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/users/docs';
      final users = await cosmos.queryCosmos(
        url: url,
        method: 'POST',
        body: {'query': query},
      );
      print('[LOGIN] User query result: $users');
      final docs = users['Documents'] ?? [];
      final user = docs.isNotEmpty ? docs.first : null;
      print('[LOGIN] User profile found: ${user != null}');
      if (user != null) print('[LOGIN] User profile data: $user');
      return user != null;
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
      final url =
          '${cosmos.baseUrl}/dbs/${dotenv.env['COSMOSDB_DATABASE']}/colls/preferences/docs';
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

  // Navigate based on user completion status
  Future<void> _navigateBasedOnUserStatus(
      String userId, String userEmail) async {
    bool hasProfile = await _checkProfileExists(userId);
    bool hasPreferences = await _checkPreferencesExist(userId);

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
    } else {
      print('[LOGIN] Redirecting to TabsScreen (homepage)');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => TabsScreen()),
      );
    }
  }

  // Add this function to your SignupPage class
  Future<void> _ensureUserHasAlgorandAccount(String userId) async {
    try {
      print('[ALGORAND_CHECK] 🔍 Checking Algorand account for user: $userId');
      final cosmos = CosmosRestService();

      Map<String, dynamic>? algorandAccount;
      bool accountExists = false;

      try {
        algorandAccount = await cosmos.findOne('algorand_accounts', userId);
        if (algorandAccount != null &&
            algorandAccount.containsKey('publicAddress')) {
          accountExists = true;
        }
      } catch (e) {
        print('[ALGORAND_CHECK] 🔍 Cosmos query result: $e');
        if (e.toString().contains('NotFound') ||
            e
                .toString()
                .contains('Entity with the specified id does not exist')) {
          print(
              '[ALGORAND_CHECK] 📝 No Algorand account found - will create new one');
          accountExists = false;
        } else {
          print('[ALGORAND_CHECK] ❌ Unexpected error: $e');
          throw e;
        }
      }

      if (!accountExists) {
        print('[ALGORAND_CHECK] 🎯 Creating missing Algorand account...');
        await generateAndStoreAlgorandAccount(userId);
        print('[ALGORAND_CHECK] ✅ Algorand account creation completed');
      } else {
        print(
            '[ALGORAND_CHECK] ✅ Algorand account exists: ${algorandAccount?['publicAddress']}');
      }
    } catch (e) {
      print('[ALGORAND_CHECK] ❌ Error in _ensureUserHasAlgorandAccount: $e');
    }
  }

  // Method to open URLs
  Future<void> _launchURL(String url) async {
    try {
      // Ensure URL has proper scheme
      String formattedUrl = url;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        formattedUrl = 'https://$url';
      }

      final Uri uri = Uri.parse(formattedUrl);

      // Force external browser launch
      bool launched = false;

      // Try with external application mode (forces browser)
      try {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        launched = true;
      } catch (e) {
        print('External application launch failed: $e');
      }

      // If external failed, try with inAppWebView mode
      if (!launched) {
        try {
          await launchUrl(
            uri,
            mode: LaunchMode.inAppWebView,
          );
          launched = true;
        } catch (e) {
          print('InAppWebView launch failed: $e');
        }
      }

      // If both failed, show error
      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Could not open the link. Please try again later."),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('URL launch error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Could not open the link. Please try again later."),
          duration: Duration(seconds: 3),
        ),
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

    // Check if user agreed to terms and conditions (only for signup)
    if (!agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                "Please agree to the Terms & Conditions and Privacy Policy")),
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

      // Use Cosmos DB SQL query to check if user exists
      final exists = await _checkProfileExists(userId);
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
      await _ensureUserHasAlgorandAccount(userId);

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
      // Use Cosmos DB SQL query to check if user exists
      final exists = await _checkProfileExists(userId);
      if (!exists) {
        final cosmos = CosmosRestService();
        await cosmos.insertOne('users', {
          'id': userId, // Set both id and uid to the Firebase UID
          'uid': userId,
          'email': userEmail,
          'createdAt': DateTime.now().toIso8601String(),
          'profileImage': user.photoURL ?? '',
          'name': user.displayName ?? '',
          'coins': 0,
        });
        await generateAndStoreAlgorandAccount(userId);
      } else {
        print('[LOGIN] User already exists in Cosmos DB, skipping insert.');
      }
      await _ensureUserHasAlgorandAccount(userId);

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
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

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
            padding: EdgeInsets.all(screenWidth * 0.04),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: screenHeight * 0.08),
                Stack(children: [
                  Lottie.asset(
                    'lib/assets/animations/girl_listening_to_music.json',
                    width: screenWidth * 0.7,
                    height: screenHeight * 0.25,
                  ),
                ]),
                SizedBox(height: screenHeight * 0.025),
                Column(
                  children: [
                    Text(
                      "Experience Music",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: screenWidth * 0.08,
                      ),
                    ),
                    Text(
                      "don't just stream!",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: screenWidth * 0.06,
                      ),
                    ),
                  ],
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
                    obscureText: _obscurePassword,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Password",
                      hintStyle: TextStyle(color: Colors.white70),
                      prefixIcon: Icon(Icons.lock, color: Colors.white70),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility : Icons.visibility_off,
                          color: Colors.white70,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      border: InputBorder.none,
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 16, horizontal: 10),
                    ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.02),

                // Terms and Conditions Checkbox (only show in signup mode)
                if (!isLoginMode) ...[
                  Row(
                    children: [
                      Checkbox(
                        value: agreedToTerms,
                        onChanged: (bool? value) {
                          setState(() {
                            agreedToTerms = value ?? false;
                          });
                        },
                        activeColor: Color(0xFFEC8136),
                        checkColor: Colors.white,
                      ),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: screenWidth * 0.035,
                            ),
                            children: [
                              TextSpan(text: "I have read and agree to the "),
                              TextSpan(
                                text: "Terms & Conditions",
                                style: TextStyle(
                                  color: Color(0xFFEC8136),
                                  decoration: TextDecoration.underline,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      _launchURL('https://tuneix.live/terms'),
                              ),
                              TextSpan(text: " and "),
                              TextSpan(
                                text: "Privacy Policy",
                                style: TextStyle(
                                  color: Color(0xFFEC8136),
                                  decoration: TextDecoration.underline,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      _launchURL('https://tuneix.live/privacy'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: screenHeight * 0.02),
                ],

                SizedBox(height: screenHeight * 0.01),

                // Primary Action Button (Login/Signup)
                GestureDetector(
                  onTap: isLoginMode ? _signInWithEmail : _signUpWithEmail,
                  child: Container(
                    width: screenWidth * 0.9,
                    height: screenHeight * 0.06,
                    decoration: BoxDecoration(
                      color: Color(0xFFEC8136),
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
                      isVerificationSent = false;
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
      ),
    );
  }
}
