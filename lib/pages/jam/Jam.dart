import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'dart:async';
import 'MusicBotService.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class AudioRoomScreen extends StatefulWidget {
  const AudioRoomScreen({Key? key}) : super(key: key);

  @override
  State<AudioRoomScreen> createState() => _AudioRoomScreenState();
}

class _AudioRoomScreenState extends State<AudioRoomScreen> {
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  // Create a room and start the audio stream as host
  Future<void> _createAudioRoom() async {
    if (_roomController.text.trim().isEmpty) return;
    setState(() => isCreatingRoom = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      // Create a room document in Firestore with minimal information
      final cosmos = CosmosRestService();
      final roomDoc = {
        'name': _roomController.text.trim(),
        'hostName': user.displayName ?? 'Anonymous',
        'hostId': user.uid,
        'isActive': true,
        'viewerCount': 0,
        'createdAt': DateTime.now().toIso8601String(),
        'songTitle': 'Millionaire',
        'songUrl':
            'https://websonix.blob.core.windows.net/websonix/musicuploaded/undefined/songs/Millionaire.mp3',
      };
      final insertResult = await cosmos.insertOne('audio_rooms', roomDoc);
      final roomId = insertResult['insertedId'].toString();

      // Use the connected Stream Video client
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomId,
      );

      // Set call options for the host (enable microphone but disable camera)
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone:
            stream_video.TrackOption.enabled(), // Enable microphone for host
      );

      // Setup permission handler
      call.onPermissionRequest = (permissionRequest) {
        debugPrint('Permission requested: ${permissionRequest.permissions}');
        // Grant ALL permissions immediately
        call.grantPermissions(
          userId: permissionRequest.user.id,
          permissions: permissionRequest.permissions.toList(),
        );
      };

