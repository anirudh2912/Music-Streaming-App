import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:stream_video_flutter/stream_video_flutter.dart' as stream_video;
import 'package:stream_video/stream_video.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';
import 'package:websonix/services/cosmos_rest_service.dart';

class LiveRoomScreenMulti extends StatefulWidget {
  const LiveRoomScreenMulti({super.key});

  @override
  State<LiveRoomScreenMulti> createState() => _LiveRoomScreenMultiState();
}

class _LiveRoomScreenMultiState extends State<LiveRoomScreenMulti> {
  final TextEditingController _sessionController = TextEditingController();
  bool isCreatingSession = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void dispose() {
    _sessionController.dispose();
    super.dispose();
  }

  Future<void> _createSession() async {
    if (_sessionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a session name')),
      );
      return;
    }
    setState(() => isCreatingSession = true);
    try {
      final user = firebase.FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not signed in');

      final sessionRef = await _cosmosService.insertOne('stream_sessions', {
        'name': _sessionController.text.trim(),
        'mainHostName': user.displayName ?? 'Anonymous',
        'mainHostId': user.uid,
        'mainHostEmail': user.email,
        'isActive': true,
        'isLive': false,
        'viewerCount': 0,
        'hostCount': 1,
        'createdAt': DateTime.now(),
      });

      final sessionId = sessionRef['id'] ?? sessionRef['_id'] ?? '';

      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.liveStream(),
        id: sessionId,
      );

      final connectOptions = stream_video.CallConnectOptions(
        camera: stream_video.TrackOption.enabled(),
        microphone: stream_video.TrackOption.enabled(),
      );

      final result = await call.getOrCreate(
        members: [
          stream_video.MemberRequest(
            userId: user.uid,
            role: 'host',
          ),
        ],
      );

