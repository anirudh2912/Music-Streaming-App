import 'package:flutter/material.dart';
import 'package:websonix/components/profile_avatar.dart';
import 'package:websonix/pages/blend/join_blend_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class BlendScreen extends StatefulWidget {
  const BlendScreen({super.key});

  @override
  State<BlendScreen> createState() => _BlendScreenState();
}

class _BlendScreenState extends State<BlendScreen> {
  String? _inviteLink;

  @override
  void initState() {
    super.initState();
    _prepareInviteLink();
  }

  void _prepareInviteLink() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        print('[BLEND] Preparing invite link for user: ${user.uid}');
        final cosmos = CosmosRestService();
        
        // FIXED: Use findOne instead of find with query
        final userDoc = await cosmos.findOne('users', user.uid);
        
        if (userDoc != null && userDoc.containsKey('username')) {
          String username = userDoc['username'];
          print('[BLEND] Found username: $username');
          _inviteLink = 'https://websonix.world/joinblend?username=$username';
          setState(() {}); // Store the link for later use
          print('[BLEND] Invite link prepared: $_inviteLink');
        } else {
          print('[BLEND] User document not found or username field missing');
          print('[BLEND] User doc: $userDoc');
        }
      } catch (error) {
        print('[BLEND] Error fetching user data: $error');
      }
    }
  }

  void _showInviteDialog(BuildContext context) async {
    // If link isn't ready yet, prepare it and show dialog when ready
    if (_inviteLink == null) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Show loading indicator
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preparing invite link...')),
        );

        try {
          // FIXED: Use findOne instead of find with query
          final cosmos = CosmosRestService();
          final userDoc = await cosmos.findOne('users', user.uid);
          
          if (userDoc != null && userDoc.containsKey('username')) {
            String username = userDoc['username'];
            setState(() {
              _inviteLink = 'https://websonix.world/joinblend?username=$username';
            });
            // Now show the dialog with the link
            _displayInviteLinkDialog(context);
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not find your username.')),
              );
            }
          }
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Error: Could not prepare invite link.')),
            );
          }
          print('[BLEND] Error: $error');
        }
        return;
      }
    } else {
      // Link is already prepared, show dialog directly
      _displayInviteLinkDialog(context);
    }
  }

  // New helper method to actually display the dialog
  void _displayInviteLinkDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Your Invite Link'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Share this link to invite friends to your blend:'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _inviteLink!,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.copy, color: Colors.pink[300]),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _inviteLink!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Link copied to clipboard!')),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: const Text('Close'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.share, size: 18),
              label: const Text('Share'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pink[300],
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                // Close the dialog first
                Navigator.of(context).pop();
                // Then directly share the link without navigating to preview
                _shareInviteLink();
              },
            ),
          ],
        );
      },
    );
  }

  // Add this new method to directly share the link
  void _shareInviteLink() {
    if (_inviteLink != null) {
      // Create a meaningful share message
      final String shareMessage = 'Join my Blend on Websonix! ' +
          'We can discover music together based on our music taste. ' +
          'Click here to join: $_inviteLink';

      // Launch the share dialog without showing a preview first
      Share.share(
        shareMessage,
        subject: 'Join my Websonix Blend!',
      );
    }
  }

  // Skip the dialog completely and just share directly when Invite is tapped
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Create a Blend"),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A1100), Color(0xFF000000)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 170,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: ProfileAvatar(
                        letter: "+",
                        color: Colors.grey,
                        radius: 50,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ProfileAvatar(
                        letter: "A",
                        color: Colors.yellow,
                        radius: 50,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Invite friends to",
                style: TextStyle(
                  fontSize: 30,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Text(
                "Blend",
                style: TextStyle(
                  fontSize: 30,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Blend gives you social recommendations based on the music tastes.",
                style: TextStyle(
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                  color: Colors.white,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 20),
              const Row(
                children: [
                  Icon(
                    Icons.play_arrow,
                    size: 30,
                    color: Color(0xFFEC8136),
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Invite up to 10 friends to a Blend",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const Row(
                children: [
                  Icon(
                    Icons.play_arrow,
                    size: 30,
                    color: Color(0xFFEC8136),
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      "Your friends will be able to add their friends",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => _shareInviteDirectly(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEC8136),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Text(
                    "Invite",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // New method to directly share without showing a dialog first
  void _shareInviteDirectly(BuildContext context) async {
    if (_inviteLink == null) {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preparing invite link...')),
      );

      // Prepare link and share when ready
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          final cosmos = CosmosRestService();
          // FIXED: Use findOne instead of find with query
          final userDoc = await cosmos.findOne('users', user.uid);
          
          if (userDoc != null && userDoc.containsKey('username')) {
            String username = userDoc['username'];
            setState(() {
              _inviteLink = 'https://websonix.world/joinblend?username=$username';
            });
            // Now share the prepared link
            _shareInviteLink();
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not find your username.')),
              );
            }
          }
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Error: Could not prepare invite link.')),
            );
          }
          print('[BLEND] Error: $error');
        }
      }
    } else {
      // Link is already prepared, share directly
      _shareInviteLink();
    }
  }

  void _generateInviteLink(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final cosmos = CosmosRestService();
        // FIXED: Use findOne instead of find with query
        final userDoc = await cosmos.findOne('users', user.uid);
        
        if (userDoc != null && userDoc.containsKey('username')) {
          String username = userDoc['username'];
          final inviteLink = 'https://websonix.world/joinblend?username=$username';

          // Show dialog instead of directly copying to clipboard
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: const Text('Your Invite Link'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Share this link to invite friends to your blend:'),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              inviteLink,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.copy, color: Colors.pink[300]),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: inviteLink));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Link copied to clipboard!')),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    child: const Text('Close'),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Share'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink[300],
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      // Close the dialog first
                      Navigator.of(context).pop();

                      // Then share the link using share_plus
                      final String shareMessage = 'Join my Blend on Websonix! ' +
                          'We can discover music together based on our music taste. ' +
                          'Click here to join: $inviteLink';

                      Share.share(
                        shareMessage,
                        subject: 'Join my Websonix Blend!',
                      );
                    },
                  ),
                ],
              );
            },
          );
        } else {
          print('[BLEND] User document not found or username missing');
        }
      } catch (error) {
        print('[BLEND] Error generating invite link: $error');
      }
    }
  }
}
