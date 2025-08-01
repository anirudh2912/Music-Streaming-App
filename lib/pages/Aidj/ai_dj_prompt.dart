import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import '../../providers/music_player_provider.dart';
import './song_announcer.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../services/cosmos_rest_service.dart';
import '../../providers/nft_provider.dart';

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
  late final SongAnnouncer _songAnnouncer;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final List<ChatMessage> _messages = [];
  bool _resizeToAvoidBottomInset = false;
  bool _loading = false;
  String? _latestSuggestedSong;
  final CosmosRestService _cosmosService = CosmosRestService();

  final List<String> suggestedMoods = [
    "Feeling nostalgic on a rainy evening",
    "Reminiscing about old memories on a quiet night"
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize SongAnnouncer with MusicPlayerProvider and NftProvider
    final musicPlayerProvider = Provider.of<MusicPlayerProvider>(context, listen: false);
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    _songAnnouncer = SongAnnouncer(
      musicPlayerProvider: musicPlayerProvider,
      nftProvider: nftProvider,
      onAnnouncementComplete: _playAnnouncedSong,
    );
  }
  
  // This will be called after the announcement is complete
  void _playAnnouncedSong() {
    if (_latestSuggestedSong != null) {
      final musicPlayerProvider = Provider.of<MusicPlayerProvider>(context, listen: false);
      final nftProvider = Provider.of<NftProvider>(context, listen: false);
      
      // Get the song details from NFT data
      final nft = nftProvider.nfts.firstWhere(
        (nft) => (nft['metadata']?['name']?.toString().trim() ?? nft['name']?.toString().trim()) == _latestSuggestedSong,
        orElse: () => <String, dynamic>{},
      );
      if (nft.isNotEmpty) {
        final songName = nft['metadata']?['name'] ?? nft['name'] ?? _latestSuggestedSong!;
        final artistName = nft['username'] ?? nft['metadata']?['properties']?['artist'] ?? 'WebSoniX';
        final imageUrl = nft['metadata']?['image'] ?? nft['image'] ?? '';
        final musicFileUrl = nft['musicFileUrl'] ?? nft['metadata']?['properties']?['Song_url'] ?? '';

        // Play the song
        musicPlayerProvider.playSong(
          songName,
          artistName,
          imageUrl,
          musicFileUrl,
        );
      }
      
      _latestSuggestedSong = null; // Reset after playing
    }
  }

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

  Future<void> _playSongFromCosmosDb(String songName) async {
    if (_isPlayingOrAnnouncing) return;

    try {
      setState(() {
        _isPlayingOrAnnouncing = true;
      });

      songName = songName.replaceAll('"', '').replaceAll('"', '').trim();
      songName = songName.replaceAll(RegExp(r'[,.!?]$'), '').trim();

      print('Searching for song with name: $songName');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Finding and preparing: $songName")),
      );

      final List<Map<String, dynamic>> songDocuments =
          await _cosmosService.find('nfts', {'metadata.name': songName});

      Map<String, dynamic>? songDocument;
      String correctSongName = songName;

      if (songDocuments.isNotEmpty) {
        songDocument = songDocuments.first;
      } else {
        final List<Map<String, dynamic>> fuzzyDocuments =
            await _cosmosService.find('nfts', {});

        for (var doc in fuzzyDocuments) {
          final data = doc['metadata'] as Map<String, dynamic>;
          final metadata = data['name'] ?? '';

          if (metadata.toLowerCase().contains(songName.toLowerCase()) ||
              songName.toLowerCase().contains(metadata.toLowerCase())) {
            songDocument = doc;
            correctSongName = metadata;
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

      // Extract song details
      final data = songDocument['metadata'] as Map<String, dynamic>;
      String imageUrl = data['image'] ?? songDocument['image'] ?? '';
      String musicFileUrl = songDocument['musicFileUrl'] ?? data['properties']?['Song_url'] ?? '';
      String username = songDocument['username'] ?? data['properties']?['artist'] ?? 'WebSoniX';

      if (imageUrl.startsWith('ipfs://')) {
        imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
      }

      // Store the song to play after announcement
      _latestSuggestedSong = correctSongName;
      
      // Start the announcement - playback will be triggered by the onAnnouncementComplete callback
      await _songAnnouncer.announceSong(context, correctSongName);
      
      setState(() {
        _isPlayingOrAnnouncing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Now playing: $correctSongName")),
      );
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

  // UPDATED: Modified to always return a song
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
        final nftProvider = Provider.of<NftProvider>(context, listen: false);
        final availableSongs = nftProvider.nfts.map((nft) {
          String? songName;
          if (nft['metadata'] != null && nft['metadata']['name'] != null) {
            songName = nft['metadata']['name'].toString().trim();
          } else if (nft['name'] != null) {
            songName = nft['name'].toString().trim();
          }
          return songName;
        }).whereType<String>().toSet().toList();

        for (String fullSongName in availableSongs) {
          if (cleanedText.contains(fullSongName)) {
            songName = fullSongName;
            break;
          }
        }

        if (songName.isEmpty) {
          for (String potentialSong in availableSongs) {
            final RegExp songWithQuoteRegex = RegExp(
                RegExp.escape(potentialSong.split(' ')[0]) + r'[^"]*"',
                caseSensitive: false);

            final quoteMatch = songWithQuoteRegex.firstMatch(cleanedText);
            if (quoteMatch != null) {
              for (String fullSong in availableSongs) {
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

        // NEW: Fallback - if no song was found, pick a random one
        if (songName.isEmpty && availableSongs.isNotEmpty) {
          songName = availableSongs[DateTime.now().millisecond % availableSongs.length];
          print('No song detected in AI response, using fallback: $songName');
        }
      }
    }

    if (songName.isNotEmpty) {
      songName = songName.replaceAll('"', '').replaceAll('"', '').trim();
      songName = songName.replaceAll(RegExp(r'[,.!?]$'), '').trim();
    }

    return {'text': cleanedText, 'song': songName};
  }

  // UPDATED: Modified AI prompt to always suggest songs
  Future<void> _sendToAI(String userInput) async {
    final endpoint =
        'https://Ministral-3B-yccpo.eastus2.models.ai.azure.com/v1/chat/completions';

    final apiKey = dotenv.env['AZURE_INFERENCE_CREDENTIAL'];

    setState(() {
      _loading = true;
    });

    try {
      final nftProvider = Provider.of<NftProvider>(context, listen: false);
      final availableSongs = nftProvider.nfts.map((nft) {
        String? songName;
        if (nft['metadata'] != null && nft['metadata']['name'] != null) {
          songName = nft['metadata']['name'].toString().trim();
        } else if (nft['name'] != null) {
          songName = nft['name'].toString().trim();
        }
        return songName;
      }).whereType<String>().toSet().toList();
      final songList = availableSongs.join(', ');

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
                  "You are DJ SoniX, an AI DJ who specializes in recommending individual songs based on user mood and responding to music-related queries in a conversational way. IMPORTANT: Only recommend songs from this specific list: $songList. **YOU MUST ALWAYS suggest exactly one song with every single response.** Even for casual conversation, pick a song that matches the vibe or context. When you suggest a song, format it exactly like this: [SONG_SUGGESTION: Song Name]. Your personality is upbeat and energetic like a real DJ. NEVER include emojis or unicode characters in your responses as they won't display correctly. Always end your response with a song suggestion - NO EXCEPTIONS."
            },
            {
              "role": "user", 
              "content": "$userInput. Please respond and recommend a song from the available list."
            }
          ],
          "max_tokens": 2048,
          "temperature": 0.8,
          "top_p": 0.1
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final aiResponse = data['choices'][0]['message']['content'];
        if (aiResponse != null && aiResponse.isNotEmpty) {
          final cleaned = _cleanResponse(aiResponse);
          final processedResponse = _extractSongSuggestion(cleaned);
          final cleanedText = processedResponse['text'] ?? '';
          final suggestedSong = processedResponse['song'] ?? '';

          if (cleanedText.isNotEmpty) {
            _addMessage(cleanedText, false);
          }

          // UPDATED: Always add a song button - with emergency fallback
          if (suggestedSong.isNotEmpty) {
            _latestSuggestedSong = suggestedSong;
            _addMessage('', false, isButton: true, song: suggestedSong);
          } else {
            // Emergency fallback - should rarely happen with updated prompt
            print('Emergency fallback triggered - AI didn\'t suggest a song');
            _addMessage("Let me pick a perfect song for you!", false);
            final nftProvider = Provider.of<NftProvider>(context, listen: false);
            if (nftProvider.nfts.isNotEmpty) {
              final randomSong = nftProvider.nfts.first['metadata']?['name'] ?? 
                                nftProvider.nfts.first['name'] ?? 'Default Song';
              _latestSuggestedSong = randomSong;
              _addMessage('', false, isButton: true, song: randomSong);
            }
          }
        } else {
          _addMessage('Error: No valid response from AI.', false);
        }
      } else {
        print('Error response: ${response.statusCode} - ${response.body}');
        _addMessage('Error: ${response.statusCode} - ${response.body}', false);
      }
    } catch (e) {
      print('Network error: $e');
      _addMessage('Error: $e', false);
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
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF3A1100), // Top color
              Color(0xFF000000), // Bottom color
            ],
          ),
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
            SizedBox(height: 80),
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
              color: Color(0xFFEC8136), // Updated to Figma orange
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
              _playSongFromCosmosDb(message.song!);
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
              backgroundColor: Colors.white24, // Match DJ message bubble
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
              color: message.isUser ? Color(0xFFEC8136) : Colors.white24,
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
                icon: Icon(Icons.send, color: Color(0xFFEC8136)), // Updated to Figma orange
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