      if (result.isFailure) {
        debugPrint('Failed to create call: ${result.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to create call: ${result.toString()}')),
        );
        await _cosmosService.deleteOne('stream_sessions', sessionId,
            extraHeaders: {'x-ms-documentdb-partitionkey': '["$sessionId"]'});
        return;
      }

      await call.join(connectOptions: connectOptions);

      await _cosmosService.insertOne('participants', {
        'userId': user.uid,
        'role': 'host',
        'active': true,
        'timestamp': DateTime.now(),
      });

      await Future.delayed(const Duration(milliseconds: 1000));

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HostLiveRoomScreenMulti(
            call: call,
            isMainHost: true,
            sessionId: sessionId,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error creating session: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating session: $e')),
      );
    } finally {
      if (mounted) setState(() => isCreatingSession = false);
    }
  }

  Future<void> _joinSession(String sessionId, bool asHost) async {
    try {
      final sessionSnapshot =
          await _cosmosService.findOne('stream_sessions', sessionId);
      if (sessionSnapshot == null || !(sessionSnapshot['isActive'] ?? false)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This session is no longer active.')),
        );
        return;
      }

      if (asHost) {
        final hostCount = sessionSnapshot['hostCount'] as int? ?? 1;
        if (hostCount >= 2) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Host slots are full. Join as a viewer instead.')),
          );
          return;
        }
      }

      final user = firebase.FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not signed in');

      final client = stream_video.StreamVideo.instance;
      final call = client.makeCall(
        callType: stream_video.StreamCallType.liveStream(),
        id: sessionId,
      );

      final connectOptions = stream_video.CallConnectOptions(
        camera: asHost
            ? stream_video.TrackOption.enabled()
            : stream_video.TrackOption.disabled(),
        microphone: asHost
            ? stream_video.TrackOption.enabled()
            : stream_video.TrackOption.disabled(),
      );

      if (asHost) {
        final result = await call.getOrCreate(
          members: [
            stream_video.MemberRequest(
              userId: user.uid,
              role: 'host',
            ),
          ],
        );

        if (result.isFailure) {
          debugPrint('Failed to add host: ${result.toString()}');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to add host: ${result.toString()}')),
          );
          return;
        }

        await _cosmosService.updateOne('stream_sessions', sessionId,
            {'hostCount': (sessionSnapshot['hostCount'] as int? ?? 1) + 1});
        await _cosmosService.insertOne('participants', {
          'userId': user.uid,
          'role': 'host',
          'active': true,
          'timestamp': DateTime.now(),
        });
      }

      final joinResult = await call.join(connectOptions: connectOptions);
      if (joinResult.isSuccess) {
        if (asHost) {
          final participant = call.state.value.callParticipants
              .firstWhereOrNull((p) => p.userId == user.uid);
          debugPrint('Host joined: ${user.uid}, '
              'Video track: ${participant?.videoTrack != null}, '
              'Audio track: ${participant?.audioTrack != null}, '
              'Roles: ${participant?.roles}');
        }
        if (!asHost) {
          await _cosmosService.updateOne('stream_sessions', sessionId, {
            'viewerCount': (sessionSnapshot['viewerCount'] as int? ?? 0) + 1
          });
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => asHost
                ? HostLiveRoomScreenMulti(
                    call: call,
                    isMainHost: false,
                    sessionId: sessionId,
                  )
                : StreamSessionViewerScreen(
                    call: call,
                    sessionId: sessionId,
                  ),
          ),
        );
      } else {
        debugPrint('Failed to join call: ${joinResult.toString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to join call: ${joinResult.toString()}')),
        );
      }
    } catch (e) {
      debugPrint('Error joining session: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining session: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E102A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E102A),
        title: const Text(
          'Stream Sessions',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _sessionController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Enter Session Name',
                        hintStyle: const TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(color: Colors.white),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(color: Colors.white),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide:
                              const BorderSide(color: Colors.pinkAccent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7A45E5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                    onPressed: isCreatingSession ? null : _createSession,
                    child: isCreatingSession
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Create Session"),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: _cosmosService.find('stream_sessions', null),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      debugPrint('FutureBuilder error: ${snapshot.error}');
                      return const Center(
                        child: Text(
                          'Error loading sessions',
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(
                          child:
                              CircularProgressIndicator(color: Colors.white));
                    }
                    final sessions = snapshot.data!;
                    if (sessions.isEmpty) {
                      return const Center(
                        child: Text(
                          "No active stream sessions",
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: sessions.length,
                      itemBuilder: (context, index) {
                        final session = sessions[index];
                        final data = session as Map<String, dynamic>;
                        final hostCount = data['hostCount'] as int? ?? 1;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8.0),
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFF30164F),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data['name'] ?? 'Unnamed Session',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 24),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Host: ${data['mainHostName'] ?? 'Unknown'} ($hostCount/2 hosts)",
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  if (hostCount < 2)
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF7A45E5),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 6),
                                      ),
                                      onPressed: () =>
                                          _joinSession(data['_id'], true),
                                      child: const Text("Join as Host"),
                                    ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF7A45E5),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 6),
                                    ),
                                    onPressed: () =>
                                        _joinSession(data['_id'], false),
                                    child: const Text("Watch"),
                                  ),
                                ],
                              ),
                            ],
                          ),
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
    );
  }
}

class HostLiveRoomScreenMulti extends StatefulWidget {
  final stream_video.Call call;
  final bool isMainHost;
  final String sessionId;

  const HostLiveRoomScreenMulti({
    super.key,
    required this.call,
    required this.isMainHost,
    required this.sessionId,
  });

  @override
  State<HostLiveRoomScreenMulti> createState() =>
      _HostLiveRoomScreenMultiState();
}

