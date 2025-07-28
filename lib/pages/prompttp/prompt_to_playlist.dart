import 'package:flutter/material.dart';
import 'package:websonix/pages/prompttp/view_playlist_from_prompt.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/components/music_player_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:websonix/providers/nft_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:websonix/providers/playlist_provider.dart';

final List<Map<String, String>> moods = [
  {
    'image': "lib/assets/moods/vhappy.png",
    'text': "I am feeling very happy today",
    'response':
        "That's amazing! Let's make it even better with some great music!"
  },
  {
    'image': "lib/assets/moods/happy.png",
    'text': "I am happy today",
    'response': "Let's make your day more cheerful with some uplifting tunes!"
  },
  {
    'image': "lib/assets/moods/ok.png",
    'text': "I am feeling okay today",
    'response':
        "A balanced mood calls for some relaxing music. Let's find the perfect vibe for you!"
  },
  {
    'image': "lib/assets/moods/sad.png",
    'text': "I am feeling sad today",
    'response':
        "I'm sorry to hear that. Let's try some comforting music to lift your spirits."
  },
  {
    'image': "lib/assets/moods/vsad.png",
    'text': "I am feeling very sad today",
    'response':
        "It's okay to feel this way. Let's find some soothing music to help you through it."
  }
];

final List<String> suggestions = [
  "Feeling Nostalgic on a rainy evening",
  "Energize your morning workout",
  "Relax after a long day",
];

class PromptToPlaylist extends StatefulWidget {
  const PromptToPlaylist({super.key});

  @override
  PromptToPlaylistState createState() => PromptToPlaylistState();
}

class PromptToPlaylistState extends State<PromptToPlaylist> {
  List<String> _latestSuggestedSongs = [];
  String? selectedMoodText;
  String? selectedMoodResponse;
  String? selectedMoodImage;
  String? userName;
  String? userUsername;
  final CosmosRestService _cosmosService = CosmosRestService();

