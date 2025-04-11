import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:websonix/services/socket_service.dart';
import 'roulette_service.dart';
import 'package:flutter/services.dart';
import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';

class AudioRoomScreen extends StatefulWidget {
  final String? initialRoomId;
  
  const AudioRoomScreen({super.key, this.initialRoomId});

  @override
  State<AudioRoomScreen> createState() => _AudioRoomScreenState();
}

class _AudioRoomScreenState extends State<AudioRoomScreen> {
  final TextEditingController _roomController = TextEditingController();
  bool isCreatingRoom = false;
  String? joinRoomId; 
  bool _isJoiningRoom = false;
  bool _isJoiningAudioRoom = false;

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
             uri.host == 'www.wbs.com' && 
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

        // After successful call.join() and before navigating:
        final socketService = SocketService(); // or get your singleton instance
        socketService.connect();
        socketService.joinRoom(role: 'host', roomId: roomRef.id);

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
        debugPrint('Joined audio room: $roomId');

        final socketService = SocketService(); // reuse the singleton
        socketService.connect();
        socketService.joinRoom(
            role: 'listener',
            roomId: roomId,
            name: FirebaseAuth.instance.currentUser?.displayName ?? "Anonymous");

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
            ),
          ),
        );
      } else {
        debugPrint('Failed to join audio room: ${joinResult.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join audio room: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error joining audio room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining audio room: $e')),
      );
    }
    finally {
    _isJoiningAudioRoom = false;
  }
  }

@override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Audio Rooms")),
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
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _roomController,
                decoration: const InputDecoration(
                  hintText: "Enter Music Room Name",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: isCreatingRoom ? null : _createAudioRoom,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: isCreatingRoom
                    ? const CircularProgressIndicator()
                    : const Text("Create Music Room"),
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

  const AudioStreamView({
    super.key,
    required this.audioCall,
    required this.roomId,
    required this.isHost,
  });

  @override
  State<AudioStreamView> createState() => _AudioStreamViewState();
}

class _AudioStreamViewState extends State<AudioStreamView> {
  late RouletteService _rouletteService;
  bool _isRouletteActive = false;
  String _currentControllerId = '';
  bool _hasRouletteControl = false;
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