class _HostLiveRoomScreenMultiState extends State<HostLiveRoomScreenMulti> {
  late StreamSubscription<stream_video.CallState> _callStateSubscription;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _callStateSubscription = widget.call.state.valueStream
        .distinct((previous, current) => previous.status != current.status)
        .listen((event) {
      for (var participant in event.callParticipants) {
        debugPrint('Host - Participant: ${participant.userId}, '
            'Video track: ${participant.videoTrack != null}, '
            'Audio track: ${participant.audioTrack != null}, '
            'Roles: ${participant.roles}');
      }
      if (event.status is stream_video.CallStatusDisconnected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Disconnected. Please check your network and try again.'),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _callStateSubscription.cancel();
    super.dispose();
  }

  Future<void> _endSession() async {
    try {
      debugPrint('Ending session: ${widget.sessionId}');
      await widget.call.end();
      await widget.call.leave();
      await _cosmosService.updateOne('stream_sessions', widget.sessionId, {
        'isActive': false,
        'isLive': false,
      });
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error ending session: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error ending session: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: widget.call.state.valueStream.distinct(
        (previous, current) =>
            previous.isBackstage == current.isBackstage &&
            previous.endedAt == current.endedAt &&
            const DeepCollectionEquality().equals(
              previous.callParticipants,
              current.callParticipants,
            ),
      ),
      initialData: widget.call.state.value,
      builder: (context, snapshot) {
        final callState = snapshot.data!;

        return Scaffold(
          backgroundColor: const Color(0xFF1E102A),
          appBar: AppBar(
            title: const Text('Stream Session Control'),
            backgroundColor: const Color(0xFF1E102A),
            actions: [
              JoinRequestsButton(
                  sessionId: widget.sessionId, call: widget.call),
            ],
          ),
          body: Builder(
            builder: (context) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              } else if (callState.isBackstage) {
                return BackstageWidget(
                  callState: callState,
                  call: widget.call,
                  sessionId: widget.sessionId,
                  isMainHost: widget.isMainHost,
                );
              } else if (callState.endedAt != null) {
                return SessionEndedWidget(
                  callState: callState,
                  call: widget.call,
                  sessionId: widget.sessionId,
                );
              } else {
                return SessionLiveWidget(
                  call: widget.call,
                  sessionId: widget.sessionId,
                );
              }
            },
          ),
        );
      },
    );
  }
}

class StreamSessionViewerScreen extends StatefulWidget {
  final stream_video.Call call;
  final String sessionId;

  const StreamSessionViewerScreen({
    super.key,
    required this.call,
    required this.sessionId,
  });

  @override
  State<StreamSessionViewerScreen> createState() =>
      _StreamSessionViewerScreenState();
}