  // Controller for text field
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  // List to store chat messages
  final List<ChatMessage> _messages = [];
  // Flag to determine if we should show chat UI or mood UI
  bool _showChatUI = false;
  bool _resizeToAvoidBottomInset = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _resizeToAvoidBottomInset = _focusNode.hasFocus;
      });
    });
    _fetchUserInfo();
  }

  Future<void> _fetchUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final data = await _cosmosService.queryCosmos(
        url: '/users?uid=${user.uid}',
        method: 'GET',
      );
      final userData = (data is List && data.isNotEmpty) ? data.first : data;
      setState(() {
        userName = userData?['name'] ?? 'User';
        userUsername = userData?['username'] ?? 'user';
      });
    } else {
      setState(() {
        userName = 'User';
        userUsername = 'user';
      });
    }
  }

  void _selectMood(
      {required String text, required String response, required String image}) {
    setState(() {
      selectedMoodText = text;
      selectedMoodResponse = response;
      selectedMoodImage = image;
      _addMessage(response, false); // Add AI response to chat
      _showChatUI = true; // Show chat UI
    });
    _sendToAI(response); // Send the mood response to AI
  }

  // Add a new message to the chat
  void _addMessage(String text, bool isUser,
      {List<String>? songs, bool isButton = false}) {
    setState(() {
      _messages.add(ChatMessage(
          text: text, isUser: isUser, isButton: isButton, songs: songs));
    });
  }

  Future<void> _sendToAI(String userInput) async {
    // Use Azure OpenAI deployment instead of HuggingFace
    final endpoint =
        'https://Ministral-3B-yccpo.eastus2.models.ai.azure.com/v1/chat/completions';
    final apiKey = dotenv.env['AZURE_INFERENCE_CREDENTIAL'];

    setState(() {
      _loading = true; // Show loading indicator
    });

    try {
      print('Sending request to Azure AI: $userInput');

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: json.encode({
          "messages": [
            {
              "role": "system",
              "content":
                  "You are SoniXAI, an AI specializing in curating playlists based on user mood and answering music-related queries. IMPORTANT: Only suggest songs from this specific list: Millionaire, As it was, All Black, Bling Bang Bang Born, Video Killed the Radio Star, Karma Police, Nissar, Kabhi Kabhi Aditi, Lucky, Iluminati. When suggesting songs, format your response as a numbered list like: 1. \"Song Name\" 2. \"Another Song\" etc. If you can't find suitable songs, provide a friendly response about the mood or request. Always respond in a conversational way."
            },
            {"role": "user", "content": userInput}
          ],
          "max_tokens": 600,
          "temperature": 0.7,
          "top_p": 0.8
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final aiResponse = data['choices'][0]['message']['content'];

        if (aiResponse != null && aiResponse.isNotEmpty) {
          // Clean up the AI response
          String cleanedResponse = aiResponse.replaceAll(RegExp(r'\\n'), '\n');
          cleanedResponse = cleanedResponse.replaceAll(RegExp(r'\[|\]|\\'), '');

          // Show the AI response first
          setState(() {
            _addMessage(cleanedResponse, false); // Always show AI response
          });

          // Try multiple regex patterns to extract songs
          List<String> suggestedSongs = [];

          // Pattern 1: Numbered list with quotes
          final RegExp songRegex1 = RegExp(r'\d+\.\s+"(.*?)"');
          suggestedSongs = songRegex1
              .allMatches(cleanedResponse)
              .map((match) => match.group(1)!)
              .toList();

          // Pattern 2: Numbered list without quotes
          if (suggestedSongs.isEmpty) {
            final RegExp songRegex2 = RegExp(r'\d+\.\s+(.*?)(?=\n|\d+\.|$)');
            suggestedSongs = songRegex2
                .allMatches(cleanedResponse)
                .map((match) => match.group(1)!.trim())
                .where((song) => song.isNotEmpty)
                .toList();
          }

          // Pattern 3: Look for song names in the text
          if (suggestedSongs.isEmpty) {
            final List<String> availableSongs = [
              'Millionaire',
              'As it was',
              'All Black',
              'Bling Bang Bang Born',
              'Video Killed the Radio Star',
              'Karma Police',
              'Nissar',
              'Kabhi Kabhi Aditi',
              'Lucky',
              'Iluminati'
            ];

            for (String song in availableSongs) {
              if (cleanedResponse.toLowerCase().contains(song.toLowerCase())) {
                suggestedSongs.add(song);
              }
            }
          }

          if (suggestedSongs.isNotEmpty) {
            setState(() {
              _addMessage(
                  'Suggested Songs: ${suggestedSongs.join(", ")}', false);
              _addMessage('Open Playlist', false,
                  isButton: true, songs: suggestedSongs);
              _latestSuggestedSongs = suggestedSongs;
            });
            print('Found songs: $suggestedSongs');
          } else {
            // Show a helpful message when no songs are found
            setState(() {
              _addMessage(
                  'I couldn\'t find specific songs for your request, but I hope my response helps! Feel free to ask for a different mood or try one of the suggested prompts.',
                  false);
            });
            print('No songs found in response');
          }
        } else {
          _addMessage('Error: No valid response from AI.', false);
        }
      } else {
        _addMessage('Error: ${response.statusCode} - ${response.body}', false);
      }
    } catch (e) {
      _addMessage('Error: $e', false);
      print('Exception in _sendToAI: $e');
    } finally {
      setState(() {
        _loading = false; // Hide loading indicator
      });
    }
  }

  // Handle sending a message
  void _handleSubmitted(String text) {
    if (text.trim().isEmpty) return;

    // Add user message and switch to chat UI
    setState(() {
      _addMessage(text, true);
      _showChatUI = true; // Switch to chat UI immediately
    });
    _textController.clear();
    _sendToAI(text); // Send user input to AI
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      resizeToAvoidBottomInset: _resizeToAvoidBottomInset,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Gradient background fills the screen
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF3A1100), // Top color
                    Color(0xFF000000), // Bottom color
                  ],
                ),
              ),
            ),
          ),
          // Main content above the gradient
          Column(
        children: [
          // Main content area
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
              child: _showChatUI
                  ? _buildChatUI(screenWidth)
                  : (selectedMoodText == null
                      ? _buildInitialUI(screenWidth, screenHeight)
                      : _buildMoodDetailUI(screenWidth)),
            ),
          ),
          // Text input area
          if (_loading)
            const CircularProgressIndicator(), // Show loading indicator
          _buildTextComposer(screenWidth),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInitialUI(double screenWidth, double screenHeight) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: screenWidth * 0.07,
          backgroundColor: Colors.pink,
          child: Image.asset("lib/assets/music.png",
              height: screenWidth * 0.08, width: screenWidth * 0.08),
        ),
        SizedBox(height: screenHeight * 0.02),
        Text(
          "Hi ${userName ?? 'User'}! You can make your Playlist......",
          style: TextStyle(
              color: Colors.white,
              fontSize: screenWidth * 0.05,
              fontWeight: FontWeight.w300),
        ),
        SizedBox(height: screenHeight * 0.02),
        Text(
          "Suggested....",
          style: TextStyle(
              color: Colors.grey,
              fontSize: screenWidth * 0.05,
              fontWeight: FontWeight.w300),
        ),
        SizedBox(height: screenHeight * 0.02),
        for (int i = 0; i < suggestions.length; i++) ...[
          GestureDetector(
            onTap: () => _handleSubmitted(suggestions[i]),
            child: _buildSuggestionContainer(suggestions[i], screenWidth),
          ),
          SizedBox(
            height: i == suggestions.length - 1
                ? screenHeight * 0.02
                : screenHeight * 0.01,
          ),
        ],
        Text(
          "Choose your Mood",
          style: TextStyle(
              color: Colors.grey,
              fontSize: screenWidth * 0.04,
              fontWeight: FontWeight.w300),
        ),
        SizedBox(height: screenHeight * 0.02),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white),
          ),
          child: SizedBox(
            height: screenHeight * 0.07,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: moods.length,
              itemBuilder: (context, index) => GestureDetector(
                onTap: () {
                  _selectMood(
                    text: moods[index]['text']!,
                    response: moods[index]['response']!,
                    image: moods[index]['image']!,
                  );
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: screenWidth * 0.03,
                      vertical: screenHeight * 0.01),
                  child: Image.asset(moods[index]['image']!,
                      height: screenWidth * 0.08, width: screenWidth * 0.08),
                ),
              ),
            ),
          ),
        ),
        Spacer(flex: 10),
        Spacer(flex: 1),
      ],
    );
  }

  Widget _buildChatUI(double screenWidth) {
    return ListView.builder(
      itemCount: _messages.length,
      padding: EdgeInsets.only(top: screenWidth * 0.04),
      itemBuilder: (context, index) {
        return _buildChatBubble(_messages[index], screenWidth);
      },
    );
  }

  Widget _buildChatBubble(ChatMessage message, double screenWidth) {
    if (message.isButton) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: screenWidth * 0.02),
        child: Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            onTap: () {
              final nftProvider = Provider.of<NftProvider>(context, listen: false);
              final allNfts = nftProvider.nfts;
              // Map AI song names to NFT objects (case-insensitive)
              final mappedNfts = message.songs!
                  .map((aiString) {
                    final name = extractSongName(aiString);
                    return allNfts.firstWhere(
                      (nft) =>
                          (nft['metadata']?['name']?.toString().toLowerCase() ?? '') == name.toLowerCase() ||
                          (nft['name']?.toString().toLowerCase() ?? '') == name.toLowerCase(),
                      orElse: () => <String, dynamic>{},
                    );
                  })
                  .where((nft) => nft.isNotEmpty)
                  .toList();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PlaylistScreen(nftSongs: mappedNfts),
                ),
              );
            },
            child: Container(
              height: screenWidth * 0.1,
              width: screenWidth * 0.35,
              decoration: BoxDecoration(
                color: Colors.white24, // Match DJ message bubble
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  "Open Playlist",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: screenWidth * 0.05,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: screenWidth * 0.02),
        child: Align(
          alignment:
              message.isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            decoration: BoxDecoration(
              color: message.isUser ? Color(0xFFEC8136) : Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: EdgeInsets.symmetric(
                horizontal: screenWidth * 0.04, vertical: screenWidth * 0.025),
            constraints: BoxConstraints(
              maxWidth: screenWidth * 0.75,
            ),
            child: Text(
              message.text,
              style: TextStyle(
                color: Colors.white,
                fontSize: screenWidth * 0.04,
              ),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildTextComposer(double screenWidth) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.05, vertical: screenWidth * 0.025),
      child: TextField(
        controller: _textController,
        focusNode: _focusNode,
        style: TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: "Your music, Your Mood.......",
          hintStyle: TextStyle(color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          suffixIcon: GestureDetector(
            onTap: () => _handleSubmitted(_textController.text),
            child: Icon(Icons.arrow_upward, color: Color(0xFFEC8136)), // Updated to Figma orange
          ),
        ),
        onSubmitted: _handleSubmitted,
      ),
    );
  }

  Widget _buildMoodDetailUI(double screenWidth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.transparent),
              color: Colors.blue,
            ),
            child: Padding(
              padding: EdgeInsets.all(screenWidth * 0.02),
              child: Text(
                selectedMoodText!,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: screenWidth * 0.04,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: screenWidth * 0.05),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.transparent),
              color: Colors.grey[300],
            ),
            child: Padding(
              padding: EdgeInsets.all(screenWidth * 0.03),
              child: Image.asset(
                selectedMoodImage!,
                height: screenWidth * 0.18,
                width: screenWidth * 0.18,
              ),
            ),
          ),
        ),
        SizedBox(height: screenWidth * 0.05),
        Container(
          height: screenWidth * 0.06,
          width: screenWidth * 0.18,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.transparent),
            color: Colors.white70,
          ),
          child: Center(
            child: Text(
              "- - - - -",
              style: TextStyle(
                color: Colors.black,
                fontSize: screenWidth * 0.04,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
        ),
        SizedBox(height: screenWidth * 0.025),
        Container(
          width: screenWidth * 0.6,
          height: screenWidth * 0.23,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blue),
            color: Colors.blue,
          ),
          child: Padding(
            padding: EdgeInsets.only(
                top: screenWidth * 0.025,
                left: screenWidth * 0.025,
                right: screenWidth * 0.075),
            child: Text(
              selectedMoodResponse!,
              style: TextStyle(
                color: Colors.white,
                fontSize: screenWidth * 0.04,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ),
        SizedBox(height: screenWidth * 0.05),
        Container(
          decoration: BoxDecoration(
            color: Colors.white70,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.transparent),
          ),
          child: Padding(
            padding: EdgeInsets.all(screenWidth * 0.005),
            child: Text(
              "👇 Your personalised playlist.......",
              style: TextStyle(
                color: Colors.black,
                fontSize: screenWidth * 0.04,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ),
        SizedBox(height: screenWidth * 0.05),
        GestureDetector(
          onTap: () {
            Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ViewPlaylistFromPrompt(
                    songNames: _latestSuggestedSongs, // Use the stored songs
                  ),
                ));
          },
          child: Container(
            height: screenWidth * 0.1,
            width: screenWidth * 0.35,
            decoration: BoxDecoration(
                color: const Color.fromARGB(255, 246, 42, 147),
                borderRadius: BorderRadius.circular(10)),
            child: Center(
              child: Text("View Playlist",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: screenWidth * 0.05,
                  )),
            ),
          ),
        ),
        Spacer(flex: 10),
        Spacer(flex: 1),
      ],
    );
  }

  Widget _buildSuggestionContainer(String text, double screenWidth) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white),
      ),
      child: Padding(
        padding: EdgeInsets.all(screenWidth * 0.02),
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white,
            fontSize: screenWidth * 0.04,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w300,
          ),
        ),
      ),
    );
  }

  // Helper to extract just the song name from AI string (e.g., 'Millionaire - ...' -> 'Millionaire')
  String extractSongName(String aiString) {
    return aiString.split(' - ').first.trim();
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isButton;
  final List<String>? songs;

  ChatMessage(
      {required this.text,
      required this.isUser,
      this.isButton = false,
      this.songs});
}

