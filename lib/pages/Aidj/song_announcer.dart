import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SongAnnouncer {
  final FlutterTts flutterTts = FlutterTts();
  bool isInitialized = false;
  bool isAnnouncing = false; // To track if announcement is in progress
  
  // Map of known artists for popular songs
  final Map<String, String> songArtists = {
    'Millionaire': 'Yo Yo Honey Singh',
    'As It Was': 'Harry Styles',
    'All Black': 'Sukhe',
    'Bling Bang Bang Born': 'WebSoniX',
    'Video Killed the Radio Star': 'The Buggles',
    'Karma Police': 'Radiohead',
    'Nissar': 'Local Train',
    'Kabhi Kabhi Aditi': 'A.R. Rahman',
    'Lucky': 'Jason Mraz and Colbie Caillat',
    'Iluminati': 'Nimo'
  };
  
  SongAnnouncer() {
    _initTts();
  }
  
  Future<void> _initTts() async {
    await flutterTts.setLanguage("en-US");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);
    isInitialized = true;
  }
  
  Future<bool> announceSong(BuildContext context, String songName) async {
    // If already announcing, don't start another announcement
    if (isAnnouncing) {
      return false;
    }
    
    isAnnouncing = true;
    
    if (!isInitialized) {
      await _initTts();
    }
    
    try {
      // Show a loading indicator while TTS is preparing
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Preparing to play: $songName"),
          duration: Duration(seconds: 1),
        ),
      );
      
      // Get the artist name or use default
      String artistName = songArtists[songName] ?? 'WebSoniX';
      
      // Get a fun fact about the song
      String funFact = await _getFunFact(songName, artistName);
      
      // Create announcement text
      String announcement = "Now playing $songName by $artistName. $funFact";
      
      // For TTS completion
      bool isCompleted = false;
      
      // Setup completion handler
      flutterTts.setCompletionHandler(() {
        isCompleted = true;
        isAnnouncing = false;
        print("TTS announcement completed");
      });
      
      // Speak the announcement
      await flutterTts.speak(announcement);
      
      // Wait for the TTS to finish before returning
      // Use a timeout just in case the completion handler doesn't fire
      int timeoutCounter = 0;
      while (!isCompleted && timeoutCounter < 100) { // Max 10 seconds
        await Future.delayed(Duration(milliseconds: 100));
        timeoutCounter++;
      }
      
      // If timed out, reset announcing flag
      if (timeoutCounter >= 100) {
        isAnnouncing = false;
      }
      
      return true;
    } catch (e) {
      print("TTS Error: $e");
      isAnnouncing = false;
      return false;
    }
  }
  
  Future<String> _getFunFact(String songName, String artistName) async {
    try {
      // First try to get a fact specifically about the song
      String prompt = """Generate a fun fact about the song '$songName' by $artistName in a single sentence.
      If you don't know about this specific song, share a fun fact about the artist $artistName instead.
      If you don't know about either the song or artist, respond with UNKNOWN_FACT.
      Keep the fact under 15 words and make it exciting for a DJ announcement.""";
      
      final response = await http.post(
        Uri.parse('https://varunpadha-deepseekchat.hf.space/gradio_api/call/chat'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer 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',
        },
        body: json.encode({
          "data": [
            prompt,
            "deepseek-ai/DeepSeek-R1-Distill-Qwen-32B",
            "You are a music expert who shares short, engaging fun facts about songs and artists. Be specific and interesting. If you don't know about a specific song or artist, respond with UNKNOWN_FACT. Keep responses very brief.",
            200, // Max tokens
            0.7, // Temperature
            0.9, // Top-p
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String eventId = data['event_id'];

        // Fetch the result
        final resultResponse = await http.get(
          Uri.parse('https://varunpadha-deepseekchat.hf.space/gradio_api/call/chat/$eventId'),
          headers: {
            'Authorization': 'Bearer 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',
          },
        );

        if (resultResponse.statusCode == 200) {
          final resultData = resultResponse.body.split('\n');
          for (var line in resultData) {
            if (line.startsWith('data:')) {
              String responseData = line.substring(5).trim();
              
              try {
                final jsonData = json.decode(responseData);
                if (jsonData is String) {
                  // Clean up the response
                  String fact = jsonData
                      .replaceAll(RegExp(r'\\n'), ' ')
                      .replaceAll(RegExp(r'\[|\]|\\'), '')
                      .trim();
                  
                  // Clean any strange unicode or artifacts
                  fact = _cleanResponse(fact);
                  
                  // Check if the AI indicated it doesn't know
                  if (fact.contains("UNKNOWN_FACT")) {
                    // Return a random music fact instead
                    return _getRandomMusicFact();
                  }
                  
                  return fact;
                }
              } catch (e) {
                // If parsing fails, return a random fact
                return _getRandomMusicFact();
              }
            }
          }
        }
      }
      
      // If we got here, something went wrong with the API call
      return _getRandomMusicFact();
      
    } catch (e) {
      print("Error getting fun fact: $e");
      return _getRandomMusicFact();
    }
  }
  
  String _getRandomMusicFact() {
    // List of interesting random music facts
    List<String> defaultFacts = [
      "Did you know the average song length has decreased in the streaming era?",
      "The longest recorded song is over 13 hours long!",
      "Most hit songs follow a simple four-chord progression.",
      "Humans can recognize familiar songs in just 0.3 seconds.",
      "The first music streaming service launched in 1993.",
      "The highest-selling album of all time is Michael Jackson's Thriller.",
      "The term 'earworm' describes songs that get stuck in your head.",
      "Listening to music releases dopamine, similar to eating chocolate.",
      "Musicians have a different brain structure than non-musicians.",
      "Most people stop discovering new music after age 30.",
      "The most expensive instrument ever sold was a Stradivarius violin for \$16 million.",
      "Your heartbeat naturally syncs with the rhythm of music you're listening to.",
      "The quietest room in the world is so silent you can hear your own blood flowing.",
      "The first-ever music video was made in 1894, long before MTV existed.",
      "Singing in a group synchronizes heartbeats of choir members.",
    ];
    
    // Return a random fact from the default list
    defaultFacts.shuffle();
    return defaultFacts.first;
  }
  
  // Function to clean response of special characters and codes
  String _cleanResponse(String text) {
    String cleaned = text;
    
    // Handle explicit unicode escapes
    RegExp unicodeRegExp = RegExp(r'\\u([0-9a-fA-F]{4})');
    cleaned = cleaned.replaceAllMapped(unicodeRegExp, (Match match) {
      int hexValue = int.parse(match.group(1)!, radix: 16);
      return String.fromCharCode(hexValue);
    });
    
    // Handle encoded text patterns
    cleaned = cleaned.replaceAll(RegExp(r'ud83c[a-zA-Z0-9]{4}'), '');
    cleaned = cleaned.replaceAll(RegExp(r'ud83[a-zA-Z0-9]{0,4}'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\b[a-zA-Z0-9]{5,7}\b(?!\s*[A-Za-z]{2,})'), '');
    
    // Clean up spacing
    while (cleaned.contains('  ')) {
      cleaned = cleaned.replaceAll('  ', ' ');
    }
    
    return cleaned.trim();
  }
  
  // Stop TTS if needed
  Future<void> stop() async {
    await flutterTts.stop();
    isAnnouncing = false;
  }
  
  // Clean up resources
  void dispose() {
    flutterTts.stop();
    isAnnouncing = false;
  }
}