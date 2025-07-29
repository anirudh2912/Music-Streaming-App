import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:websonix/pages/exclusive_drops/your_exclusive_streams_screen.dart';
import 'package:websonix/pages/login/signup.dart';
import 'package:websonix/pages/my_profile/my_profile.dart';
import 'package:websonix/pages/new_releases.dart';
import 'package:websonix/pages/reward/reward.dart';
import 'package:websonix/pages/reward/superartist.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:websonix/pages/reward/superfan.dart';
import 'package:websonix/pages/setttings/settings_page.dart';
import 'package:websonix/pages/Recent.dart';
import 'package:websonix/pages/reward/becomesuperfan.dart';
import 'package:websonix/pages/found_a_voice_page.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:provider/provider.dart';
import 'package:websonix/providers/user_provider.dart';
import 'package:websonix/pages/report.dart';

class Customdrawer extends StatefulWidget {
  const Customdrawer({super.key});

  @override
  State<Customdrawer> createState() => _CustomdrawerState();
}

class _CustomdrawerState extends State<Customdrawer> {
  // Change the disposeStreamClient to an async function that awaits disposal.
  Future<void> disposeStreamClient() async {
    try {
      // Dispose of the Stream Video client
      stream_video.StreamVideo.reset(); // Use reset() instead of dispose()
      print('Stream Video client reset successfully.');
    } catch (e) {
      print('Error resetting Stream Video client: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final username = userProvider.username ?? 'Loading...';
    final profileImage = (userProvider.profileImage?.isNotEmpty ?? false)
        ? userProvider.profileImage!
        : 'https://via.placeholder.com/150';
    if (userProvider.username == null && !userProvider.isLoading) {
      // Trigger fetch if not already loading and no username
      userProvider.fetchUserData();
    }
    return Drawer(
      child: Container(
        color: const Color(0xFF140A20),
        child: ListView(
          padding: const EdgeInsets.only(top: 40),
          children: [
            if (userProvider.isLoading)
              const Center(child: CircularProgressIndicator()),
            if (!userProvider.isLoading)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        username,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MyProfile(),
                              ));
                        },
                        child: const Text(
                          "View Profile",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    radius: 25,
                    backgroundImage: NetworkImage(profileImage),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            const SizedBox(height: 10),
            const Divider(color: Colors.grey, thickness: 1),
            ListTile(
              title: const Text("User Activity",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700)),
            ),
            ListTile(
              title: Text("Recents",
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w500)),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RecentHistoryPage(),
                    ));
              },
            ),
            // ListTile(
            //   title: const Text("Super Fan",
            //       style: TextStyle(
            //           color: Colors.white,
            //           fontSize: 25,
            //           fontWeight: FontWeight.w700)),
            // ),
            // ListTile(
            //   title: Text("Become a Super Fan",
            //       style: TextStyle(
            //           color: Colors.white.withOpacity(0.8),
            //           decoration: TextDecoration.underline,
            //           decorationColor: Colors.white,
            //           fontSize: 18,
            //           fontWeight: FontWeight.w500)),
            //   onTap: () {
            //     Navigator.push(
            //         context,
            //         MaterialPageRoute(
            //           builder: (context) => BecomesuperfanPage(),
            //         ));
            //   },
            // ),
            // ListTile(
            //   title: Text("Your Super Artists",
            //       style: TextStyle(
            //           color: Colors.white.withOpacity(0.8),
            //           decoration: TextDecoration.underline,
            //           decorationColor: Colors.white,
            //           fontSize: 18,
            //           fontWeight: FontWeight.w500)),
            //   onTap: () {
            //     Navigator.push(
            //         context,
            //         MaterialPageRoute(
            //           builder: (context) => Yourartist(),
            //         ));
            //   },
            // ),
            Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: const Text(
                  "Super Fan",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                children: [
                  ListTile(
                    title: Text(
                      "Become a Super Fan",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BecomesuperfanPage(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    title: Text(
                      "Your Super Artists",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => Yourartist(),
                        ),
                      );
                    },
                  ),
                ],
                iconColor: Colors.white,
                collapsedIconColor: Colors.white,
                tilePadding: EdgeInsets.symmetric(horizontal: 16.0),
                childrenPadding: EdgeInsets.only(left: 24.0),
              ),
            ),

            ListTile(
              title: const Text("Rewards",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RewardPage(),
                    ));
              },
            ),
            ListTile(
              title: const Text("Exclusive drops",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => YourExclusiveStreamsScreen(),
                    ));
              },
            ),
            ListTile(
              title: const Text("New Release",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NewReleasesScreen(),
                    ));
              },
            ),
            ListTile(
              title: const Text("Found a Voice?",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FoundAVoicePage(),
                    ));
              },
            ),
            ListTile(
              title: const Text("Report",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReportFullScreen(),
                  ),
                );
              },
            ),
            ListTile(
              title: const Text("Settings",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) {
                  return const SettingsPage();
                }));
              },
            ),
            ListTile(
              title: const Text(
                "Logout",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () async {
                try {
                  // Show a loading indicator
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );

                  // Step 1: Sign out from Firebase Authentication
                  final FirebaseAuth _auth = FirebaseAuth.instance;
                  await _auth.signOut();

                  // Step 2: Sign out from Google Sign-In
                  final GoogleSignIn googleSignIn = GoogleSignIn();
                  await googleSignIn.signOut();
                  disposeStreamClient();

                  // Close the loading dialog
                  Navigator.pop(context);

                  // Navigate back to the login/signup page
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const SignupPage()),
                    (Route<dynamic> route) => false,
                  );
                } catch (e) {
                  // Handle any errors
                  Navigator.pop(context); // Close loading dialog if open
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Logout failed: $e")),
                  );
                  print("Error during logout: $e");
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