class PlaylistScreen extends StatefulWidget {
  final List<Map<String, dynamic>> nftSongs;

  PlaylistScreen({required this.nftSongs});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  List<Map<String, dynamic>> songs = [];
  bool _loading = true;
  int? _currentPlayingIndex;
  bool _saving = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    // Use the provided NFT list directly
    songs = widget.nftSongs;
    _loading = false;
  }

  void _playSong(int index) {
    if (index < 0 || index >= songs.length) return;
    final data = songs[index];
    final metadata = data['metadata'] as Map<String, dynamic>?;
    final songTitle = metadata?['name'] ?? 'Unknown Song';
    final username = data['username'] ?? 'Unknown Artist';
    final musicFileUrl = data['musicFileUrl'] ?? '';
    String imageUrl = metadata?['image'] ?? '';
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }
    Provider.of<MusicPlayerProvider>(context, listen: false).playSong(
      songTitle,
      username,
      imageUrl,
      musicFileUrl,
      songId: songs[index]['_id']?.toString(),
    );
    setState(() {
      _currentPlayingIndex = index;
    });
  }

  Future<void> _savePlaylist() async {
    setState(() {
      _saving = true;
    });
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You must be logged in to save playlists.')),
      );
      setState(() {
        _saving = false;
      });
      return;
    }
    // Generate unique playlist ID
    final playlistId = const Uuid().v4();
    final playlistName = 'AI Playlist - ${DateTime.now().toIso8601String()}';
    final songIds = songs.map((doc) => doc['_id']?.toString() ?? doc['id']?.toString() ?? '').toList();
    final playlistDoc = {
      'id': playlistId,
      'name': playlistName,
      'createdBy': user.email,
      'createdAt': DateTime.now().toIso8601String(),
      'songs': songIds,
    };
    // Save to Firestore
    try {
      await _cosmosService.insertOne('playlists', playlistDoc, extraHeaders: {'x-ms-documentdb-partitionkey': '["$playlistId"]'});
      // Update local state immediately
      if (mounted) {
        final playlistProvider = Provider.of<PlaylistProvider>(context, listen: false);
        playlistProvider.addPlaylistLocally(playlistDoc);
      }
      setState(() {
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Playlist saved as "$playlistName"!')),
      );
    } catch (e) {
      setState(() {
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save playlist: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF140A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF140A20),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Generated Playlist",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Main Playlist Card
              Container(
                width: double.infinity,
                height: 200,
                color: const Color(0xFF140A20),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Builder(
                      builder: (context) {
                        String? imageUrl;
                        if (songs.isNotEmpty) {
                          imageUrl = songs[0]['metadata']?['image'];
                          if (imageUrl != null && imageUrl.startsWith('ipfs://')) {
                            imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
                          }
                        }
                        if (imageUrl != null && imageUrl.isNotEmpty) {
                          return Image.network(
                            imageUrl,
                            width: 150,
                            height: 193,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'lib/assets/chaleya.png',
                                width: 150,
                                height: 193,
                              );
                            },
                          );
                        } else {
                          return Image.asset(
                            'lib/assets/chaleya.png',
                            width: 150,
                            height: 193,
                          );
                        }
                      },
                    ),
                    Positioned(
                      right: 15,
                      bottom: 0,
                      child: InkWell(
                        onTap: () {
                          // Play all songs starting from the first one
                          if (songs.isNotEmpty) {
                            _playSong(0);
                          }
                        },
                        child: CircleAvatar(
                          backgroundColor: Colors.deepPurple,
                          radius: 25,
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Loading Indicator or Song List
              if (_loading)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                )
              else if (songs.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text(
                      "No songs found in NFT collection.",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: songs.length,
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    itemBuilder: (context, index) {
                      final data = songs[index];
                      final metadata =
                          data['metadata'] as Map<String, dynamic>?;

                      final songTitle = metadata?['name'] ?? 'Unknown Song';
                      final username = data['username'] ?? 'Unknown Artist';

                      String imageUrl = metadata?['image'] ?? '';
                      if (imageUrl.startsWith('ipfs://')) {
                        imageUrl = imageUrl.replaceFirst(
                            'ipfs://', 'https://ipfs.io/ipfs/');
                      }

                      return Card(
                        color: _currentPlayingIndex == index
                            ? const Color(0xFF3D2A64)
                            : const Color(0xFF251440),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 4.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16.0, vertical: 8.0),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: imageUrl.isNotEmpty
                                ? Image.network(
                                    imageUrl,
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        width: 50,
                                        height: 50,
                                        color: Colors.grey[800],
                                        child: const Icon(Icons.music_note,
                                            color: Colors.white),
                                      );
                                    },
                                  )
                                : Container(
                                    width: 50,
                                    height: 50,
                                    color: Colors.grey[800],
                                    child: const Icon(Icons.music_note,
                                        color: Colors.white),
                                  ),
                          ),
                          title: Text(
                            songTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            username,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          trailing: _currentPlayingIndex == index
                              ? const Icon(Icons.pause_circle_filled,
                                  color: Colors.white, size: 32)
                              : const Icon(Icons.play_circle_filled,
                                  color: Colors.white, size: 32),
                          onTap: () => _playSong(index),
                        ),
                      );
                    },
                  ),
                ),
              if (!_loading && songs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: ElevatedButton.icon(
                    icon: _saving
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Icon(Icons.save),
                    label: Text(_saving ? 'Saving...' : 'Save Playlist'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    onPressed: _saving ? null : _savePlaylist,
                  ),
                ),
            ],
          ),
          // Music Player Bar positioned at the bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Consumer<MusicPlayerProvider>(
              builder: (context, musicPlayer, _) {
                // Only show the player bar if a song is set and properly initialized
                if (musicPlayer.currentSongName != null &&
                    musicPlayer.currentUsername != null &&
                    musicPlayer.currentImageUrl != null &&
                    musicPlayer.currentMusicFileUrl != null) {
                  return MusicPlayerBar(
                    lyrics: musicPlayer.lyrics!,
                    songName: musicPlayer.currentSongName!,
                    artistName: musicPlayer.currentUsername!,
                    imageUrl: musicPlayer.currentImageUrl!,
                    musicFileUrl: musicPlayer.currentMusicFileUrl!,
                    audioPlayer: musicPlayer.audioPlayer,
                    songId: musicPlayer.currentSongId,
                    username: musicPlayer.currentUsername!,
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}
