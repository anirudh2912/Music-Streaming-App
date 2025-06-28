import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import '../../providers/music_player_provider.dart';
import './song_announcer.dart';

class AIDJScreen extends StatefulWidget {
  final String initialMood;
  final String sleepTime;

  const AIDJScreen({
    Key? key,
    required this.initialMood,
    required this.sleepTime,
  }) : super(key: key);

  @override
  _AIDJScreenState createState() => _AIDJScreenState();
}

class _AIDJScreenState extends State<AIDJScreen> {
  bool _isPlayingOrAnnouncing = false;
  final SongAnnouncer _songAnnouncer = SongAnnouncer();
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final List<ChatMessage> _messages = [];
  bool _resizeToAvoidBottomInset = false;
  bool _loading = false;
  String? _latestSuggestedSong;

  final List<String> suggestedMoods = [
    "Feeling nostalgic on a rainy evening",
    "Reminiscing about old memories on a quiet night"
  ];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _resizeToAvoidBottomInset = _focusNode.hasFocus;
      });
    });

    _addMessage(
        "Hi there! I'm your AI DJ. Tell me your mood or which song you'd like to hear today!",
        false);

    String moodPrompt = "I'm feeling ${widget.initialMood.toLowerCase()}";
    _addMessage(moodPrompt, true);
    _sendToAI(moodPrompt);

    _configureSleepTimer(widget.sleepTime);
  }

  void _configureSleepTimer(String sleepTime) {
    final musicPlayerProvider =
        Provider.of<MusicPlayerProvider>(context, listen: false);

    if (sleepTime == 'End of Track') {
      musicPlayerProvider.audioPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          musicPlayerProvider.stopSong();
        }
      });
      return;
    } else if (sleepTime == 'Turn off timer') {
      return;
    }

    int minutes = int.parse(sleepTime.split(' ')[0]);
    Future.delayed(Duration(minutes: minutes), () {
      if (mounted) {
        musicPlayerProvider.stopSong();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Sleep timer ended. Playback paused.")),
        );
      }
    });
  }

  Future<void> _playSongFromFirebase(String songName) async {
    if (_isPlayingOrAnnouncing) return;

    try {
      setState(() {
        _isPlayingOrAnnouncing = true;
      });

      songName = songName.replaceAll('"', '').replaceAll('"', '').trim();
      songName = songName.replaceAll(RegExp(r'[,.!?]$'), '').trim();

      Map<String, String> songNameMap = {
        'Karma': 'Karma Police',
        'Video': 'Video Killed the Radio Star',
        'Kabhi': 'Kabhi Kabhi Aditi',
        'Bling': 'Bling Bang Bang Born',
      };

      songNameMap.forEach((partial, full) {
        if (songName == partial || songName.startsWith('$partial ')) {
          songName = full;
        }
      });

      print('Searching for song with name: $songName');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Finding and preparing: $songName")),
      );

      final QuerySnapshot songQuery = await FirebaseFirestore.instance
          .collection('nfts')
          .where('metadata.name', isEqualTo: songName)
          .limit(1)
          .get();

      DocumentSnapshot? songDocument;
      String correctSongName = songName;

      if (songQuery.docs.isNotEmpty) {
        songDocument = songQuery.docs.first;
      } else {
        final QuerySnapshot fuzzyQuery =
            await FirebaseFirestore.instance.collection('nfts').get();

        for (var doc in fuzzyQuery.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final metadata = data['metadata'] as Map<String, dynamic>;
          String docName = metadata['name'] ?? '';

          if (docName.toLowerCase().contains(songName.toLowerCase()) ||
              songName.toLowerCase().contains(docName.toLowerCase())) {
            songDocument = doc;
            correctSongName = metadata['name'] ?? songName;
            break;
          }
        }
      }

      if (songDocument == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Song '$songName' not found in database")),
        );
        setState(() {
          _isPlayingOrAnnouncing = false;
        });
        return;
      }

      bool announcementComplete =
          await _songAnnouncer.announceSong(context, correctSongName);

      if (announcementComplete) {
        final data = songDocument.data() as Map<String, dynamic>;
        final metadata = data['metadata'] as Map<String, dynamic>;

        String imageUrl = metadata['image'] ?? '';
        String musicFileUrl = data['musicFileUrl'] ?? '';
        String username = data['username'] ?? 'WebSoniX';

        if (imageUrl.startsWith('ipfs://')) {
          imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
        }

        Provider.of<MusicPlayerProvider>(context, listen: false).playSong(
          correctSongName,
          username,
          imageUrl,
          musicFileUrl,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Now playing: $correctSongName")),
        );
      }
    } catch (e) {
      print('Error playing song: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error playing song: $e")),
      );
    } finally {
      setState(() {
        _isPlayingOrAnnouncing = false;
      });
    }
  }

  void _addMessage(String text, bool isUser,
      {String? song, bool isButton = false}) {
    setState(() {
      _messages.add(ChatMessage(
          text: text, isUser: isUser, isButton: isButton, song: song));
    });
  }

  String _cleanResponse(String text) {
    String cleaned = text;
    RegExp unicodeRegExp = RegExp(r'\\u([0-9a-fA-F]{4})');
    cleaned = cleaned.replaceAllMapped(unicodeRegExp, (Match match) {
      int hexValue = int.parse(match.group(1)!, radix: 16);
      return String.fromCharCode(hexValue);
    });

    cleaned = cleaned.replaceAll(RegExp(r'ud83c[a-zA-Z0-9]{4}'), '');
    cleaned = cleaned.replaceAll(RegExp(r'ud83[a-zA-Z0-9]{0,4}'), '');
    cleaned = cleaned.replaceAll(
        RegExp(r'\b[a-zA-Z0-9]{5,7}\b(?!\s*[A-Za-z]{2,})'), '');

    while (cleaned.contains('  ')) {
      cleaned = cleaned.replaceAll('  ', ' ');
    }

    return cleaned.trim();
  }

  Map<String, String> _extractSongSuggestion(String text) {
    String cleanedText = text;
    String songName = '';

    final RegExp exactSongRegex = RegExp(r'\[SONG_SUGGESTION: (.*?)\]');
    final exactMatch = exactSongRegex.firstMatch(cleanedText);

    if (exactMatch != null && exactMatch.group(1) != null) {
      songName = exactMatch.group(1)!;
      cleanedText = cleanedText.replaceAll(exactSongRegex, '').trim();
    } else {
      final RegExp songLabelRegex =
          RegExp(r'SONG_SUGGESTION:\s*([^,\.!?\n]+)', caseSensitive: false);
      final labelMatch = songLabelRegex.firstMatch(cleanedText);

      if (labelMatch != null && labelMatch.group(1) != null) {
        songName = labelMatch.group(1)!.trim();
        cleanedText = cleanedText.replaceAll(songLabelRegex, '').trim();
      } else {
        List<String> songList = [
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

        for (String fullSongName in songList) {
          if (cleanedText.contains(fullSongName)) {
            songName = fullSongName;
            break;
          }
        }

        if (songName.isEmpty) {
          for (String potentialSong in songList) {
            final RegExp songWithQuoteRegex = RegExp(
                RegExp.escape(potentialSong.split(' ')[0]) + r'[^"]*"',
                caseSensitive: false);

            final quoteMatch = songWithQuoteRegex.firstMatch(cleanedText);
            if (quoteMatch != null) {
              for (String fullSong in songList) {
                if (fullSong
                    .toLowerCase()
                    .startsWith(potentialSong.split(' ')[0].toLowerCase())) {
                  songName = fullSong;
                  break;
                }
              }
              break;
            }
          }
        }
      }
    }

    if (songName.isNotEmpty) {
      songName = songName.replaceAll('"', '').replaceAll('"', '').trim();
      songName = songName.replaceAll(RegExp(r'[,.!?]$'), '').trim();
    }

    return {'text': cleanedText, 'song': songName};
  }

  Future<void> _sendToAI(String userInput) async {
    // Updated URL for the new Space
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
          'Authorization':
              'Bearer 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', // New token
        },
        body: json.encode({
          "data": [
            userInput,
            "deepseek-ai/DeepSeek-R1-Distill-Qwen-32B",
            "You are DJ SoniX, an AI DJ who specializes in recommending individual songs based on user mood and responding to music-related queries in a conversational way. IMPORTANT: Only recommend songs from this specific list: Millionaire, As it was, All Black, Bling Bang Bang Born, Video Killed the Radio Star, Karma Police, Nissar, Kabhi Kabhi Aditi, Lucky, Iluminati. Most of the time, just have a fun conversation without suggesting songs. ONLY suggest songs when: 1) The user explicitly mentions emotions or contexts (like 'feeling sad' or 'it's raining'), 2) The user directly asks for music recommendations, or 3) The user requests a specific song. When you do suggest a song, format it exactly like this: [SONG_SUGGESTION: Song Name]. Your personality is upbeat and energetic like a real DJ. NEVER include emojis or unicode characters in your responses as they won't display correctly.",
            600,
            0.5,
            0.7,
          ],
        }),
      );

      print(
          'POST response status: ${response.statusCode}, body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String eventId = data['event_id'];

        final resultResponse = await http.get(
          Uri.parse('$url/$eventId'),
          headers: {
            'Authorization': 'Bearer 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',
          },
        );

        print(
            'GET response status: ${resultResponse.statusCode}, body: ${resultResponse.body}');

        if (resultResponse.statusCode == 200) {
          final resultData = resultResponse.body.split('\n');
          String aiResponse = '';

          for (var line in resultData) {
            if (line.startsWith('data:')) {
              String responseData = line.substring(5).trim();
              try {
                final jsonData = json.decode(responseData);
                if (jsonData is String) {
                  aiResponse = jsonData;
                } else {
                  aiResponse = responseData;
                }
              } catch (e) {
                aiResponse = responseData;
              }
              aiResponse = aiResponse.replaceAll(RegExp(r'\\n'), '\n');
              aiResponse = aiResponse.replaceAll(RegExp(r'\[|\]|\\'), '');
              break;
            }
          }

          if (aiResponse.isNotEmpty) {
            aiResponse = _cleanResponse(aiResponse);
            Map<String, String> processedResponse =
                _extractSongSuggestion(aiResponse);
            String cleanedText = processedResponse['text'] ?? '';
            String suggestedSong = processedResponse['song'] ?? '';

            if (cleanedText.isNotEmpty) {
              _addMessage(cleanedText, false);
            }

            if (suggestedSong.isNotEmpty) {
              _latestSuggestedSong = suggestedSong;
              _addMessage('', false, isButton: true, song: suggestedSong);
            }
          } else {
            _addMessage('Error: No valid response from AI.', false);
          }
        } else if (resultResponse.statusCode == 402) {
          _addMessage(
              'Error: Payment required to access the AI service. Please check your subscription.',
              false);
        } else {
          _addMessage(
              'Error: Unable to get response from result (Status: ${resultResponse.statusCode}).',
              false);
        }
      } else if (response.statusCode == 402) {
        _addMessage(
            'Error: Payment required to access the AI service. Please check your subscription.',
            false);
      } else {
        _addMessage(
            'Error: Unable to get EVENT_ID (Status: ${response.statusCode}).',
            false);
      }
    } catch (e) {
      print('Error in _sendToAI: $e');
      _addMessage(
          'Error: Failed to connect to the AI service. Please try again later.',
          false);
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _handleSubmitted(String text) {
    if (text.trim().isEmpty) return;
    _addMessage(text, true);
    _textController.clear();
    _sendToAI(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: _resizeToAvoidBottomInset,
      appBar: AppBar(
        title: Text(
          "DJ SoniX",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient:
              LinearGradient(colors: [Color(0xff36215A), Color(0xff7447C0)]),
        ),
        child: Column(
          children: [
            Expanded(child: _buildChatArea()),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(color: Colors.pinkAccent),
              ),
            _buildTextComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildChatArea() {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, right: 16, top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.pinkAccent,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.album, color: Colors.black, size: 40),
          ),
          SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: _messages.length,
              padding: EdgeInsets.only(top: 15),
              itemBuilder: (context, index) {
                return _buildChatBubble(_messages[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage message) {
    if (message.isButton && message.song != null) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ElevatedButton.icon(
            onPressed: () {
              _playSongFromFirebase(message.song!);
            },
            icon: Icon(Icons.play_circle_filled, color: Colors.white),
            label: Text(
              "Play ${message.song}",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pinkAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
      );
    } else {
      if (message.text.isEmpty) return SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Align(
          alignment:
              message.isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            decoration: BoxDecoration(
              color: message.isUser ? Colors.pinkAccent : Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75,
            ),
            child: Text(
              message.text,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildTextComposer() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_messages.length <= 2) ...[
            Text(
              "Suggested...",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 10),
            Column(
              children: suggestedMoods
                  .map((mood) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: OutlinedButton(
                          onPressed: () {
                            _textController.text = mood;
                            _handleSubmitted(mood);
                          },
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            '"$mood"',
                            style: TextStyle(
                              color: Colors.white,
                              fontStyle: FontStyle.italic,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
            SizedBox(height: 20),
          ],
          TextField(
            controller: _textController,
            focusNode: _focusNode,
            style: TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Talk to DJ SoniX...",
              hintStyle: TextStyle(color: Colors.white70),
              border: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white),
                borderRadius: BorderRadius.circular(30),
              ),
              suffixIcon: IconButton(
                icon: Icon(Icons.send, color: Colors.pinkAccent),
                onPressed: () => _handleSubmitted(_textController.text),
              ),
            ),
            onSubmitted: _handleSubmitted,
          ),
        ],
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
  final String? song;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.isButton = false,
    this.song,
  });
}
