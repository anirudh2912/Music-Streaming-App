import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import 'package:firebase_auth/firebase_auth.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;

  late socket_io.Socket socket;
  String? roomId;
  final List<void Function(Map)> _syncListeners = [];
  final Map<void Function(Map<String, dynamic>), Function> _rouletteListenerMap = {};

  SocketService._internal() {
    socket = socket_io.io('https://controla-szcl.onrender.com', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });

    socket.on('connect', (_) => print('✅ Socket connected'));
    socket.on('syncEvent', (data) {
      print('📥 RECEIVED SYNC EVENT: $data');
      for (var listener in _syncListeners) {
        listener(data);
      }
    });

    socket.on('disconnect', (_) => print('❌ Socket disconnected'));
  }

  void connect() {
    socket.connect();
  }

  void joinRoom({required String role, required String roomId, String? name, required String userId}) {
    this.roomId = roomId;
    final displayName = name ?? FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous';

    socket.emit('joinRoom', {
      'role': role,
      'roomId': roomId,
      'name': displayName,
      'userId': userId,
    });

    sendSyncEvent({
      'type': 'request_sync',
      'roomId': roomId,
    });
  }

  void sendSyncEvent(Map<String, dynamic> data) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final displayName = FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous';

    if (!data.containsKey('controllerId')) {
      data['controllerId'] = currentUserId;
    }
    
    if (!data.containsKey('controllerName')) {
      data['controllerName'] = displayName;
    }

    if (!data.containsKey('roomId') && roomId != null) {
      data['roomId'] = roomId;
    }

    print('📢 SENDING SYNC EVENT: $data');
    socket.emit('syncEvent', data);
  }

  void addSyncListener(void Function(Map) listener) {
    _syncListeners.add(listener);
  }

  void removeSyncListener(void Function(Map) listener) {
    _syncListeners.remove(listener);
  }

  void removeListeners() {
    _syncListeners.clear();
  }

  void sendRouletteEvent(Map<String, dynamic> data) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final displayName = FirebaseAuth.instance.currentUser?.displayName ?? 'Anonymous';

    if (currentUserId != null && !data.containsKey('controllerId')) {
      data['controllerId'] = currentUserId;
    }

    if (!data.containsKey('controllerName')) {
      data['controllerName'] = displayName;
    }

    print('📢 SENDING ROULETTE EVENT: $data');
    socket.emit('rouletteEvent', data);
  }

  void addRouletteListener(void Function(Map<String, dynamic>) listener) {
    void wrappedListener(dynamic data) {
      print('📥 RECEIVED ROULETTE EVENT: $data');
      if (data is Map) {
        final typedData = Map<String, dynamic>.from(data);
        listener(typedData);
      } else {
        print('⚠️ Received invalid roulette data format: $data');
      }
    }

    _rouletteListenerMap[listener] = wrappedListener;
    socket.on('rouletteEvent', wrappedListener);
  }

  void removeRouletteListener(void Function(Map<String, dynamic>) listener) {
    final wrapped = _rouletteListenerMap[listener] as void Function(dynamic)?;
    if (wrapped != null) {
      socket.off('rouletteEvent', wrapped);
      _rouletteListenerMap.remove(listener);
    }
  }

  void disconnect() {
    socket.disconnect();
  }
}