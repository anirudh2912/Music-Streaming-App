import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:websonix/services/socket_service.dart';
import 'roulette_service.dart';
import 'package:flutter/services.dart';
import 'package:app_links/app_links.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:websonix/providers/nft_provider.dart';

class AudioRoomScreen extends StatefulWidget {
  final String? initialRoomId;

  const AudioRoomScreen({super.key, this.initialRoomId});

  @override
  State<AudioRoomScreen> createState() => _AudioRoomScreenState();
}

class _AudioRoomScreenState extends State<AudioRoomScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;
  String? joinRoomId;
  bool _isJoiningRoom = false;
  bool _isJoiningAudioRoom = false;

  Future<List<Map<String, dynamic>>> _fetchSongs() async {
    try {
      final querySnapshot =
      await FirebaseFirestore.instance.collection('nfts').get();
      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print("Error fetching songs: $e");
      return [];
    }
  }

  @override
  void initState() {
    super.initState();

    // Only set up deep link handling if not already launched from a deep link
    if (widget.initialRoomId == null) {
      _handleIncomingLinks();
    }

    // Check if we have an initialRoomId from constructor
    if (widget.initialRoomId != null) {
      setState(() {
        joinRoomId = widget.initialRoomId;
      });
      // Auto-join the room if user is logged in
      // Add a slight delay to avoid multiple join attempts
      Future.delayed(Duration(milliseconds: 300), () {
        _checkAndJoinRoom(widget.initialRoomId!);
      });
    }
  }

  void _handleIncomingLinks() {
    // For links that open the app
    final appLinks = AppLinks();

    // Handle app start from link
    appLinks.getInitialLink().then((Uri? initialLink) {
      if (initialLink != null) {
        _handleAppLink(initialLink);
      }
    });

    // Handle links while app is running
    appLinks.uriLinkStream.listen((Uri? uri) {
      if (uri != null) {
        _handleAppLink(uri);
      }
    });
  }

  // Process the incoming link
  void _handleAppLink(Uri uri) {
    // Handle 'websonix://joinaudio' scheme
    if (uri.scheme == 'websonix' && uri.host == 'joinaudio') {
      // Extract room ID from the path or query parameters
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        setState(() {
          joinRoomId = roomId;
        });
        // Auto-join if user is already logged in
        _checkAndJoinRoom(roomId);
      }
    }
    // Handle http/https links
    else if ((uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host == 'https://websonix.world' &&
        uri.path.startsWith('/joinaudio')) {
      final roomId = uri.queryParameters['roomId'];
      if (roomId != null) {
        setState(() {
          joinRoomId = roomId;
        });
        _checkAndJoinRoom(roomId);
      }
    }
  }

  // Check if user is logged in and join room if so
  Future<void> _checkAndJoinRoom(String roomId) async {
    if (_isJoiningRoom) return;
    _isJoiningRoom = true;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // User is logged in, join the room
        await _joinAudioRoom(roomId);
      } else {
        // User needs to log in first
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to join the audio room')),
        );
        // Optionally redirect to login page
      }
    } finally {
      _isJoiningRoom = false;
    }
  }

  Future<void> _createAudioRoom() async {
    debugPrint("Inside createAudioRoom function");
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
        debugPrint('Created audio room: ${result.toString()} ${roomRef.id}');
        await call.join();

        final socketService = SocketService();
        socketService.connect();
        socketService.joinRoom(
          role: 'host',
          roomId: roomRef.id,
          name: user.displayName ?? 'Anonymous',
          userId: user.uid,
        );

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AudioStreamView(
              audioCall: call,
              roomId: roomRef.id,
              isHost: true,
              roomName: _roomController.text.trim(),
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

  // Join a room via its ID (used for deep linking)
  Future<void> _joinAudioRoom(String roomId) async {
    if (_isJoiningAudioRoom) return;
    _isJoiningAudioRoom = true;

    try {
      // Check if room exists and is active
      final roomDoc = await FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(roomId)
          .get();

      if (!roomDoc.exists || !(roomDoc.data()?['isActive'] ?? false)) {
        throw Exception("Room does not exist or is not active");
      }

      // Join the audio room
      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.audioRoom(),
        id: roomId,
      );

      // Enable microphone for participants but initially set to disabled
      call.connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.disabled(),
        microphone: stream_video.TrackOption
            .disabled(), // Initially disabled for participants
      );

      // Set up permission request handler for participants as well
      call.onPermissionRequest = (permissionRequest) {
        debugPrint('Permission requested: ${permissionRequest.permissions}');
        // Auto-grant permissions when requested
        call.grantPermissions(
          userId: permissionRequest.user.id,
          permissions: permissionRequest.permissions.toList(),
        );
      };

      final joinResult = await call.join();
      if (joinResult.isSuccess) {
        debugPrint('Joined audio room: $roomId');

        final socketService = SocketService(); // reuse the singleton
        socketService.connect();
        final roomName = roomDoc.data()?['name'] ?? 'Music Room';
        socketService.joinRoom(
          role: 'listener',
          roomId: roomId,
          name: FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous",
          userId: FirebaseAuth.instance.currentUser?.uid ?? '',
        );

        // Update listener count
        await FirebaseFirestore.instance
            .collection('audio_rooms')
            .doc(roomId)
            .update({
          'viewerCount': FieldValue.increment(1),
        });

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AudioStreamView(
              audioCall: call,
              roomId: roomId,
              isHost: false,
              roomName: roomName,
            ),
          ),
        );
      } else {
        debugPrint('Failed to join audio room: ${joinResult.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
              Text('Failed to join audio room: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error joining audio room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining audio room: $e')),
      );
    } finally {
      _isJoiningAudioRoom = false;
    }
  }

  void _playNewSong(String musicFileUrl) {
    // Assuming you have a method in your audio player to play a song
    // Update the musicFileUrl and play the song
    _audioPlayer.setSourceUrl(musicFileUrl);
    _audioPlayer.resume(); // Start playing the new song
  }

  void _showSongSelection(List<Map<String, dynamic>> songs) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: 400,
          child: ListView.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              return ListTile(
                title: Text(song['metadata']['name'] ?? 'Unknown Song'),
                subtitle: Text(song['artist'] ?? 'Unknown Artist'),
                onTap: () {
                  // Update the musicFileUrl with the selected song's URL
                  String musicFileUrl = song['musicFileUrl'] ?? '';
                  // Call your function to play the new song
                  _playNewSong(musicFileUrl);
                  Navigator.pop(context); // Close the modal
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Audio Rooms", style: TextStyle(color: Color(0xFFFFFFFF))), backgroundColor: Color(0xFF3A1100), iconTheme: IconThemeData(color: Color(0xFFFFFFFF))),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Display message if coming from a deep link
              if (joinRoomId != null)
                Card(
                  color: Colors.amber.shade100,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Text("Joining Audio Room: $joinRoomId"),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () => _joinAudioRoom(joinRoomId!),
                          child: const Text("Join Now"),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Room creation UI
              const Text(
                "Create a new audio room",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFFFFFFF)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _roomController,
                decoration: const InputDecoration(
                  hintText: "Enter Music Room Name",
                  hintStyle: TextStyle(color: Color(0xFFFFFFFF)),
                  border: OutlineInputBorder(),
                ),
                style: TextStyle(color: Color(0xFFFFFFFF)),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: isCreatingRoom ? null : _createAudioRoom,
                style: ElevatedButton.styleFrom(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  backgroundColor: Color(0xFFEC8136),
                  foregroundColor: Color(0xFFFFFFFF),
                ),
                child: isCreatingRoom
                    ? const CircularProgressIndicator(color: Color(0xFFFFFFFF))
                    : const Text("Create Music Room", style: TextStyle(color: Color(0xFFFFFFFF))),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final songs = await _fetchSongs();
                  if (songs.isNotEmpty) {
                    _showSongSelection(songs);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFEC8136),
                  foregroundColor: Color(0xFFFFFFFF),
                ),
                child: Text("Select a New Song", style: TextStyle(color: Color(0xFFFFFFFF))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AudioStreamView extends StatefulWidget {
  final stream_video.Call audioCall;
  final String roomId;
  final bool isHost;
  final String roomName;

  const AudioStreamView({
    super.key,
    required this.audioCall,
    required this.roomId,
    required this.isHost,
    required this.roomName,
  });

  @override
  State<AudioStreamView> createState() => _AudioStreamViewState();
}

class _AudioStreamViewState extends State<AudioStreamView> {
  late RouletteService _rouletteService;
  bool _isRouletteActive = false;
  String? _currentControllerId;
  bool _hasRouletteControl = false;
  String _currentControllerName = "Host";
  final AudioPlayer _audioPlayer = AudioPlayer();
  Duration _lastSyncTime = Duration.zero;
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  String _audioUrl = '';
  late Stream<DocumentSnapshot> _roomStream;
  bool _isMicEnabled = false;
  late SocketService _socketService;
  bool _socketInitialized = false;
  String? _currentDJName;
  void Function(Map<String, dynamic>)? _rouletteListener;
  String _currentAudioUrl = '';
  Timer? _syncTimer;
  bool _canOthersChangeSong = false;
  bool _canOthersChangeVolume = false;
  bool _showFullPlayer = false;
  bool _isPlayerReady = false;

  void _setPlayerReady() {
    if (!_isPlayerReady && mounted) {
      setState(() {
        _isPlayerReady = true;
      });
      // Request sync from host/controller if just became ready
      if (!widget.isHost) {
        _socketService.sendSyncEvent({
          'type': 'request_sync',
          'roomId': widget.roomId,
        });
      }
    }
  }

  void _toggleFullPlayer() {
    setState(() {
      _showFullPlayer = !_showFullPlayer;
    });
  }

  @override
  void initState() {
    super.initState();
    _initializeSocketService();
    _initializeSocketListeners();
    _socketService.addRouletteListener(_handleRouletteEvent);
    _handleIncomingLinks();
    _roomStream = FirebaseFirestore.instance
        .collection('audio_rooms')
        .doc(widget.roomId)
        .snapshots();

    _setupAudioPlayer();
    _initializeAudio();
    _checkMicrophoneStatus();
    _trackRoomParticipants();

    _rouletteService = RouletteService(
      roomId: widget.roomId,
      onControllerChanged: (controllerId, controllerName, isLocalSelection) {
        _handleControllerChanged(
            controllerId, controllerName, isLocalSelection);
      },
    );

    _setupSocketListeners();

    if (widget.isHost) {
      _hasRouletteControl = true;
      _currentControllerId = FirebaseAuth.instance.currentUser!.uid;
      _currentControllerName =
          FirebaseAuth.instance.currentUser?.displayName ?? 'Host';
    }

    debugPrint('Available permissions: ${stream_video.CallPermission.values}');

    widget.audioCall.onPermissionRequest = (permissionRequest) {
      debugPrint(
          'Permission requested in AudioStreamView: ${permissionRequest.permissions}');
      widget.audioCall.grantPermissions(
        userId: permissionRequest.user.id,
        permissions: permissionRequest.permissions.toList(),
      );
    };

    // Ensure NFT list is loaded for all users
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    if (!nftProvider.hasLoaded && !nftProvider.isLoading) {
      nftProvider.fetchNfts();
    }
    // Listen for NFT provider loading
    nftProvider.addListener(() {
      if (nftProvider.hasLoaded && !_isPlayerReady && _audioUrl.isNotEmpty) {
        _setPlayerReady();
      }
    });
  }

  void _setupSocketListeners() {
    // Add listener for roulette events
    _socketService.addRouletteListener(_handleRouletteEvents);

    // Other socket listeners...
  }

  void _handleRouletteEvents(Map<String, dynamic> data) {
    _socketService.addRouletteListener((data) {
      if (data['type'] == 'controller_changed') {
        final String controllerId = data['controllerId'] ?? '';
        final String controllerName = data['controllerName'] ?? 'Anonymous';

        // Update state with new controller
        setState(() {
          _currentControllerId = controllerId;
          _currentDJName = controllerName;

          // Check if current user is the new controller
          final currentUserId = FirebaseAuth.instance.currentUser?.uid;
          _hasRouletteControl = currentUserId == controllerId;

          // If this is the new controller, immediately sync current audio state
          if (_hasRouletteControl) {
            _emitAudioState();
          }
        });

        debugPrint(
            'Control changed to: $controllerName ($controllerId), I have control: $_hasRouletteControl');
      }
    });
  }

  void _handleIncomingLinks() {
    // For links that open the app
    final appLinks = AppLinks();

    // Handle links while app is running - for audio room specifically
    appLinks.uriLinkStream.listen((Uri? uri) {
      if (uri != null) {
        // Check if this is a share link for the current room
        if ((uri.scheme == 'websonix' && uri.host == 'joinaudio') ||
            ((uri.scheme == 'http' || uri.scheme == 'https') &&
                uri.host == 'https://websonix.world' &&
                uri.path.startsWith('/joinaudio'))) {
          final roomId = uri.queryParameters['roomId'];
          if (roomId != null && roomId == widget.roomId) {
            // Handle share events for the current room
            _shareRoomLink();
          }
        }
      }
    });
  }

// Add this to your Flutter code after controller change
  void _handleControllerChanged(
      String controllerId, String controllerName, bool isLocalSelection) {
    if (widget.isHost && isLocalSelection) {
      _socketService.sendRouletteEvent({
        'type': 'select_controller',
        'roomId': widget.roomId,
        'controllerId': controllerId,
        'controllerName': controllerName,
      });
    }

    setState(() {
      _currentControllerId = controllerId;
      _currentControllerName = controllerName;
      _hasRouletteControl =
          FirebaseAuth.instance.currentUser?.uid == controllerId;
    });

    if (_hasRouletteControl) {
      debugPrint('New controller assigned, emitting audio state');
      Future.delayed(const Duration(milliseconds: 500), () {
        _emitAudioState();
      });
    }
  }

  void _trackRoomParticipants() {
    // Listen for call state changes
    widget.audioCall.state.listen((callState) {
      if (!mounted) return;

      final batch = FirebaseFirestore.instance.batch();
      final participantsRef = FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(widget.roomId)
          .collection('participants');

      // Add all current participants
      for (final participant in callState.callParticipants) {
        if (participant.userId != null) {
          final docRef = participantsRef.doc(participant.userId);
          batch.set(
              docRef,
              {
                'name': participant.name ?? 'Anonymous',
                'joinedAt': FieldValue.serverTimestamp(),
              },
              SetOptions(merge: true));
        }
      }

      // Commit the batched write
      batch.commit().catchError((error) {
        debugPrint('Error tracking participants: $error');
      });
    });
  }

  void _handleRouletteEvent(Map<String, dynamic> eventData) {
    debugPrint('Received roulette event: ${eventData['type']}');

    switch (eventData['type']) {
      case 'start_roulette':
        setState(() {
          _isRouletteActive = true;
          // If host starts roulette, they should lose control initially
          if (widget.isHost) {
            _hasRouletteControl = false;
          }
        });
        break;

      case 'stop_roulette':
        final hostId = eventData['hostId'];
        final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

        setState(() {
          _isRouletteActive = false;
          // When stopping, only host regains control
          _hasRouletteControl = widget.isHost || (hostId == currentUserId);
        });

        // Show notification
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('DJ Roulette mode stopped')),
          );
        }
        break;

      case 'controller_changed':
        final controllerId = eventData['controllerId'];
        final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

        // Update control permissions
        setState(() {
          _currentControllerId = controllerId;
          _hasRouletteControl =
              controllerId == currentUserId; // Update control state
        });

        // Show notification about who has control
        if (mounted) {
          if (_hasRouletteControl) {
            debugPrint('📢 I am now the controller! Syncing audio state...');
            // Add a small delay before emitting to ensure UI state is updated
            Future.delayed(const Duration(milliseconds: 100), () {
              _emitAudioState();
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(
                      '${eventData['controllerName']} now has control of the music')),
            );
          }
        }
        break;

      case 'controller_sync':
      // Only process if you're not the controller
        if (!_hasRouletteControl) {
          // Apply audio state synchronization
          final isPlaying = eventData['isPlaying'] ?? false;
          final currentPosition = eventData['currentPosition'] ?? 0;

          debugPrint(
              'Roulette sync: position=$currentPosition, playing=$isPlaying');

          // If position is 0 and was playing before, something might be wrong
          if (currentPosition == 0 &&
              _isPlaying &&
              _currentPosition.inMilliseconds > 1000) {
            debugPrint('Warning: Unexpected position reset to 0, ignoring');
            return; // Prevent seeking to 0
          }

          // If significant position difference, update
          if ((currentPosition - _currentPosition.inMilliseconds).abs() > 500) {
            _audioPlayer.seek(Duration(milliseconds: currentPosition));
          }

          // Sync play/pause state with a small delay to ensure seek completes
          Future.delayed(const Duration(milliseconds: 100), () {
            if (isPlaying && !_isPlaying) {
              _audioPlayer.resume();
            } else if (!isPlaying && _isPlaying) {
              _audioPlayer.pause();
            }
          });
        }
        break;

      case 'select_controller':
        final controllerId = eventData['controllerId'];
        if (controllerId != null) {
          _rouletteService.manuallySelectController(controllerId);
        }
        break;
    }
  }

  void _initializeSocketService() {
    _socketService = SocketService();
    _socketService.connect();

    _socketService.socket.on('connect', (_) {
      debugPrint('Socket connected successfully');
    });

    _socketService.socket.on('disconnect', (_) {
      debugPrint('Socket disconnected');
    });

    debugPrint(
        'Setting up sync listener for ${widget.isHost ? "host" : "listener"}');

    _socketService.joinRoom(
      role: widget.isHost ? 'host' : 'listener',
      roomId: widget.roomId,
      name: FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous',
      userId: FirebaseAuth.instance.currentUser?.uid ?? '',
    );

    _socketService.addSyncListener(_handleSyncEvent);
    setState(() {
      _socketInitialized = true; // Set flag when initialization is complete
    });
  }

// In your sync handler function
  void _handleSyncEvent(Map data) {
    if (!_isPlayerReady) return; // Only sync if ready
    if (data['type'] == 'audio_sync') {
      final newAudioUrl = data['audioUrl'];
      final isPlaying = data['isPlaying'] ?? false;
      final position = data['currentPosition']?.toDouble() ?? 0.0;

      print('Received sync: position=$position, playing=$isPlaying');

      if (newAudioUrl != null && newAudioUrl != _currentAudioUrl) {
        _audioPlayer.setSourceUrl(newAudioUrl);
        setState(() {
          _currentAudioUrl = newAudioUrl;
        });
      }
      // Only seek if drift is more than 5 seconds, or if play/pause state changes, or on song change
      _audioPlayer.getCurrentPosition().then((currentPos) {
        final drift = (currentPos?.inMilliseconds ?? 0) - position;
        if (newAudioUrl != null && newAudioUrl != _currentAudioUrl) {
          // Song changed, always seek
          _audioPlayer.seek(Duration(milliseconds: position.toInt()));
        } else if (drift.abs() > 5000) {
          // Drift is more than 5 seconds, seek
          _audioPlayer.seek(Duration(milliseconds: position.toInt()));
        }
        // Play/pause logic
        if (isPlaying && _audioPlayer.state != PlayerState.playing) {
          _audioPlayer.resume();
        } else if (!isPlaying && _audioPlayer.state == PlayerState.playing) {
          _audioPlayer.pause();
        }
      });
    }
  }

  void _setupAudioPlayer() {
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });
        if (_hasRouletteControl) {
          _debounceSyncAudioState();
        }
      }
    });

    _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() {
          _totalDuration = duration;
        });
      }
    });

    _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
        if (_hasRouletteControl) {
          if (position.inSeconds % 2 == 0 ||
              (_isPlaying &&
                  (position.inSeconds - _lastSyncTime.inSeconds).abs() > 3)) {
            _lastSyncTime = position;
            _emitAudioState();
          }
        }
      }
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _currentPosition = Duration.zero;
          _isPlaying = false;
        });
        if (_hasRouletteControl) {
          _emitAudioState();
        }
      }
    });
  }

  void _debounceSyncAudioState() {
    if (_syncTimer?.isActive ?? false) _syncTimer!.cancel();
    _syncTimer = Timer(const Duration(seconds: 2), () {
      _emitAudioState(); // Send sync event after 2 seconds of inactivity
    });
  }

  Future<void> _emitAudioState() async {
    if (!mounted) return;

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final displayName =
        FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous';

    // Use getCurrentPosition() to get the current position
    final position = await _audioPlayer.getCurrentPosition();

    _socketService.sendSyncEvent({
      'type': 'audio_sync',
      'currentPosition': position?.inMilliseconds ?? 0,
      'isPlaying': _isPlaying,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'controllerId': currentUserId,
      'controllerName': displayName,
    });

    print(
        'Emitted audio state: position=${position?.inMilliseconds ?? 0}, playing=$_isPlaying');
  }

  Future<void> _initializeAudio() async {
    try {
      // Get the initial audio information from Firestore
      final doc = await FirebaseFirestore.instance
          .collection('audio_rooms')
          .doc(widget.roomId)
          .get();

      if (!doc.exists) return;

      final data = doc.data() as Map<String, dynamic>;
      _audioUrl = data['audioUrl'] ?? '';

      if (_audioUrl.isEmpty) {
        debugPrint('No audio URL found!');
        return;
      }

      debugPrint('Loading audio from: $_audioUrl');

      // Set the audio source - this should happen for both host and listeners
      await _audioPlayer.setSourceUrl(_audioUrl);

      // For listeners, we'll rely on socket sync events rather than initial Firestore data
      // This ensures we're using the latest playback state
      if (!widget.isHost) {
        debugPrint('Listener waiting for sync event...');
        // Request an immediate sync from the server
        _socketService.sendSyncEvent({
          'type': 'request_sync',
          'roomId': widget.roomId,
        });
      } else {
        debugPrint('Host initializing playback state');
        // For host, use the saved state
        final isPlaying = data['isPlaying'] ?? false;
        final currentPosition = data['currentPosition'] ?? 0;

        await _audioPlayer.seek(Duration(milliseconds: currentPosition));

        // Start playing if it should be playing
        if (isPlaying) {
          await _audioPlayer.resume();
        }

        // Send initial sync to all listeners
        _emitAudioState();
      }
    } catch (e) {
      debugPrint('Error initializing audio: $e');
    }
    // Mark player as ready if NFT list is loaded
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    if (nftProvider.hasLoaded) {
      _setPlayerReady();
    }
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

  Future<void> _togglePlayPause() async {
    // Allow both hosts and listeners to control playback
    if (_hasRouletteControl) {
      if (_isPlaying) {
        await _audioPlayer.pause();
      } else {
        await _audioPlayer.resume();
      }

      // Emit control event to sync with others
      _emitAudioState(); // Emit state regardless of host or listener
    }
  }

  Future<void> _toggleMicrophone() async {
    try {
      if (!_isMicEnabled) {
        // Request only valid permissions
        final capabilities = [
          stream_video.CallPermission.sendAudio,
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
    } catch (e) {
      debugPrint('Error toggling microphone: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling microphone: $e')));
    }
  }

  Future<void> _seekTo(Duration position) async {
    // Only let the current controller control playback
    if (_hasRouletteControl) {
      await _audioPlayer.seek(position);
      // Always emit position update immediately
      _emitAudioState();
    }
  }

  @override
  void dispose() {
    _socketService.removeRouletteListener(_handleRouletteEvent);
    _rouletteService.dispose();
    _socketService.socket.off('rouletteEvent');
    _audioPlayer.dispose();
    _socketService.removeSyncListener(_handleSyncEvent);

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
    _syncTimer?.cancel();

    super.dispose();
  }

  String _formatTime(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  Widget _buildRouletteControls() {
    if (!widget.isHost) {
      // For non-hosts, just show current status
      if (_isRouletteActive) {
        return Container(
          padding: const EdgeInsets.all(8.0),
          margin: const EdgeInsets.symmetric(vertical: 8.0),
          decoration: BoxDecoration(
            color: _hasRouletteControl
                ? Colors.amber.withOpacity(0.2)
                : Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _hasRouletteControl
                  ? Colors.amber
                  : Colors.grey.withOpacity(0.3),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.casino,
                      color: _hasRouletteControl ? Colors.amber : Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _hasRouletteControl
                          ? "You are the DJ now!"
                          : "DJ Roulette Mode Active",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _hasRouletteControl ? Colors.amber[800] : null,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _hasRouletteControl
                    ? "You can control the music for everyone"
                    : "DJ control rotates randomly every 20 seconds",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
        );
      }
      return const SizedBox.shrink();
    }

    // Host controls
    return Container(
      padding: const EdgeInsets.all(12.0),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.casino,
                  color: _isRouletteActive ? Colors.amber : Colors.grey),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "DJ Roulette Mode",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Switch(
                value: _isRouletteActive,
                activeColor: Colors.amber,
                onChanged: (value) {
                  if (value) {
                    _startRoulette();
                  } else {
                    _stopRoulette();
                  }
                },
              ),
            ],
          ),
          Text(
            _isRouletteActive
                ? "Control rotates randomly every 20 seconds"
                : "You have full control of the music",
            style: TextStyle(fontSize: 12),
          ),
          if (_isRouletteActive) ...[
            const SizedBox(height: 12),
            const Text(
              "Manual Control Override:",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            StreamBuilder<stream_video.CallState>(
              stream: widget.audioCall.state.asStream(),
              builder: (context, snapshot) {
                final callState = snapshot.data ?? widget.audioCall.state.value;
                final participants = callState.callParticipants
                    .where((p) =>
                p.sessionId != callState.localParticipant?.sessionId)
                    .toList();

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: participants.map((participant) {
                      final isController =
                          _currentControllerId == participant.userId;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isController ? Colors.amber : null,
                            foregroundColor: isController ? Colors.black : null,
                          ),
                          onPressed: () {
                            _manuallySelectController(participant.userId);
                          },
                          child: Text(participant.name ?? "User"),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  void _startRoulette() {
    if (widget.isHost) {
      // Check if we have enough participants
      final participantCount =
          widget.audioCall.state.value.callParticipants.length;

      if (participantCount < 2) {
        _showMinimumParticipantsDialog();
      } else {
        _activateRoulette();

        // Send start roulette event with host ID and name
        final hostId = FirebaseAuth.instance.currentUser?.uid;
        final hostName =
            FirebaseAuth.instance.currentUser?.displayName ?? "Host";

        _socketService.sendRouletteEvent({
          'type': 'start_roulette',
          'roomId': widget.roomId,
          'controllerId': hostId,
          'controllerName': hostName
        });
      }
    }
  }

  void _stopRoulette() {
    if (widget.isHost) {
      final hostId = FirebaseAuth.instance.currentUser?.uid;

      setState(() {
        _isRouletteActive = false;
        _hasRouletteControl = widget.isHost;
      });

      _rouletteService.stopRoulette();

      _socketService.sendRouletteEvent({
        'type': 'stop_roulette',
        'roomId': widget.roomId,
        'hostId': hostId, // Include host ID to return control
      });

      // If this is the host, ensure audio state is synced
      if (widget.isHost) {
        Future.delayed(const Duration(milliseconds: 100), () {
          _emitAudioState();
        });
      }
    }
  }

  void _manuallySelectController(String userId) {
    _rouletteService.manuallySelectController(userId);

    _socketService.sendRouletteEvent({
      'type': 'select_controller',
      'roomId': widget.roomId,
      'controllerId': userId,
    });
  }

  void _showMinimumParticipantsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cannot Start Roulette'),
        content: const Text(
            'You need at least 2 participants to start DJ Roulette mode.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _activateRoulette() {
    setState(() {
      _isRouletteActive = true;
    });

    _rouletteService.startRoulette();

    _socketService.sendRouletteEvent({
      'type': 'start_roulette',
      'roomId': widget.roomId,
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_socketInitialized) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A1134),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFFFF38B8),
          ),
        ),
      );
    }

    String imageUrl =
    widget.isHost ? FirebaseAuth.instance.currentUser?.photoURL ?? '' : '';

    return WillPopScope(
      onWillPop: () async {
        final shouldLeave = await _showLeaveConfirmationDialog();
        return shouldLeave;
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF3A1100), Color(0xFF000000)],
                  ),
                ),
                child: SingleChildScrollView(
                  child: Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top bar
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Profile avatar
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                Border.all(color: Colors.white24, width: 1),
                                image: imageUrl.isNotEmpty
                                    ? DecorationImage(
                                  image: NetworkImage(imageUrl),
                                  fit: BoxFit.cover,
                                )
                                    : null,
                              ),
                              child: imageUrl.isEmpty
                                  ? const Icon(Icons.person, color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "${widget.roomName}'s Jam",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon:
                              const Icon(Icons.qr_code, color: Colors.white),
                              onPressed: _shareRoomLink,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Invite and Close buttons
                        Row(
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEC8136),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: _shareRoomLink,
                              child: const Text('Invite'),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white24),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: () async {
                                final shouldLeave =
                                await _showLeaveConfirmationDialog();
                                if (shouldLeave) Navigator.of(context).pop();
                              },
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        // Toggles
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Text(
                                    "Let others change what's playing",
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 14),
                                  ),
                                  const Spacer(),
                                  Switch(
                                    value: _canOthersChangeSong,
                                    onChanged: (val) {
                                      setState(() => _canOthersChangeSong = val);
                                    },
                                    activeColor: const Color(0xFFEC8136),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Text(
                                    "Let others change the volume",
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 14),
                                  ),
                                  const Spacer(),
                                  Switch(
                                    value: _canOthersChangeVolume,
                                    onChanged: (val) {
                                      setState(
                                              () => _canOthersChangeVolume = val);
                                    },
                                    activeColor: const Color(0xFFEC8136),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Add songs button and horizontal song list
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                image: DecorationImage(
                                  image: AssetImage(
                                      'lib/assets/antakshari_intro.png'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  "6+ songs",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEC8136),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: _showAddSongsModal,
                              child: const Text('Add songs'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        // Now Playing section
                        const Text(
                          'Now Playing',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildNowPlayingList(),
                        const SizedBox(height: 24),
                        // Next on queue section
                        const Text(
                          'Next on queue',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildNextOnQueueList(),
                        const SizedBox(height: 24),
                        // Song progress slider and controls
                        _buildSongSliderAndControls(),
                        const SizedBox(height: 24),
                        // Roulette and mic buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.casino, color: Colors.white),
                              onPressed: _startRoulette,
                            ),
                            IconButton(
                              icon: Icon(
                                _isMicEnabled ? Icons.mic : Icons.mic_off,
                                color: Colors.white,
                              ),
                              onPressed: _toggleMic,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Mini player bar (persistent)
          Positioned(
            left: 0,
            right: 0,
            bottom: 56, // Height of BottomNavigationBar
            child: GestureDetector(
              onTap: _toggleFullPlayer,
              child: _buildMiniPlayerBar(),
            ),
          ),
          // Mic and roulette buttons above mini bar
          Positioned(
            left: 24,
            right: 24,
            bottom: 128, // Above mini bar
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.casino,
                    color: _isRouletteActive ? Colors.amber : Colors.white,
                  ),
                  onPressed: () {
                    if (_isRouletteActive) {
                      _stopRoulette();
                    } else {
                      _startRoulette();
                    }
                  },
                ),
                IconButton(
                  icon: Icon(_isMicEnabled ? Icons.mic : Icons.mic_off,
                      color: Colors.white),
                  onPressed: _toggleMic,
                ),
              ],
            ),
          ),
          // Full player overlay
          if (_showFullPlayer)
            Positioned.fill(
              child: Material(
                color: Colors.black.withOpacity(0.95),
                child: _buildFullPlayerOverlay(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
    Color color = Colors.white,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? Colors.purple : const Color(0xFF1A1134),
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantItem(stream_video.CallParticipantState participant) {
    final isHost = widget.isHost &&
        participant.userId == FirebaseAuth.instance.currentUser?.uid;
    final isSpeaking = participant.isDominantSpeaker ?? false;
    final hasAudio =
    participant.publishedTracks.keys.contains(stream_video.TrackType.audio);

    // Make sure controller is properly detected for all participants
    final isController = participant.userId == _currentControllerId;

    // Show DJ ribbon for all participants, not just the host
    if (isController) {
      debugPrint(
          'Participant ${participant.name} (${participant.userId}) is the current controller');
    }

    return Column(
      children: [
        Stack(
          children: [
            // Participant avatar with border color for controller
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isHost
                      ? Colors.purple
                      : (isController ? Colors.amber : Colors.white24),
                  width: isController ? 3 : 2, // Make controller border thicker
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: Container(
                  color: Colors.grey[800],
                  child: Center(
                    child: StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(participant.userId)
                          .snapshots(),
                      builder: (context, snapshot) {
                        // Try to get profile image from Firestore
                        if (snapshot.hasData && snapshot.data!.exists) {
                          final userData =
                          snapshot.data!.data() as Map<String, dynamic>?;
                          final imageUrl = userData?['profileImage'];

                          if (imageUrl != null && imageUrl.isNotEmpty) {
                            return Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              width: 80,
                              height: 80,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.person,
                                color: (isSpeaking && hasAudio)
                                    ? Colors.green
                                    : Colors.white54,
                                size: 40,
                              ),
                            );
                          }
                        }

                        // Fallback to icon
                        return Icon(
                          Icons.person,
                          color: (isSpeaking && hasAudio)
                              ? Colors.green
                              : Colors.white54,
                          size: 40,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

            // Host badge
            if (isHost)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.purple,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.star, color: Colors.white, size: 12),
                ),
              ),

            // Controller badge - always show for everyone
            if (isController)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.music_note,
                      color: Colors.white, size: 12),
                ),
              ),

            // Speaking indicator
            if (isSpeaking && hasAudio)
              Positioned(
                left: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.mic, color: Colors.white, size: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          participant.name ?? 'Anonymous',
          style: TextStyle(
            color: isController
                ? Colors.amber
                : Colors.white, // Highlight in amber if controller
            fontSize: 14,
            fontWeight: isController ? FontWeight.bold : FontWeight.normal,
          ),
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildAddParticipantItem() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 2),
            color: Colors.grey[800],
          ),
          child: InkWell(
            onTap: _shareRoomLink,
            child: const Icon(
              Icons.person_add,
              color: Colors.white54,
              size: 40,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Invite",
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _shareRoomLink() {
    final roomLink = 'websonix:/joinaudio?roomId=${widget.roomId}';
    final webLink = 'https://websonix.world/joinaudio?roomId=${widget.roomId}';

    // Add a "Copy" option to the Share plus dialog
    Clipboard.setData(ClipboardData(text: webLink)).then((_) {
      // First copy to clipboard then show share dialog
      Share.share(
        "Join my audio room '${widget.roomName}'! $webLink",
        subject: "Join ${widget.roomName}",
      ).then((_) {
        // Show confirmation after sharing
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
              Text('Room link copied to clipboard and ready to share')),
        );
      });
    });
  }

  // New widget to display current DJ in a compact way
  Widget _buildCurrentDjIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.2),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.amber),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.music_note, color: Colors.amber, size: 16),
          SizedBox(width: 5),
          Text(
            _currentControllerId == FirebaseAuth.instance.currentUser?.uid
                ? "You are the DJ"
                : "DJ: ${_currentDJName ?? 'Unknown'}", // Use the updated DJ name
            style: TextStyle(
              color: Colors.amber,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  void _initializeSocketListeners() {
    if (_rouletteListener != null) {
      _socketService.removeRouletteListener(_rouletteListener!);
    }

    _rouletteListener = (data) {
      if (data['type'] == 'controller_changed') {
        final controllerId = data['controllerId'];
        final controllerName = data['controllerName'] ?? 'Anonymous';
        _handleControllerChanged(controllerId, controllerName, false);
      }
    };

    _socketService.addRouletteListener(_rouletteListener!);
  }

  Future<List<Map<String, dynamic>>> _fetchSongs() async {
    // Deprecated: Use NFT provider instead
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    if (!nftProvider.hasLoaded) {
      await nftProvider.fetchNfts();
    }
    return nftProvider.nfts;
  }

  void _showSongSelection(List<Map<String, dynamic>> songs) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: 400,
          child: ListView.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              return ListTile(
                title: Text(song['metadata']['name'] ?? 'Unknown Song'),
                subtitle: Text(song['artist'] ?? 'Unknown Artist'),
                onTap: () {
                  // Update the musicFileUrl with the selected song's URL
                  String musicFileUrl = song['musicFileUrl'] ?? '';
                  // Call your function to play the new song
                  _playNewSong(musicFileUrl);
                  Navigator.pop(context); // Close the modal
                },
              );
            },
          ),
        );
      },
    );
  }

  void _playNewSong(String musicFileUrl) async {
    // Update room document with new audio URL
    await FirebaseFirestore.instance
        .collection('audio_rooms')
        .doc(widget.roomId)
        .update({
      'audioUrl': musicFileUrl,
      'currentPosition': 0,
      'isPlaying': true,
      'lastUpdateTime': FieldValue.serverTimestamp(),
    });

    // Update local audio player
    await _audioPlayer.setSourceUrl(musicFileUrl);
    await _audioPlayer.resume();

    // Update local state for UI sync
    setState(() {
      _currentAudioUrl = musicFileUrl;
    });

    // Emit sync event with full state
    _socketService.sendSyncEvent({
      'type': 'audio_sync',
      'audioUrl': musicFileUrl,
      'currentPosition': 0,
      'isPlaying': true,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'controllerId': FirebaseAuth.instance.currentUser?.uid,
      'controllerName':
      FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous',
    });

    // Update local state
    _audioPlayer.setSourceUrl(musicFileUrl);
    _audioPlayer.resume();
  }

  void _showAddSongsModal() async {
    final nftProvider = Provider.of<NftProvider>(context, listen: false);
    if (!nftProvider.hasLoaded) {
      await nftProvider.fetchNfts();
    }
    final songs = nftProvider.nfts;
    if (songs.isNotEmpty) {
      _showSongSelection(songs);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No songs available to add.')),
      );
    }
  }

  Widget _buildNowPlayingList() {
    // For demo, show the current song as a card (replace with real data as needed)
    return Card(
      color: Colors.black54,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            image: const DecorationImage(
              image: AssetImage('lib/assets/chaleya.png'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        title: const Text('Song Name', style: TextStyle(color: Colors.white)),
        subtitle:
        const Text('Artist Name', style: TextStyle(color: Colors.white70)),
      ),
    );
  }

  Widget _buildNextOnQueueList() {
    // For demo, show two queued songs with avatars (replace with real data as needed)
    return Column(
      children: [
        Card(
          color: Colors.black45,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: const DecorationImage(
                  image: AssetImage('lib/assets/chaleya.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            title:
            const Text('Song Name', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Artist Name',
                style: TextStyle(color: Colors.white70)),
            trailing: CircleAvatar(
              backgroundImage: AssetImage('lib/assets/avatar.png'),
              radius: 16,
            ),
          ),
        ),
        Card(
          color: Colors.black45,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: const DecorationImage(
                  image: AssetImage('lib/assets/chaleya.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            title:
            const Text('Song Name', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Artist Name',
                style: TextStyle(color: Colors.white70)),
            trailing: CircleAvatar(
              backgroundImage: AssetImage('lib/assets/avatar.png'),
              radius: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSongSliderAndControls() {
    return Column(
      children: [
        Row(
          children: [
            Text(_formatTime(_currentPosition),
                style: const TextStyle(color: Colors.white70)),
            Expanded(
              child: Slider(
                value: _currentPosition.inSeconds.toDouble(),
                min: 0.0,
                max: _totalDuration.inSeconds.toDouble() > 0
                    ? _totalDuration.inSeconds.toDouble()
                    : 1.0,
                onChanged: _hasRouletteControl
                    ? (value) {
                  setState(() {
                    _currentPosition = Duration(seconds: value.toInt());
                  });
                }
                    : null,
                onChangeEnd: _hasRouletteControl
                    ? (value) {
                  _seekTo(Duration(seconds: value.toInt()));
                }
                    : null,
                activeColor: const Color(0xFFEC8136),
                inactiveColor: Colors.white24,
              ),
            ),
            Text(_formatTime(_totalDuration),
                style: const TextStyle(color: Colors.white70)),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.skip_previous,
                  color: Colors.white, size: 32),
              onPressed: _hasRouletteControl ? _playPreviousSong : null,
            ),
            IconButton(
              icon: Icon(
                  _isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  color: Colors.white,
                  size: 48),
              onPressed: _hasRouletteControl ? _togglePlayPause : null,
            ),
            IconButton(
              icon: const Icon(Icons.skip_next, color: Colors.white, size: 32),
              onPressed: _hasRouletteControl ? _playNextSong : null,
            ),
          ],
        ),
      ],
    );
  }

  void _toggleMic() {
    _toggleMicrophone();
  }

  void _playPreviousSong() {
    // TODO: Implement previous song logic
    debugPrint('Previous song button pressed');
  }

  void _playNextSong() {
    // TODO: Implement next song logic
    debugPrint('Next song button pressed');
  }

  // Remove the getter for _currentAudioUrl that uses _audioPlayer.sourceUrl
  // Use the _currentAudioUrl string state already present in the class

  Map<String, dynamic>? _getCurrentNft(NftProvider nftProvider) {
    final url = _currentAudioUrl;
    if (url == null || url.isEmpty) return null;
    try {
      return nftProvider.nfts.firstWhere(
            (nft) => nft['musicFileUrl'] == url,
      );
    } catch (e) {
      return null;
    }
  }

  Widget _buildMiniPlayerBar() {
    final nftProvider = Provider.of<NftProvider>(context);
    if (!_isPlayerReady || nftProvider.isLoading || !nftProvider.hasLoaded) {
      return Center(child: CircularProgressIndicator());
    }
    final currentNft = _getCurrentNft(nftProvider);
    String imageUrl =
        currentNft?['imageUrl'] ?? currentNft?['metadata']?['image'] ?? '';
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }
    final title = currentNft?['metadata']?['name'] ?? 'No Song';
    final artist = currentNft?['artist'] ?? '';
    return Container(
      height: 64,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF251A3A),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: imageUrl.isNotEmpty
                ? Image.network(imageUrl,
                width: 48, height: 48, fit: BoxFit.cover)
                : Image.asset('lib/assets/chaleya.png',
                width: 48, height: 48, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                Text(artist,
                    style:
                    const TextStyle(color: Colors.white70, fontSize: 12)),
                Row(
                  children: [
                    Text(_formatTime(_currentPosition),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 10)),
                    Expanded(
                      child: Slider(
                        value: _currentPosition.inSeconds.toDouble(),
                        min: 0.0,
                        max: _totalDuration.inSeconds.toDouble() > 0
                            ? _totalDuration.inSeconds.toDouble()
                            : 1.0,
                        onChanged: null, // Not interactive in mini bar
                        activeColor: const Color(0xFFEC8136),
                        inactiveColor: Colors.white24,
                      ),
                    ),
                    Text(_formatTime(_totalDuration),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white),
            onPressed: null, // Not interactive in mini bar
          ),
        ],
      ),
    );
  }

  Widget _buildFullPlayerOverlay() {
    final nftProvider = Provider.of<NftProvider>(context);
    if (!_isPlayerReady || nftProvider.isLoading || !nftProvider.hasLoaded) {
      return Center(child: CircularProgressIndicator());
    }
    final currentNft = _getCurrentNft(nftProvider);
    String imageUrl =
        currentNft?['imageUrl'] ?? currentNft?['metadata']?['image'] ?? '';
    if (imageUrl.startsWith('ipfs://')) {
      imageUrl = imageUrl.replaceFirst('ipfs://', 'https://ipfs.io/ipfs/');
    }
    final title = currentNft?['metadata']?['name'] ?? 'No Song';
    final artist = currentNft?['artist'] ?? '';
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: IconButton(
              icon: const Icon(Icons.keyboard_arrow_down,
                  color: Colors.white, size: 32),
              onPressed: _toggleFullPlayer,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: imageUrl.isNotEmpty
                ? Image.network(imageUrl,
                width: 240, height: 240, fit: BoxFit.cover)
                : Image.asset('lib/assets/chaleya.png',
                width: 240, height: 240, fit: BoxFit.cover),
          ),
          const SizedBox(height: 24),
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(artist,
              style: const TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Text(_formatTime(_currentPosition),
                    style:
                    const TextStyle(color: Colors.white70, fontSize: 12)),
                Expanded(
                  child: Slider(
                    value: _currentPosition.inSeconds.toDouble(),
                    min: 0.0,
                    max: _totalDuration.inSeconds.toDouble() > 0
                        ? _totalDuration.inSeconds.toDouble()
                        : 1.0,
                    onChanged: _hasRouletteControl
                        ? (value) {
                      setState(() {
                        _currentPosition =
                            Duration(seconds: value.toInt());
                      });
                    }
                        : null,
                    onChangeEnd: _hasRouletteControl
                        ? (value) {
                      _seekTo(Duration(seconds: value.toInt()));
                    }
                        : null,
                    activeColor: const Color(0xFFEC8136),
                    inactiveColor: Colors.white24,
                  ),
                ),
                Text(_formatTime(_totalDuration),
                    style:
                    const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          // Playback controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.skip_previous,
                    color: Colors.white, size: 32),
                onPressed: _hasRouletteControl ? _playPreviousSong : null,
              ),
              IconButton(
                icon: Icon(
                    _isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_filled,
                    color: Colors.white,
                    size: 48),
                onPressed: _hasRouletteControl ? _togglePlayPause : null,
              ),
              IconButton(
                icon:
                const Icon(Icons.skip_next, color: Colors.white, size: 32),
                onPressed: _hasRouletteControl ? _playNextSong : null,
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Redesigned mic button
          Center(
            child: GestureDetector(
              onTap: _toggleMic,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFA726), Color(0xFFFF7043)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withOpacity(0.4),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  _isMicEnabled ? Icons.mic : Icons.mic_off,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _showLeaveConfirmationDialog() async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Jam?'),
        content: const Text('Are you sure you want to leave the Jam?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, Leave'),
          ),
        ],
      ),
    ) ??
        false;
  }
}