import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:websonix/pages/homepage.dart'; // Import the Homepage
import 'package:websonix/pages/login/singer.dart'; // Import the SingerPage
import 'package:websonix/services/stream_token_service.dart'; // Import the Stream Token Service
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import './profile.dart'; // Import the ProfileScreen
import 'package:websonix/pages/tabs2.dart'; // Import the Tabs2 screen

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
      firebase_auth.UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email!,
        password: password!,
      );
      // Send confirmation email
      await userCredential.user?.sendEmailVerification();

      // Authenticate with Stream Video
      await _authenticateWithStream();

      // Navigate to ProfileScreen after signup
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) => ProfileScreen(
                email: email!,
                profileImage:
                    '')), // Pass the email and a default profile image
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

      // Authenticate with Stream Video
      await _authenticateWithStream();

      // Navigate to Tabs2 after login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => TabsScreen()), // Pass the email
      );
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
      final GoogleSignInAuthentication googleAuth =
          await googleUser!.authentication;

      // Create a new credential
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in with the credential
      await _auth.signInWithCredential(credential);

      // Authenticate with Stream Video
      await _authenticateWithStream();

      // Navigate to Tabs2 after Google login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) =>
                TabsScreen()), // Pass the email
      );
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Google sign-in failed: $e")),
      );
    }
  }

  Future<void> _authenticateWithStream() async {
    final user =
        firebase_auth.FirebaseAuth.instance.currentUser; // Get the current user
    String userId = user!.uid; // Use the current user's ID
    String userName = user.displayName ?? 'Test User';

    // Generate a valid custom JWT using your API secret.
    final customToken = StreamTokenService.generateStreamToken(
      userId: userId,
      apiKey: '4qn5ju5appyz',
      apiSecret:
          'hzr4a6wysytn9aakke6wr2e4vducs8jgxzhgvsgv43dttzc3x8ampydcdxj9ny27',
    );

    // Initialize the Stream Video client using the custom token.
    final client = stream_video.StreamVideo(
      '4qn5ju5appyz', // Your API key.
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
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // img
              SizedBox(height: 83),
              Stack(children: [
                Image.asset(
                  'lib/assets/signup.png',
                  width: 269,
                  height: 268,
                ),
                Positioned(
                    top: 159,
                    left: 75,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: Color(0xFFE817BB),
                      child: Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                      ),
                    ))
              ]),
              SizedBox(height: 25),
              Text(
                "Your Favourite Artist",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 31),
              ),
              Text(
                "ONLY on WebSoniX",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 21.92),
              ),
              SizedBox(height: 47),
              TextField(
                onChanged: (value) {
                  email = value;
                },
                decoration: InputDecoration(
                  hintText: "Email",
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 16),
              TextField(
                onChanged: (value) {
                  password = value;
                },
                obscureText: true,
                decoration: InputDecoration(
                  hintText: "Password",
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: isLoginMode ? _signInWithEmail : _signUpWithEmail,
                child: Text(isLoginMode ? "Log In" : "Sign Up"),
              ),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: _signInWithGoogle,
                child: Text("Continue with Google"),
              ),
              SizedBox(height: 27),
              TextButton(
                onPressed: () {
                  setState(() {
                    isLoginMode =
                        !isLoginMode; // Toggle between login and signup
                  });
                },
                child: Text(isLoginMode
                    ? "Don't have an account? Sign Up"
                    : "Already have an account? Log In"),
              ),
              SizedBox(height: 47),
              Divider(
                color: Color(0xFF656565),
                thickness: 1,
                indent: 72.5,
                endIndent: 72.5,
              ),
              SizedBox(height: 10),
              Container(
                width: 105,
                height: 46,
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white,
                    ),
                    borderRadius: BorderRadius.circular(23)),
                child: Center(
                    child: Text(
                  "LOG IN",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600),
                )),
              )
            ],
          ),
        ),
      ),
    );
  }
}
