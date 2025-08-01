import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:websonix/providers/music_player_provider.dart';
import 'package:websonix/providers/nft_provider.dart';

class SongAnnouncer {
  final FlutterTts flutterTts = FlutterTts();
  final MusicPlayerProvider? _musicPlayerProvider;
  final NftProvider? _nftProvider; // Added to access NFT data
  bool isAnnouncing = false;
  bool isInitialized = false;
  bool _wasPlaying = false;
  
  // Callback for when announcement is complete
  final Function()? onAnnouncementComplete;

  SongAnnouncer({
    MusicPlayerProvider? musicPlayerProvider,
    NftProvider? nftProvider, // Added parameter for NFT provider
    this.onAnnouncementComplete,
  })  : _musicPlayerProvider = musicPlayerProvider,
        _nftProvider = nftProvider {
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
    if (isAnnouncing) {
      return false;
    }
    isAnnouncing = true;

    if (!isInitialized) {
      await _initTts();
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Preparing to play: $songName"),
          duration: Duration(seconds: 1),
        ),
      );

      // Pause any currently playing music
      _wasPlaying = _musicPlayerProvider?.isPlaying ?? false;
      if (_wasPlaying) {
        debugPrint('Pausing music for announcement');
        await _musicPlayerProvider?.pauseSong();
        // Add a small delay to ensure the music has time to pause
        await Future.delayed(const Duration(milliseconds: 300));
      }

      // Get artist name from NFT data
      String artistName = 'WebSoniX'; // Default fallback
      if (_nftProvider != null && _nftProvider!.nfts.isNotEmpty) {
        final nft = _nftProvider!.nfts.firstWhere(
          (nft) => (nft['metadata']?['name']?.toString().trim() ?? nft['name']?.toString().trim()) == songName,
          orElse: () => <String, dynamic>{},
        );
        if (nft.isNotEmpty) {
          artistName = nft['username'] ?? nft['metadata']?['properties']?['artist'] ?? 'WebSoniX';
        }
      }

      String funFact = await _getFunFact(songName, artistName);
      String announcement = "Now playing $songName by $artistName. $funFact";

      bool isCompleted = false;
      bool hasError = false;

      flutterTts.setCompletionHandler(() {
        isCompleted = true;
        isAnnouncing = false;
        print("TTS announcement completed");
        
        // Notify that announcement is complete
        onAnnouncementComplete?.call();
        
        // Don't resume previous song here - let the calling code handle playback of new song
      });

      flutterTts.setErrorHandler((error) {
        print("TTS Error: $error");
        hasError = true;
        isAnnouncing = false;
        // Notify that announcement is complete even if it failed
        onAnnouncementComplete?.call();
      });

      await flutterTts.speak(announcement);

      // Wait for TTS to complete or timeout after 30 seconds
      int timeoutCounter = 0;
      while (!isCompleted && !hasError && timeoutCounter < 300) { // 30 second timeout
        await Future.delayed(Duration(milliseconds: 100));
        timeoutCounter++;
      }

      if (timeoutCounter >= 300) {
        print("TTS announcement timed out");
        await flutterTts.stop();
        // Notify that announcement is complete (timed out)
        onAnnouncementComplete?.call();
      }

      isAnnouncing = false;
      return isCompleted && !hasError;
    } catch (e) {
      print("TTS Error: $e");
      isAnnouncing = false;
      // Notify that announcement is complete (error case)
      onAnnouncementComplete?.call();
      return false;
    }
  }

  Future<String> _getFunFact(String songName, String artistName) async {
    try {
      print("Getting fun fact for: $songName by $artistName");

      final endpoint =
          'https://Ministral-3B-yccpo.eastus2.models.ai.azure.com/v1/chat/completions';
      final apiKey = dotenv.env['AZURE_INFERENCE_CREDENTIAL'];

      String prompt = """
      Generate a fun fact about the song '$songName' by $artistName in a single sentence.
      If you don't know about this specific song, share a fun fact about the artist $artistName instead.
      If you don't know about either the song or artist, provide a completely random, interesting music-related fact.
      Keep the fact under 20 words and make it exciting for a DJ announcement.
      """;

      print("Sending Azure API request with prompt: $prompt");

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
                  "You are a music expert providing ONLY brief, exciting facts for DJ announcements. Respond with JUST the fun fact as a single sentence under 20 words. Do not include any explanations or thinking process."
            },
            {"role": "user", "content": prompt}
          ],
          "max_tokens": 100,
          "temperature": 0.7,
          "top_p": 0.9
        }),
      );

      print("Azure API response status code: ${response.statusCode}");
      print("Azure API response body: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final aiResponse = data['choices'][0]['message']['content'];
        if (aiResponse != null && aiResponse.isNotEmpty) {
          String fact = aiResponse.trim();
          print("Successfully extracted fact: $fact");
          return fact;
        }
      }

      // If no valid fact is found, use fallback
      List<String> fallbackFacts = [
        "The most streamed song ever has over 3 billion plays online.",
        "Mozart could write entire symphonies in his head before noting them down.",
        "The longest recorded concert lasted over 453 hours.",
        "Vinyl records sales have increased by over 1000% since 2006.",
        "More music was made in 2023 than in the entire 20th century combined.",
        "The human brain processes music in multiple regions simultaneously.",
        "The world's largest drum is over 18 feet in diameter.",
        "Some musicians can identify notes perfectly without any reference pitch.",
        "The vibrations from bass music can actually help strengthen your bones."
      ];

      fallbackFacts.shuffle();
      String randomFact = fallbackFacts.first;
      print("Using fallback fact: $randomFact");
      return randomFact;
    } catch (e) {
      print("Top-level error in _getFunFact: $e");
      return "The average person listens to over 13 years of music in their lifetime!";
    }
  }

  Future<void> stop() async {
    await flutterTts.stop();
    isAnnouncing = false;
  }

  void dispose() {
    flutterTts.stop();
    isAnnouncing = false;
  }
}