  // Add this method to the _AudioStreamViewState class
void _shareRoomLink() {
  final roomLink = 'websonix://joinaudio?roomId=${widget.roomId}';
  final webLink = 'https://www.wbs.com/joinaudio?roomId=${widget.roomId}';
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Share Room'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Share this link with friends to join your audio room:'),
          const SizedBox(height: 10),
          InkWell(
            onTap: () {
              // Copy to clipboard
              Clipboard.setData(ClipboardData(text: webLink));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Link copied to clipboard')),
              );
              Navigator.pop(context);
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(5),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(webLink, style: const TextStyle(fontWeight: FontWeight.bold))),
                  const Icon(Icons.content_copy),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

@override
void initState() {
  super.initState();
  _initializeSocketService();
  _socketService.addRouletteListener(_handleRouletteEvent);
  // Add a proper definition of _handleIncomingLinks for this class
  _handleIncomingLinks();
  // Rest of your existing code...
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
    onControllerChanged: _handleControllerChanged,
  );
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

// Add this method to _AudioStreamViewState
void _handleIncomingLinks() {
  // For links that open the app
  final appLinks = AppLinks();
  
  // Handle links while app is running - for audio room specifically
  appLinks.uriLinkStream.listen((Uri? uri) {
    if (uri != null) {
      // Check if this is a share link for the current room
      if ((uri.scheme == 'websonix' && uri.host == 'joinaudio') ||
          ((uri.scheme == 'http' || uri.scheme == 'https') && 
           uri.host == 'www.wbs.com' && 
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


  

void _handleControllerChanged(String userId) {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
  final wasController = _hasRouletteControl;
  
  // Clear previous controller state for all users
  setState(() {
    _currentControllerId = userId;
    _hasRouletteControl = userId == currentUserId;
  });
  
  // Store the controller info in Firestore for persistence
  FirebaseFirestore.instance
      .collection('audio_rooms')
      .doc(widget.roomId)
      .update({
    'currentControllerId': userId,
    'lastControllerChangeTime': FieldValue.serverTimestamp(),
  }).catchError((error) {
    debugPrint('Error updating controller info: $error');
  });
  
  // Broadcast controller change to all clients
  _socketService.sendRouletteEvent({
    'type': 'controller_changed',
    'controllerId': userId,
    'controllerName': _hasRouletteControl ? 
      (FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous') : null,
    'timestamp': DateTime.now().millisecondsSinceEpoch,
  });
  
  // If this user gained control, emit audio state
  if (_hasRouletteControl && !wasController) {
    Future.delayed(const Duration(milliseconds: 200), () {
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
        batch.set(docRef, {
          'name': participant.name ?? 'Anonymous',
          'joinedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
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
      final controllerName = eventData['controllerName'];
      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
      
      // Always set hasRouletteControl to false first before checking
      setState(() {
        _currentControllerId = controllerId;
        _hasRouletteControl = controllerId == currentUserId;
      });
      
      // Show notification about who has control
      if (controllerName != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$controllerName now has control of the music')),
        );
      }
      break;
      
    case 'controller_sync':
      // Only process if you're not the controller
      if (!_hasRouletteControl) {
        // Apply audio state synchronization
        final isPlaying = eventData['isPlaying'] ?? false;
        final currentPosition = eventData['currentPosition'] ?? 0;
        
        debugPrint('Roulette sync: position=$currentPosition, playing=$isPlaying');
        
        // If position is 0 and was playing before, something might be wrong
        if (currentPosition == 0 && _isPlaying && _currentPosition.inMilliseconds > 1000) {
          debugPrint('Warning: Unexpected position reset to 0, ignoring');
          return;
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
    );

    _socketService.addSyncListener(_handleSyncEvent);
    setState(() {
      _socketInitialized = true; // Set flag when initialization is complete
    });
  }

  void _handleSyncEvent(Map data) {
    // Handle audio player sync events from the socket
    if (data['type'] == 'audio_sync') {
      if (!widget.isHost) {
        // Only listeners sync with host
        final isPlaying = data['isPlaying'] ?? false;
        final currentPosition = data['currentPosition'] ?? 0;

        debugPrint(
            'Received sync: position=$currentPosition, playing=$isPlaying');

        // If there's a significant difference in position, update
        if ((currentPosition - _currentPosition.inMilliseconds).abs() > 500) {
          debugPrint('Seeking to $currentPosition ms');
          _audioPlayer.seek(Duration(milliseconds: currentPosition));
        }

        // Ensure play/pause state is in sync (with slight delay to allow seek to complete)
        Future.delayed(Duration(milliseconds: 100), () {
          if (isPlaying && !_isPlaying) {
            debugPrint('Resuming playback from sync');
            _audioPlayer.resume();
          } else if (!isPlaying && _isPlaying) {
            debugPrint('Pausing playback from sync');
            _audioPlayer.pause();
          }
        });
      }
    }
  }

  void _setupAudioPlayer() {
    // Listen to audio player state changes
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });

        // If host, emit play state changes to all listeners
        if (widget.isHost) {
          _emitAudioState();
        }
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

        // If host, emit position updates more frequently
        if (widget.isHost) {
          // Send updates every 2 seconds or on significant changes
          if (position.inSeconds % 2 == 0 ||
              (_isPlaying &&
                  (position.inSeconds - _lastSyncTime.inSeconds).abs() > 3)) {
            _lastSyncTime = position;
            _emitAudioState();
          }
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

        // If host, notify listeners about completion
        if (widget.isHost) {
          _emitAudioState();
        }
      }
    });
  }

  

void _emitAudioState() {
  // Create payload with current audio state
  final payload = {
    'type': _isRouletteActive && _hasRouletteControl ? 'controller_sync' : 'audio_sync',
    'isPlaying': _isPlaying,
    'currentPosition': _currentPosition.inMilliseconds,
    'timestamp': DateTime.now().millisecondsSinceEpoch,
    'audioUrl': _audioUrl,
    'controllerId': FirebaseAuth.instance.currentUser?.uid,
  };
  
  debugPrint('Emitting state: ${payload['type']}, position=${payload['currentPosition']}, playing=${payload['isPlaying']}');
  
  // Send sync event through the appropriate channel
  if (_isRouletteActive && _hasRouletteControl) {
    _socketService.sendRouletteEvent(payload);
  } else if (widget.isHost) {
    _socketService.sendSyncEvent(payload);
  }

  // Update Firestore for persistence
  FirebaseFirestore.instance
      .collection('audio_rooms')
      .doc(widget.roomId)
      .update({
    'isPlaying': _isPlaying,
    'currentPosition': _currentPosition.inMilliseconds,
    'lastUpdateTime': DateTime.now().millisecondsSinceEpoch,
  }).catchError((error) {
    debugPrint('Error updating room info: $error');
  });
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
  // Only let host or current controller control playback
  if (widget.isHost || _hasRouletteControl) {
    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.resume();
    }
    
    // Emit control event to sync with others
    _emitAudioState();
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
  if (widget.isHost || _hasRouletteControl) {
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
          color: _hasRouletteControl ? Colors.amber.withOpacity(0.2) : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _hasRouletteControl ? Colors.amber : Colors.grey.withOpacity(0.3),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.casino, 
                  color: _hasRouletteControl ? Colors.amber : Colors.grey
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _hasRouletteControl ? 
                      "You are the DJ now!" : 
                      "DJ Roulette Mode Active",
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
              _hasRouletteControl ? 
                "You can control the music for everyone" : 
                "DJ control rotates randomly every 20 seconds",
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
            Icon(Icons.casino, color: _isRouletteActive ? Colors.amber : Colors.grey),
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
                  .where((p) => p.sessionId != callState.localParticipant?.sessionId)
                  .toList();
                  
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: participants.map((participant) {
                    final isController = _currentControllerId == participant.userId;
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
  setState(() {
    _isRouletteActive = true;
  });
  
  _rouletteService.startRoulette();
  
  _socketService.sendRouletteEvent({
    'type': 'start_roulette',
    'roomId': widget.roomId,
  });
}



void _stopRoulette() {
  final hostId = widget.isHost ? FirebaseAuth.instance.currentUser?.uid : null;
  
  setState(() {
    _isRouletteActive = false;
    _hasRouletteControl = widget.isHost;
  });
  
  _rouletteService.stopRoulette();
  
  _socketService.sendRouletteEvent({
    'type': 'stop_roulette',
    'roomId': widget.roomId,
    'hostId': hostId,  // Include host ID to return control
  });
  
  // If this is the host, ensure audio state is synced
  if (widget.isHost) {
    Future.delayed(const Duration(milliseconds: 100), () {
      _emitAudioState();
    });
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


  @override
  Widget build(BuildContext context) {
    if (!_socketInitialized) {
      return const Center(
          child: CircularProgressIndicator()); // Show loading indicator
    }
    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.isHost ? "Music Room (Host)" : "Music Room (Listener)"),
        actions: [
              if (widget.isHost)
      IconButton(
        icon: const Icon(Icons.share),
        onPressed: _shareRoomLink,
      ),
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
    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8.0),
    overlayShape: RoundSliderOverlayShape(overlayRadius: 16.0),
  ),
  child: Slider(
  value: _currentPosition.inSeconds.toDouble(),
  min: 0.0,
  max: _totalDuration.inSeconds.toDouble() > 0
      ? _totalDuration.inSeconds.toDouble()
      : 1.0,
  // Enable slider only if user has control
  onChanged: (widget.isHost && !_isRouletteActive) || _hasRouletteControl
      ? (value) {
          setState(() {
            _currentPosition = Duration(seconds: value.toInt());
          });
        }
      : null,
  onChangeEnd: (widget.isHost && !_isRouletteActive) || _hasRouletteControl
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

                _buildRouletteControls(),

                // Controls
Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: [
    IconButton(
      icon: Icon(_isPlaying
          ? Icons.pause_circle_outline
          : Icons.play_circle_outline),
      onPressed: (widget.isHost || _hasRouletteControl) ? _togglePlayPause : null, // Add a null check
    ),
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