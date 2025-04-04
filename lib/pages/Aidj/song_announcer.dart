import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SongAnnouncer {
  final FlutterTts flutterTts = FlutterTts();
  bool isInitialized = false;
  bool isAnnouncing = false;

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

      String artistName = songArtists[songName] ?? 'WebSoniX';
      String funFact = await _getFunFact(songName, artistName);
      String announcement = "Now playing $songName by $artistName. $funFact";

      bool isCompleted = false;

      flutterTts.setCompletionHandler(() {
        isCompleted = true;
        isAnnouncing = false;
        print("TTS announcement completed");
      });

      await flutterTts.speak(announcement);

      int timeoutCounter = 0;
      while (!isCompleted && timeoutCounter < 100) {
        await Future.delayed(Duration(milliseconds: 100));
        timeoutCounter++;
      }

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
      String prompt = """
      Generate a fun fact about the song '$songName' by $artistName in a single sentence.
      If you don't know about this specific song, share a fun fact about the artist $artistName instead.
      If you don't know about either the song or artist, provide a completely random, interesting music-related fact.
      Keep the fact under 20 words and make it exciting for a DJ announcement.
      """;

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
            "You are a music expert who shares short, engaging fun facts about songs, artists, and general music information. Be specific and interesting. If you don't know about a specific song or artist, provide a completely random music fact. If you absolutely cannot find any relevant information, respond with UNKNOWN_FACT. Keep responses very brief.",
            200,
            0.7,
            0.9,
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String eventId = data['event_id'];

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
                  String fact = jsonData
                      .replaceAll(RegExp(r'\\n'), ' ')
                      .replaceAll(RegExp(r'\[|\]|\\'), '')
                      .trim();

                  fact = _cleanResponse(fact);

                  if (fact.contains("UNKNOWN_FACT")) {
                    // Try getting a completely random fact from the AI again.
                    return await _getCompletelyRandomMusicFact();
                  }

                  return fact;
                }
              } catch (e) {
                // If parsing fails, try getting a completely random fact.
                return await _getCompletelyRandomMusicFact();
              }
            }
          }
        }
      }

      // If we got here, something went wrong with the API call
      return await _getCompletelyRandomMusicFact();

    } catch (e) {
      print("Error getting fun fact: $e");
      return await _getCompletelyRandomMusicFact();
    }
  }

  Future<String> _getCompletelyRandomMusicFact() async {
    try {
      String prompt = """
      Provide a completely random and interesting music-related fact in a single sentence.
      Keep the fact under 15 words and make it exciting for a DJ announcement.
      """;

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
            "You are a music expert who provides completely random and interesting music-related facts in a single sentence. Keep responses very brief.",
            200,
            0.7,
            0.9,
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String eventId = data['event_id'];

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
                  String fact = jsonData
                      .replaceAll(RegExp(r'\\n'), ' ')
                      .replaceAll(RegExp(r'\[|\]|\\'), '')
                      .trim();

                  fact = _cleanResponse(fact);
                  return fact;
                }
              } catch (e) {
                return "Failed to get music fact.";
              }
            }
          }
        }
      }
      return "Failed to get music fact.";
    } catch (e) {
      print("Error getting random music fact: $e");
      return "Failed to get music fact.";
    }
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
    cleaned = cleaned.replaceAll(RegExp(r'\b[a-zA-Z0-9]{5,7}\b(?!\s*[A-Za-z]{2,})'), '');

    while (cleaned.contains('  ')) {
      cleaned = cleaned.replaceAll('  ', ' ');
    }

    return cleaned.trim();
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