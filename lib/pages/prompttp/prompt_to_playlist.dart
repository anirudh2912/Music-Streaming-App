import 'package:flutter/material.dart';
import 'package:websonix/pages/prompttp/view_playlist_from_prompt.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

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
    final url = 'https://naenigga-deepseekchat.hf.space/gradio_api/call/chat';
  setState(() {
    _loading = true; // Show loading indicator
  });

  try {
    // First POST request to get EVENT_ID
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer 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',
      },
      body: json.encode({
        "data": [
          userInput,
          "deepseek-ai/DeepSeek-R1-Distill-Qwen-32B",
          "You are SoniXAI, an AI specializing in curating playlists based on user mood and answering music-related queries. IMPORTANT: Only suggest songs from this specific list: Millionaire, As it was, All Black, Bling Bang Bang Born, Video Killed the Radio Star, Karma Police, Nissar, Kabhi Kabhi Aditi, Lucky, iluminati. When suggesting songs, only provide the song names without artists. Always format your response as a numbered list of song names only, like: 1. \"Song Name\" 2. \"Another Song\" etc. The user will be able to view these songs in a playlist based on their mood or query.",
          600,
          0.3,
          0.6,
        ],
      }),
    );

    print('Sending request to AI: $userInput');
    print('Response status: ${response.statusCode}');
    print('Response body: ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      String eventId = data['event_id'] ?? '';
      if (eventId.isEmpty) {
        _addMessage('Error: No event_id received from API.', false);
        return;
      }
      print('Extracted event_id: $eventId');

      // Poll for the result with a timeout
      int attempts = 0;
      const maxAttempts = 5;
      const delayBetweenAttempts = Duration(milliseconds: 1000);
      String aiResponse = '';
      List<String> suggestedSongs = [];

      while (attempts < maxAttempts) {
        // Second GET request to fetch the result
        final resultResponse = await http.get(
          Uri.parse('$url/$eventId'),
          headers: {
            'Authorization': 'Bearer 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',
          },
        );

        print('Attempt ${attempts + 1}: Fetching result from: $url/$eventId');
        print('Result response status: ${resultResponse.statusCode}');
        print('Result response body: ${resultResponse.body}');

        if (resultResponse.statusCode == 200) {
          final resultData = resultResponse.body.split('\n');
          for (var line in resultData) {
            if (line.startsWith('data:')) {
              String responseData = line.substring(5).trim();
              try {
                // Try parsing as JSON array
                var jsonData = json.decode(responseData);
                if (jsonData is List && jsonData.isNotEmpty) {
                  aiResponse = jsonData[0].toString();
                } else {
                  // Treat as plain text if JSON parsing fails
                  aiResponse = responseData;
                }
              } catch (e) {
                print('Error parsing responseData: $e');
                aiResponse = responseData; // Fallback to raw response
              }

              // Clean up the AI response
              aiResponse = aiResponse.replaceAll(RegExp(r'\\n'), '\n');
              aiResponse = aiResponse.replaceAll(RegExp(r'\[|\]|\\'), '');
              // Extract songs
              final RegExp songRegex = RegExp(r'\d+\.\s+"(.*?)"');
              suggestedSongs = songRegex
                  .allMatches(aiResponse)
                  .map((match) => match.group(1)!)
                  .toList();

              if (suggestedSongs.isNotEmpty) {
                break; // Exit loop if songs are found
              }
            }
          }

          if (suggestedSongs.isNotEmpty) {
            break; // Exit polling if songs are found
          }
        } else {
          _addMessage('Error: Unable to get response from result (status: ${resultResponse.statusCode}).', false);
          break;
        }

        attempts++;
        if (attempts < maxAttempts) {
          await Future.delayed(delayBetweenAttempts);
        }
      }

      if (aiResponse.isNotEmpty && suggestedSongs.isNotEmpty) {
        setState(() {
          _addMessage(aiResponse, false); // Add AI response to chat
          _addMessage('Suggested Songs: ${suggestedSongs.join(", ")}', false);
          _addMessage('Open Playlist', false, isButton: true, songs: suggestedSongs);
          _latestSuggestedSongs = suggestedSongs;
        });
        print('Messages updated: $_messages');
      } else {
        _addMessage('Error: No valid songs received after $maxAttempts attempts.', false);
      }
    } else {
      _addMessage('Error: Unable to get EVENT_ID (status: ${response.statusCode}).', false);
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
      backgroundColor: Color.fromARGB(255, 28, 15, 50),
      appBar: AppBar(backgroundColor: Color.fromARGB(255, 28, 15, 50)),
      body: Column(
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
          "Hi Ayushi! You can make your Playlist......",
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
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PlaylistScreen(songs: message.songs!),
                ),
              );
            },
            child: Container(
              height: screenWidth * 0.1,
              width: screenWidth * 0.35,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 246, 42, 147),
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
              color: message.isUser ? Colors.blue : Colors.grey[300],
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
                color: message.isUser ? Colors.white : Colors.black,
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
            child: Icon(Icons.arrow_upward, color: Colors.grey),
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

class PlaylistScreen extends StatelessWidget {
  final List<String> songs;

  PlaylistScreen({required this.songs});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Suggested Playlist")),
      body: ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, index) {
          return ListTile(
            title: Text(songs[index]),
          );
        },
      ),
    );
  }
}