class _StreamSessionViewerScreenState extends State<StreamSessionViewerScreen> {
  late StreamSubscription<stream_video.CallState> _callStateSubscription;
  bool _navigated = false;
  bool _promotingToHost = false;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _callStateSubscription =
        widget.call.state.valueStream.listen((event) async {
      final user = firebase.FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final me =
          event.callParticipants.firstWhereOrNull((p) => p.userId == user.uid);
      if (me != null) {
        debugPrint('Viewer - Participant: ${me.userId}, '
            'Video track: ${me.videoTrack != null}, '
            'Audio track: ${me.audioTrack != null}, '
            'Roles: ${me.roles}');

        if (me.roles.contains('host') && mounted && !_navigated) {
          _navigated = true;
          _promotingToHost = true;
          await _callStateSubscription.cancel();
          if (!mounted) return;
          await widget.call.setCameraEnabled(enabled: true);
          await widget.call.setMicrophoneEnabled(enabled: true);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => HostLiveRoomScreenMulti(
                call: widget.call,
                isMainHost: false,
                sessionId: widget.sessionId,
              ),
            ),
          );
        }
      }
      if (event.status is stream_video.CallStatusDisconnected && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Disconnected. Please check your network and try again.'),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _callStateSubscription.cancel();
    if (!_promotingToHost) {
      widget.call.leave();
      _cosmosService.updateOne('stream_sessions', widget.sessionId, {
        'viewerCount': 0 // This will be decremented by the service
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E102A),
      appBar: AppBar(
        title: const Text('Stream Session'),
        backgroundColor: const Color(0xFF1E102A),
      ),
      body: Column(
        children: [
          Expanded(
            child: stream_video.LivestreamPlayer(call: widget.call),
          ),
          ElevatedButton(
            onPressed: () async {
              final user = firebase.FirebaseAuth.instance.currentUser;
              if (user == null) return;
              await _cosmosService.insertOne('join_requests', {
                'userId': user.uid,
                'userName': user.displayName ?? 'Anonymous',
                'status': 'pending',
                'timestamp': DateTime.now(),
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Join request sent!')),
              );
            },
            child: const Text('Request to Join as Host'),
          ),
        ],
      ),
    );
  }
}

class BackstageWidget extends StatelessWidget {
  BackstageWidget({
    super.key,
    required this.callState,
    required this.call,
    required this.sessionId,
    required this.isMainHost,
  });

  final stream_video.CallState callState;
  final stream_video.Call call;
  final String sessionId;
  final bool isMainHost;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  Widget build(BuildContext context) {
    final startsAt = callState.startsAt;
    final waitingParticipants = callState.callParticipants
        .where((p) => !p.roles.contains('host'))
        .toList();
    // Use Firestore hostCount instead of callState to ensure accuracy
    return FutureBuilder<Map<String, dynamic>?>(
      future: _cosmosService.findOne('stream_sessions', sessionId),
      builder: (context, snapshot) {
        int hostCount = 1;
        if (snapshot.hasData) {
          hostCount = snapshot.data!['hostCount'] as int? ?? 1;
        }
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                startsAt != null
                    ? 'Session starting at ${DateFormat('HH:mm').format(startsAt.toLocal())}'
                    : 'Session starting soon',
                style: const TextStyle(color: Colors.white, fontSize: 20),
              ),
              Text(
                'Hosts: $hostCount/2',
                style: const TextStyle(color: Colors.white70),
              ),
              if (waitingParticipants.isNotEmpty)
                Text(
                  '${waitingParticipants.length} viewers waiting',
                  style: const TextStyle(color: Colors.white70),
                ),
              const SizedBox(height: 16),
              if (isMainHost)
                ElevatedButton(
                  onPressed: () async {
                    try {
                      debugPrint('Main host going live: $sessionId');
                      await call.goLive();
                      await _cosmosService.updateOne(
                          'stream_sessions', sessionId, {'isLive': true});
                    } catch (e) {
                      debugPrint('Error going live: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error going live: $e')),
                      );
                    }
                  },
                  child: const Text('Go Live'),
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xFF7A45E5),
                  ),
                ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () async {
                  try {
                    debugPrint(
                        'Leaving session: $sessionId, isMainHost: $isMainHost');
                    await call.leave();
                    if (isMainHost) {
                      await _cosmosService
                          .updateOne('stream_sessions', sessionId, {
                        'isActive': false,
                        'isLive': false,
                      });
                    } else {
                      await _cosmosService.updateOne('stream_sessions',
                          sessionId, {'hostCount': hostCount - 1});
                      await _cosmosService.deleteOne('participants',
                          firebase.FirebaseAuth.instance.currentUser!.uid);
                    }
                    Navigator.pop(context);
                  } catch (e) {
                    debugPrint('Error leaving session: $e');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error leaving session: $e')),
                    );
                  }
                },
                child: const Text('Leave Session'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.red,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class SessionEndedWidget extends StatefulWidget {
  const SessionEndedWidget({
    super.key,
    required this.callState,
    required this.call,
    required this.sessionId,
  });

  final stream_video.CallState callState;
  final stream_video.Call call;
  final String sessionId;

  @override
  State<SessionEndedWidget> createState() => _SessionEndedWidgetState();
}

class _SessionEndedWidgetState extends State<SessionEndedWidget> {
  late Future<stream_video.Result<List<stream_video.CallRecording>>>
      _recordingsFuture;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  void initState() {
    super.initState();
    _recordingsFuture = widget.call.listRecordings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E102A),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            debugPrint('Leaving ended session: ${widget.sessionId}');
            widget.call.leave();
            _cosmosService.updateOne('stream_sessions', widget.sessionId, {
              'isActive': false,
              'isLive': false,
            });
            Navigator.pop(context);
          },
        ),
        backgroundColor: const Color(0xFF1E102A),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Session has ended',
              style: TextStyle(color: Colors.white, fontSize: 20),
            ),
            FutureBuilder(
              future: _recordingsFuture,
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.isSuccess) {
                  final recordings = snapshot.requireData.getDataOrNull();

                  if (recordings == null || recordings.isEmpty) {
                    return const Text(
                      'No recordings found',
                      style: TextStyle(color: Colors.white70),
                    );
                  }

                  return Column(
                    children: [
                      const Text(
                        'Watch recordings',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      ListView.builder(
                        shrinkWrap: true,
                        itemCount: recordings.length,
                        itemBuilder: (context, index) {
                          final recording = recordings[index];
                          return ListTile(
                            title: Text(
                              recording.url,
                              style: const TextStyle(color: Colors.white),
                            ),
                            onTap: () {
                              // Implement recording playback logic
                            },
                          );
                        },
                      ),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class SessionLiveWidget extends StatelessWidget {
  SessionLiveWidget({
    super.key,
    required this.call,
    required this.sessionId,
  });

  final stream_video.Call call;
  final String sessionId;
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: call.state.valueStream.distinct(
        (previous, current) =>
            previous.isBackstage == current.isBackstage &&
            previous.endedAt == current.endedAt &&
            const DeepCollectionEquality().equals(
              previous.callParticipants
                  .map((p) => {
                        'userId': p.userId,
                        'roles': p.roles,
                        'videoTrack': p.videoTrack != null,
                        'audioTrack': p.audioTrack != null,
                      })
                  .toList(),
              current.callParticipants
                  .map((p) => {
                        'userId': p.userId,
                        'roles': p.roles,
                        'videoTrack': p.videoTrack != null,
                        'audioTrack': p.audioTrack != null,
                      })
                  .toList(),
            ),
      ),
      initialData: call.state.value,
      builder: (context, snapshot) {
        final callState = snapshot.data!;
        // Include participants with 'host' role or active video track
        final hosts = callState.callParticipants
            .where((e) => e.roles.contains('host') || e.videoTrack != null)
            .toList();

        // Debug logging to verify hosts and their tracks
        debugPrint('Hosts: ${hosts.map((h) => h.userId).toList()}');
        for (var host in hosts) {
          debugPrint('Host ${host.userId}: '
              'Video track: ${host.videoTrack != null}, '
              'Audio track: ${host.audioTrack != null}, '
              'Roles: ${host.roles}');
        }

        return stream_video.StreamCallContainer(
          call: call,
          callContentBuilder: (context, call, state) {
            if (hosts.isEmpty) {
              return const Center(
                child: Text(
                  "No host video available",
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            return stream_video.StreamCallContent(
              call: call,
              callState: callState,
              callAppBarBuilder: (context, call, callState) =>
                  stream_video.CallAppBar(
                call: call,
                showBackButton: false,
                title: Text(
                  'Viewers: ${callState.callParticipants.length - hosts.length}',
                  style: const TextStyle(color: Colors.white),
                ),
                onLeaveCallTap: () async {
                  try {
                    debugPrint('Stopping live session: $sessionId');
                    await call.stopLive();
                    await call.leave();
                    await _cosmosService
                        .updateOne('stream_sessions', sessionId, {
                      'isActive': false,
                      'isLive': false,
                    });
                    Navigator.pop(context);
                  } catch (e) {
                    debugPrint('Error ending session: $e');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error ending session: $e')),
                    );
                  }
                },
              ),
              callParticipantsBuilder: (context, call, state) {
                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, // Display two videos side by side
                    crossAxisSpacing: 8.0,
                    mainAxisSpacing: 8.0,
                    childAspectRatio:
                        0.75, // Adjust aspect ratio for better video display
                  ),
                  padding: const EdgeInsets.all(8.0),
                  itemCount: hosts.length,
                  itemBuilder: (context, index) {
                    final participant = hosts[index];
                    return stream_video.StreamCallParticipant(
                      call: call,
                      participant: participant,
                      showSpeakerBorder: false,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class JoinRequestsButton extends StatelessWidget {
  final String sessionId;
  final stream_video.Call call;
  JoinRequestsButton({required this.sessionId, required this.call});
  final CosmosRestService _cosmosService = CosmosRestService();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _cosmosService.find('join_requests'),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }
        final requests = snapshot.data!;
        return IconButton(
          icon: const Icon(Icons.group_add, color: Colors.white),
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Join Requests'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: requests.map((doc) {
                    final data = doc as Map<String, dynamic>;
                    return ListTile(
                      title: Text(data['userName'] ?? 'Unknown'),
                      subtitle: Text(data['userId']),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () async {
                              // Accept: promote to host
                              await _cosmosService.updateOne('join_requests',
                                  data['_id'], {'status': 'accepted'});
                              // Promote in Stream
                              await call.updateCallMembers(
                                updateMembers: [
                                  stream_video.UserInfo(
                                    id: data['userId'],
                                    role: 'host',
                                  ),
                                ],
                              );
                              // Update Firestore participants
                              await _cosmosService.insertOne('participants', {
                                'userId': data['userId'],
                                'role': 'host',
                                'active': true,
                                'timestamp': DateTime.now(),
                              });
                              await _cosmosService.updateOne('stream_sessions',
                                  sessionId, {'hostCount': 1});
                              Navigator.pop(context);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () async {
                              await _cosmosService.deleteOne(
                                  'join_requests', data['_id']);
                              Navigator.pop(context);
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