      final result = await call.getOrCreate();
      if (result.isSuccess) {
        await call.join();

        // Create and initialize the music bot service
        Future.delayed(Duration(seconds: 10), () async {
          // Create and initialize the music bot service
          final songUrl =
              'https://websonix.blob.core.windows.net/websonix/musicuploaded/undefined/songs/Millionaire.mp3';
          final botService = MusicBotService(roomId: roomId, songUrl: songUrl);
          await botService.initialize();
        });

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AudioStreamView(
              audioCall: call,
              roomId: roomId,
              isHost: true,
            ),
          ),
        );
      } else {
        debugPrint('Failed to create audio room: ${result.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Failed to create audio room: ${result.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error creating audio room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating audio room: $e')));
    } finally {
      if (mounted) setState(() => isCreatingRoom = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Audio Rooms")),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchActiveRooms(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snapshot.data!;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _roomController,
                  decoration: const InputDecoration(
                    hintText: "Enter Music Room Name",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: isCreatingRoom ? null : _createAudioRoom,
                child: isCreatingRoom
                    ? const CircularProgressIndicator()
                    : const Text("Create Music Room"),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    final room = rooms[index];
                    return ListTile(
                      title: Text(room['name']),
                      subtitle: Text("Host: ${room['hostName']}"),
                      trailing: ElevatedButton(
                        onPressed: () async {
                          // Join the audio room
                          final client = stream_video.StreamVideo.instance;
                          final call = client.makeCall(
                            callType: stream_video.StreamCallType.audioRoom(),
                            id: room['_id'].toString(),
                          );

                          // Enable microphone for participants but initially set to disabled
                          call.connectOptions = stream_video.CallConnectOptions(
                            camera: stream_video.TrackOption.disabled(),
                            microphone: stream_video.TrackOption
                                .disabled(), // Initially disabled for participants
                          );

                          // Set up permission request handler
                          call.onPermissionRequest = (permissionRequest) {
                            debugPrint(
                                'Permission requested: ${permissionRequest.permissions}');
                            // Auto-grant permissions when requested
                            call.grantPermissions(
                              userId: permissionRequest.user.id,
                              permissions:
                                  permissionRequest.permissions.toList(),
                            );
                          };

                          final joinResult = await call.join();
                          if (joinResult.isSuccess) {
                            // Update listener count
                            final cosmos = CosmosRestService();
                            await cosmos.updateOne(
                              'audio_rooms',
                              room['_id'].toString(),
                              {
                                r'$inc': {'viewerCount': 1}
                              },
                            );

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AudioStreamView(
                                  audioCall: call,
                                  roomId: room['_id'].toString(),
                                  isHost: false,
                                ),
                              ),
                            );
                          } else {
                            debugPrint(
                                'Failed to join audio room: ${joinResult.toString()}');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Failed to join audio room: ${joinResult.toString()}')),
                            );
                          }
                        },
                        child: const Text("Join"),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AudioStreamView extends StatefulWidget {
  final stream_video.Call audioCall;
  final String roomId;
  final bool isHost;

  const AudioStreamView({
    Key? key,
    required this.audioCall,
    required this.roomId,
    required this.isHost,
  }) : super(key: key);

  @override
  State<AudioStreamView> createState() => _AudioStreamViewState();
}

class _AudioStreamViewState extends State<AudioStreamView> {
  bool _isMicEnabled = false;
  bool _isPlaying = true;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration =
      const Duration(minutes: 3, seconds: 45); // Default duration
  Map<String, dynamic>? _roomInfo;
  String _songTitle = 'Millionaire';

  // Custom event subscriptions
  late final StreamSubscription _songUpdateSubscription;

  @override
  void initState() {
    super.initState();
    _checkMicrophoneStatus();
    _fetchRoomInfo();

    // Set up the permission request handler
    widget.audioCall.onPermissionRequest = (permissionRequest) {
      debugPrint(
          'Permission requested in AudioStreamView: ${permissionRequest.permissions}');
      // Auto-grant permissions when requested
      widget.audioCall.grantPermissions(
        userId: permissionRequest.user.id,
        permissions: permissionRequest.permissions.toList(),
      );
    };

    // Set up event listener for song progress updates
    _setupEventListener();
  }

  Future<void> _fetchRoomInfo() async {
    final cosmos = CosmosRestService();
    final docs = await cosmos.find('audio_rooms', {'_id': widget.roomId});
    if (docs.isNotEmpty) {
      final room = docs.first;
      setState(() {
        _roomInfo = room;
        _songTitle = room['songTitle'] ?? 'Millionaire';
        if (room.containsKey('songDuration')) {
          _totalDuration =
              Duration(milliseconds: room['songDuration'] ?? 225000);
        }
      });
    }
  }

  void _setupEventListener() {
    _songUpdateSubscription = widget.audioCall.callEvents.listen((event) {
      if (mounted &&
          event is stream_video.StreamCallCustomEvent &&
          event.eventType == 'songUpdate') {
        final data = event.custom;
        // Check that data is non-null and a Map<String, dynamic>
        if (data != null && data is Map<String, dynamic>) {
          setState(() {
            _isPlaying = (data['isPlaying'] as bool?) ?? true;
            _currentPosition =
                Duration(milliseconds: (data['position'] as int?) ?? 0);
            _totalDuration =
                Duration(milliseconds: (data['duration'] as int?) ?? 225000);
          });
        }
      }
    });
  }

  void _checkMicrophoneStatus() async {
    // Check if mic is enabled and update the UI state
    final localParticipant = widget.audioCall.state.value.localParticipant;
    setState(() {
      _isMicEnabled = localParticipant?.audioTrack?.muted == false;
    });

    // Listen for changes in the call state
    widget.audioCall.state.listen((callState) {
      if (mounted) {
        setState(() {
          _isMicEnabled =
              callState.localParticipant?.audioTrack?.muted == false;
        });
      }
    });
  }

  Future<void> _toggleMicrophone() async {
    try {
      if (!_isMicEnabled) {
        // Request permissions first
        final capabilities = [
          stream_video.CallPermission.sendAudio,
        ];

        try {
          await widget.audioCall.requestPermissions(capabilities);
          debugPrint('Audio permissions requested');
        } catch (e) {
          debugPrint('Error requesting permissions: $e');
          // Continue anyway, as we might already have permissions
        }

        // Now try to enable the microphone
        await widget.audioCall.setMicrophoneEnabled(enabled: true);
        debugPrint('Microphone enabled');
      } else {
        await widget.audioCall.setMicrophoneEnabled(enabled: false);
        debugPrint('Microphone disabled');
      }

      // Update the state
      setState(() {
        _isMicEnabled = !_isMicEnabled;
      });
    } catch (e) {
      debugPrint('Error toggling microphone: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling microphone: $e')));
    }
  }

  // Send a control command to the bot
  Future<void> _sendBotCommand(String command,
      {Map<String, dynamic>? payload}) async {
    try {
      final Map<String, dynamic> commandData = {
        'command': command,
        'roomId': widget.roomId,
      };

      if (payload != null) {
        commandData.addAll(payload);
      }

      // Convert Map<String, dynamic> to Map<String, Object>
      final Map<String, Object> objectData =
          Map<String, Object>.from(commandData);

      await widget.audioCall.sendCustomEvent(
        eventType: "botControl",
        custom: objectData,
      );

      // Update UI state immediately for responsive feel
      if (command == 'play') {
        setState(() => _isPlaying = true);
      } else if (command == 'pause') {
        setState(() => _isPlaying = false);
      } else if (command == 'seek') {
        setState(() => _currentPosition =
            Duration(milliseconds: payload?['position'] ?? 0));
      }
    } catch (e) {
      debugPrint('Error sending bot command: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error controlling playback: $e')));
    }
  }

  Future<void> _togglePlayPause() async {
    if (widget.isHost) {
      await _sendBotCommand(_isPlaying ? 'pause' : 'play');
    }
  }

  Future<void> _seekTo(Duration position) async {
    if (widget.isHost) {
      await _sendBotCommand('seek',
          payload: {'position': position.inMilliseconds});
    }
  }

  @override
  Future<void> dispose() async {
    // Cancel event subscriptions
    _songUpdateSubscription.cancel();

    // For listeners, decrement viewer count when leaving
    final cosmos = CosmosRestService();
    if (!widget.isHost) {
      await cosmos.updateOne(
        'audio_rooms',
        widget.roomId,
        {
          r'$inc': {'viewerCount': -1}
        },
      ).catchError((error) {
        debugPrint('Error updating viewer count: $error');
      });
    } else {
      // For host, check if listeners remain
      final docs = await cosmos.find('audio_rooms', {'_id': widget.roomId});
      if (docs.isNotEmpty) {
        final room = docs.first;
        final viewerCount = room['viewerCount'] ?? 0;
        if (viewerCount <= 0) {
          await cosmos.updateOne(
            'audio_rooms',
            widget.roomId,
            {
              r'$set': {'isActive': false}
            },
          ).catchError((error) {
            debugPrint('Error updating room status: $error');
          });
          // Send stop command to the bot
          _sendBotCommand('stop');
        }
      }
    }

    super.dispose();
  }

  String _formatTime(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.isHost ? "Music Room (Host)" : "Music Room (Listener)"),
        actions: [
          // Add microphone toggle button in AppBar
          IconButton(
            icon: Icon(_isMicEnabled ? Icons.mic : Icons.mic_off),
            color: _isMicEnabled ? Colors.green : Colors.red,
            onPressed: _toggleMicrophone,
          ),
          IconButton(
            icon: Icon(widget.isHost ? Icons.call_end : Icons.exit_to_app),
            color: widget.isHost ? Colors.red : null,
            onPressed: () async {
              // If host, send stop command to bot
              if (widget.isHost) {
                await _sendBotCommand('stop');
              }

              // Leave the call
              await widget.audioCall.leave();

              if (widget.isHost) {
                // Host is leaving, check if listeners remain
                final cosmos = CosmosRestService();
                final docs =
                    await cosmos.find('audio_rooms', {'_id': widget.roomId});
                if (docs.isNotEmpty) {
                  final room = docs.first;
                  final viewerCount = room['viewerCount'] ?? 0;
                  if (viewerCount <= 0) {
                    await cosmos.updateOne(
                      'audio_rooms',
                      widget.roomId,
                      {
                        r'$set': {'isActive': false}
                      },
                    ).catchError((error) {
                      debugPrint('Error updating room status: $error');
                    });
                  } else {
                    await cosmos.updateOne(
                      'audio_rooms',
                      widget.roomId,
                      {
                        r'$set': {'hostLeft': true}
                      },
                    ).catchError((error) {
                      debugPrint('Error updating hostLeft status: $error');
                    });
                  }
                }
              }

              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Audio Player UI
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.black87,
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10.0,
                  spreadRadius: 2.0,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Song title
                Text(
                  "Now Playing: $_songTitle",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),

                // Album art placeholder
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.music_note,
                    size: 100,
                    color: Colors.grey[400],
                  ),
                ),
                const SizedBox(height: 20),

                // Progress bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _formatTime(_currentPosition),
                      style: TextStyle(color: Colors.white),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: Colors.blue,
                          inactiveTrackColor: Colors.grey[800],
                          thumbColor: Colors.blue,
                          thumbShape:
                              RoundSliderThumbShape(enabledThumbRadius: 8.0),
                          overlayShape:
                              RoundSliderOverlayShape(overlayRadius: 16.0),
                        ),
                        child: Slider(
                          value: _currentPosition.inSeconds.toDouble(),
                          min: 0.0,
                          max: _totalDuration.inSeconds.toDouble() > 0
                              ? _totalDuration.inSeconds.toDouble()
                              : 1.0,
                          onChanged: widget.isHost
                              ? (value) {
                                  // Allow host to seek
                                  setState(() {
                                    _currentPosition =
                                        Duration(seconds: value.toInt());
                                  });
                                }
                              : null,
                          onChangeEnd: widget.isHost
                              ? (value) {
                                  _seekTo(Duration(seconds: value.toInt()));
                                }
                              : null,
                        ),
                      ),
                    ),
                    Text(
                      _formatTime(_totalDuration),
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.isHost) ...[
                      // Only host can control playback
                      IconButton(
                        icon: Icon(
                          _isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_filled,
                          size: 50,
                          color: Colors.blue,
                        ),
                        onPressed: _togglePlayPause,
                      ),
                    ] else ...[
                      // Listener sees playback status
                      Icon(
                        _isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                        size: 50,
                        color: Colors.grey,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Room participants section
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Listener count
                FutureBuilder<Map<String, dynamic>?>(
                  future: () async {
                    final cosmos = CosmosRestService();
                    final docs = await cosmos
                        .find('audio_rooms', {'_id': widget.roomId});
                    return docs.isNotEmpty ? docs.first : null;
                  }(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData && snapshot.data != null) {
                      final data = snapshot.data!;
                      final viewerCount = data['viewerCount'] ?? 0;
                      return Text(
                        "$viewerCount listeners",
                        style: TextStyle(fontSize: 16),
                      );
                    }
                    return const SizedBox();
                  },
                ),

                // Microphone toggle button
                ElevatedButton.icon(
                  icon: Icon(_isMicEnabled ? Icons.mic : Icons.mic_off),
                  label: Text(_isMicEnabled ? "Mute" : "Unmute"),
                  onPressed: _toggleMicrophone,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isMicEnabled ? Colors.green : Colors.blue,
                  ),
                ),
              ],
            ),
          ),

          // Voice Participants area
          Expanded(
            child: Container(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Voice Chat Participants:",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  // Display participants from Stream's call state
                  Expanded(
                    child: StreamBuilder<stream_video.CallState>(
                      stream: widget.audioCall.state.asStream(),
                      builder: (context, snapshot) {
                        final callState =
                            snapshot.data ?? widget.audioCall.state.value;

                        final participants = callState.callParticipants
                            .where((p) => !p.name.contains('MusicBot'))
                            .toList();

                        if (participants.isEmpty) {
                          return Center(child: Text("No participants yet"));
                        }

                        return ListView.builder(
                          itemCount: participants.length,
                          itemBuilder: (context, index) {
                            final participant = participants[index];
                            final isLocal = participant.sessionId ==
                                callState.localParticipant?.sessionId;
                            final isSpeaking = participant.isSpeaking;
                            final isAudioEnabled =
                                participant.audioTrack?.muted == false;
                            final hasAudioPermission =
                                participant.audioTrack != null;

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    isSpeaking ? Colors.green : Colors.grey,
                                child: Icon(
                                  Icons.person,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                "${participant.name ?? 'Anonymous'} ${isLocal ? '(You)' : ''}",
                                style: TextStyle(
                                  fontWeight: isLocal
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                              subtitle: Text(
                                isSpeaking
                                    ? "Speaking"
                                    : (isAudioEnabled
                                        ? "Mic on"
                                        : (hasAudioPermission
                                            ? "Mic off"
                                            : "Mic off")),
                                style: TextStyle(
                                  color: isSpeaking
                                      ? Colors.green
                                      : (isAudioEnabled
                                          ? Colors.blue
                                          : (hasAudioPermission
                                              ? Colors.grey
                                              : Colors.red)),
                                ),
                              ),
                              trailing: isLocal
                                  ? IconButton(
                                      icon: Icon(
                                        isAudioEnabled
                                            ? Icons.mic
                                            : Icons.mic_off,
                                        color: isAudioEnabled
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                      onPressed: _toggleMicrophone,
                                    )
                                  : null,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<List<Map<String, dynamic>>> _fetchActiveRooms() async {
  final cosmos = CosmosRestService();
  final rooms = await cosmos.find('audio_rooms', {'isActive': true});
  return List<Map<String, dynamic>>.from(rooms);
}
