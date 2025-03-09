import 'package:flutter/material.dart';
import 'package:websonix/pages/prompttp/view_playlist_from_prompt.dart';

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

class PromptToPlaylist extends StatefulWidget {
  const PromptToPlaylist({super.key});

  @override
  PromptToPlaylistState createState() => PromptToPlaylistState();
}

class PromptToPlaylistState extends State<PromptToPlaylist> {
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
      // Don't change to chat UI here
    });
  }

  // Add a new message to the chat
  void _addMessage(String text, bool isUser, {bool isButton = false}) {
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: isUser,
        isButton: isButton,
      ));
      // Show chat UI when there are messages
      _showChatUI = true;
    });
  }

  // Handle sending a message
  void _handleSubmitted(String text) {
    if (text.trim().isEmpty) return;

    // Add user message
    _addMessage(text, true);
    _textController.clear();

    // Simulate a response
    Future.delayed(Duration(milliseconds: 500), () {
      _addMessage(
          "Thanks for sharing! I'll create a playlist based on your input.",
          false);
      _addMessage("", false, isButton: true);
    });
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
        _buildSuggestionContainer(
            "Feeling Nostalgic on a rainy evening", screenWidth),
        SizedBox(height: screenHeight * 0.01),
        _buildSuggestionContainer(
            "Feeling Nostalgic on a rainy evening", screenWidth),
        SizedBox(height: screenHeight * 0.02),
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
                  builder: (context) => ViewPlaylistFromPrompt(),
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
                  "View Playlist",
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
                  builder: (context) => ViewPlaylistFromPrompt(),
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

  ChatMessage({required this.text, required this.isUser, this.isButton = false});
}