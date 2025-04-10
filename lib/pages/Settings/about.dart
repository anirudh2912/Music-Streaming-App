import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromRGBO(47, 46, 46, 1),
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Color.fromRGBO(26, 25, 25, 1),
        title: const Text(
          'About',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Handle back navigation
          },
        ),
      ),
      body: ListView(
        children: [
          // Version
          ListTile(
            title: const Text(
              'Version',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight: FontWeight.w500),
            ),
            trailing: const Text(
              '9.0.32.624',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight: FontWeight.w500),
            ),
          ),

          // Privacy Policy
          ListTile(
            title: const Text(
              'Privacy Policy',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(
              Icons.open_in_new,
              color: Colors.white,
              size: 20,
            ),
            onTap: () {
              // Navigate to Privacy Policy
            },
          ),

          // Third Party Licenses
          ListTile(
            title: const Text(
              'Third Party Licenses',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight: FontWeight.w500),
            ),
            onTap: () {
              // Navigate to Third Party Licenses
            },
          ),

          // Terms of Use
          ListTile(
            title: const Text(
              'Terms of Use',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(
              Icons.open_in_new,
              color: Colors.white,
              size: 20,
              
            ),
            onTap: () {
              // Navigate to Terms of Use
            },
          ),

          // Platform Rules
          ListTile(
            title: const Text(
              'Platform Rules',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(
              Icons.open_in_new,
              color: Colors.white,
              size: 20,
              
            ),
            onTap: () {
              // Navigate to Platform Rules
            },
          ),

          // Support
          ListTile(
            title: const Text(
              'Support',
              style: TextStyle(color: Colors.white, fontSize: 15,fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(
              Icons.open_in_new,
              color: Colors.white,
              size: 20,
            ),
            onTap: () {
              // Navigate to Support
            },
          ),
        ],
      ),
    );
  }
}
