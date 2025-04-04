import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;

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

      // Create a timestamp for synchronization
      final currentTime = DateTime.now().millisecondsSinceEpoch;

      // Create a room document in Firestore with audio information
      final roomRef =
          await FirebaseFirestore.instance.collection('audio_rooms').add({
        'name': _roomController.text.trim(),
        'hostName': user.displayName ?? 'Anonymous',
        'hostId': user.uid,
        'isActive': true,
        'viewerCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'audioUrl':
            'https://websonix.blob.core.windows.net/websonix/musicuploaded/undefined/songs/Millionaire.mp3',
        'audioStartTime': currentTime,
        'isPlaying': true,
        'currentPosition': 0,
        'lastUpdateTime': currentTime,
      });

      // Use the connected Stream Video client (but only for audio)
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomRef.id,
      );

      // Set call options for the host (enable microphone but disable camera)
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone:
            stream_video.TrackOption.enabled(), // Enable microphone for host
      );

      // Setup permission handler for the host to automatically grant permissions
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

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AudioStreamView(
              audioCall: call,
              roomId: roomRef.id,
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
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('audio_rooms')
            .where('isActive', isEqualTo: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snapshot.data!.docs;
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
                            id: room.id,
                          );

                          // Enable microphone for participants but initially set to disabled
                          call.connectOptions = stream_video.CallConnectOptions(
                            camera: stream_video.TrackOption.disabled(),
                            microphone: stream_video.TrackOption
                                .disabled(), // Initially disabled for participants
                          );

                          // Set up permission request handler for participants as well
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
                            await FirebaseFirestore.instance
                                .collection('audio_rooms')
                                .doc(room.id)
                                .update({
                              'viewerCount': FieldValue.increment(1),
                            });

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AudioStreamView(
                                  audioCall: call,
                                  roomId: room.id,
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
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  String _audioUrl = '';
  late Stream<DocumentSnapshot> _roomStream;
  bool _isMicEnabled = false;

  @override
  void initState() {
    super.initState();
    _roomStream = FirebaseFirestore.instance
        .collection('audio_rooms')
        .doc(widget.roomId)
        .snapshots();

    _setupAudioPlayer();
    _initializeAudio();
    _checkMicrophoneStatus();
    debugPrint('Available permissions: ${stream_video.CallPermission.values}');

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

  void _setupAudioPlayer() {
    // Listen to audio player state changes
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });
      }
    });

    // Listen to audio duration changes
    _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() {
          _totalDuration = duration;
        });
      }
    });

    // Listen to audio position changes
    _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });

        // If host, update the position in Firestore periodically (every 5 seconds)
        if (widget.isHost && position.inSeconds % 5 == 0) {
          _updatePositionInFirestore(position);
        }
      }
    });

    // Handle audio completion
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _currentPosition = Duration.zero;
          _isPlaying = false;
        });

        // If host, reset the audio or stop it
        if (widget.isHost) {
          _updateFirestoreOnComplete();
        }
      }
    });
  }

  void _updatePositionInFirestore(Duration position) {
    FirebaseFirestore.instance
        .collection('audio_rooms')
        .doc(widget.roomId)
        .update({
      'currentPosition': position.inMilliseconds,
      'lastUpdateTime': DateTime.now().millisecondsSinceEpoch,
    }).catchError((error) {
      debugPrint('Error updating position: $error');
    });
  }

  void _updateFirestoreOnComplete() {
    FirebaseFirestore.instance
        .collection('audio_rooms')
        .doc(widget.roomId)
        .update({
      'isPlaying': false,
      'currentPosition': 0,
      'lastUpdateTime': DateTime.now().millisecondsSinceEpoch,
    }).catchError((error) {
      debugPrint('Error updating position: $error');
    });
  }

  Future<void> _initializeAudio() async {
    // Get the initial audio information from Firestore
    final doc = await FirebaseFirestore.instance
        .collection('audio_rooms')
        .doc(widget.roomId)
        .get();

    if (!doc.exists) return;

    final data = doc.data() as Map<String, dynamic>;
    _audioUrl = data['audioUrl'] ?? '';
    final isPlaying = data['isPlaying'] ?? false;
    final currentPosition = data['currentPosition'] ?? 0;
    final lastUpdateTime =
        data['lastUpdateTime'] ?? DateTime.now().millisecondsSinceEpoch;

    // Calculate time elapsed since last update
    final now = DateTime.now().millisecondsSinceEpoch;
    final elapsedTimeNum = now - lastUpdateTime;
    final int elapsedTime = elapsedTimeNum.toInt(); // Convert to int

    // Calculate the actual position including elapsed time if playing
    int actualPosition = currentPosition;
    if (isPlaying) {
      actualPosition += elapsedTime;
    }

    // Set the audio source
    if (_audioUrl.isNotEmpty) {
      await _audioPlayer.setSourceUrl(_audioUrl);
      await _audioPlayer.seek(Duration(milliseconds: actualPosition));

      // Start playing if it should be playing
      if (isPlaying) {
        await _audioPlayer.resume();
      }
    }

    // Listen to changes in the room data
    _listenToRoomChanges();
  }

  void _listenToRoomChanges() {
    _roomStream.listen((snapshot) async {
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      final isPlaying = data['isPlaying'] ?? false;
      final currentPosition = data['currentPosition'] ?? 0;
      final lastUpdateTime =
          data['lastUpdateTime'] ?? DateTime.now().millisecondsSinceEpoch;
      final audioUrl = data['audioUrl'] ?? '';

      // If the audio URL changed, update the source
      if (audioUrl != _audioUrl) {
        _audioUrl = audioUrl;
        await _audioPlayer.setSourceUrl(_audioUrl);
      }

      // Only listeners should synchronize with the host
      if (!widget.isHost) {
        // Calculate time elapsed since last update
        final now = DateTime.now().millisecondsSinceEpoch;
        final elapsedTimeNum = now - lastUpdateTime;
        final int elapsedTime = elapsedTimeNum.toInt(); // Convert to int

        // Calculate the actual position including elapsed time if playing
        int actualPosition = currentPosition;
        if (isPlaying) {
          actualPosition += elapsedTime;
        }

        // If there's a significant difference in position, update
        if ((actualPosition - _currentPosition.inMilliseconds).abs() > 2000) {
          await _audioPlayer.seek(Duration(milliseconds: actualPosition));
        }

        // Ensure play/pause state is in sync
        if (isPlaying && !_isPlaying) {
          await _audioPlayer.resume();
        } else if (!isPlaying && _isPlaying) {
          await _audioPlayer.pause();
        }
      }
    });
  }

  Future<void> _togglePlayPause() async {
    if (widget.isHost) {
      if (_isPlaying) {
        await _audioPlayer.pause();
        await FirebaseFirestore.instance
            .collection('audio_rooms')
            .doc(widget.roomId)
            .update({
          'isPlaying': false,
          'currentPosition': _currentPosition.inMilliseconds,
          'lastUpdateTime': DateTime.now().millisecondsSinceEpoch,
        });
      } else {
        await _audioPlayer.resume();
        await FirebaseFirestore.instance
            .collection('audio_rooms')
            .doc(widget.roomId)
            .update({
          'isPlaying': true,
          'currentPosition': _currentPosition.inMilliseconds,
          'lastUpdateTime': DateTime.now().millisecondsSinceEpoch,
        });
      }
    }
  }

  Future<void> _toggleMicrophone() async {
    try {
      if (!_isMicEnabled) {
        // Request only valid permissions
        final capabilities = [
          stream_video.CallPermission.sendAudio,
          // Remove the receiveAudio constant since it doesn't exist
        ];


        // Try to request permissions first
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

      // Rest of your code for tracking active speakers
    } catch (e) {
      debugPrint('Error toggling microphone: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling microphone: $e')));
    }
  }

  Future<void> _seekTo(Duration position) async {
    if (widget.isHost) {
      await _audioPlayer.seek(position);
      await FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(widget.roomId)
          .update({
        'currentPosition': position.inMilliseconds,
        'lastUpdateTime': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();

    // For listeners, decrement viewer count when leaving
    if (!widget.isHost) {
      FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(widget.roomId)
          .update({
        'viewerCount': FieldValue.increment(-1),
      }).catchError((error) {
        debugPrint('Error updating viewer count: $error');
      });

      // Remove from active speakers if microphone was enabled
      if (_isMicEnabled) {
        FirebaseFirestore.instance
            .collection('audio_rooms')
            .doc(widget.roomId)
            .collection('active_speakers')
            .doc(FirebaseAuth.instance.currentUser?.uid)
            .delete();
      }
    } else {
      // For host, check if listeners remain
      FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(widget.roomId)
          .get()
          .then((doc) {
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          final viewerCount = data['viewerCount'] ?? 0;

          // If no listeners remain, close the room
          if (viewerCount <= 0) {
            FirebaseFirestore.instance
                .collection('audio_rooms')
                .doc(widget.roomId)
                .update({
              'isActive': false,
              'isPlaying': false,
            });
          }
        }
      });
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
              // Stop the audio player
              await _audioPlayer.stop();
              // Leave the call
              await widget.audioCall.leave();

              if (widget.isHost) {
                // Host is leaving, check if listeners remain
                DocumentSnapshot doc = await FirebaseFirestore.instance
                    .collection('audio_rooms')
                    .doc(widget.roomId)
                    .get();

                if (doc.exists) {
                  final data = doc.data() as Map<String, dynamic>;
                  final viewerCount = data['viewerCount'] ?? 0;

                  // If no listeners, close the room
                  if (viewerCount <= 0) {
                    await FirebaseFirestore.instance
                        .collection('audio_rooms')
                        .doc(widget.roomId)
                        .update({
                      'isActive': false,
                      'isPlaying': false,
                    });
                  } else {
                    // Mark that host has left
                    await FirebaseFirestore.instance
                        .collection('audio_rooms')
                        .doc(widget.roomId)
                        .update({
                      'hostLeft': true,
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
                  "Now Playing: Millionaire",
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

          // Room participants section with clear speaking indicators
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Listener count
                StreamBuilder<DocumentSnapshot>(
                  stream: _roomStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      final data =
                          snapshot.data!.data() as Map<String, dynamic>?;
                      final viewerCount = data?['viewerCount'] ?? 0;
                      return Text(
                        "$viewerCount listeners",
                        style: TextStyle(fontSize: 16),
                      );
                    }
                    return const SizedBox();
                  },
                ),

                // Clear microphone toggle button with better feedback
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

          // Voice Participants area with speaking indicators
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

                        if (callState.callParticipants.isEmpty) {
                          return Center(child: Text("No participants yet"));
                        }

                        return ListView.builder(
                          itemCount: callState.callParticipants.length,
                          itemBuilder: (context, index) {
                            final participant =
                                callState.callParticipants[index];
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
