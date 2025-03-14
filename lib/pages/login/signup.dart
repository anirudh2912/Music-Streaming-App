import 'package:flutter/material.dart';
import 'package:websonix/pages/login/profile.dart'; // Import the ProfilePage
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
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
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email!,
        password: password!,
      );
      // Send confirmation email
      await userCredential.user?.sendEmailVerification();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) => ProfileScreen(
                email: email!,
                profileImage: '')), // Pass email and profile image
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
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email!,
        password: password!,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) => ProfileScreen(
                email: email!,
                profileImage: '')), // Pass email and profile image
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

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) => ProfileScreen(
                email: googleUser.email,
                profileImage:
                    googleUser.photoUrl ?? '')), // Pass email and profile image
      );
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Google sign-in failed: $e")),
      );
    }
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
              SizedBox(
                height: 83,
              ),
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
              SizedBox(
                height: 25,
              ),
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
              SizedBox(
                height: 47,
              ),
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
              SizedBox(
                height: 10,
              ),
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
