import 'package:socket_io_client/socket_io_client.dart' as socket_io;

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;

  late socket_io.Socket socket;
  final List<void Function(Map)> _syncListeners = [];

  // Store roulette listener mappings
  final Map<void Function(Map<String, dynamic>), Function> _rouletteListenerMap = {};

  SocketService._internal() {
    socket = socket_io.io('https://controla-20e1.onrender.com', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });

    socket.on('connect', (_) => print('✅ Socket connected'));
    socket.on('syncEvent', (data) {
      for (var listener in _syncListeners) {
        listener(data);
      }
    });

    socket.on('disconnect', (_) => print('❌ Socket disconnected'));
  }

  void connect() {
    socket.connect();
  }

  void joinRoom({required String role, required String roomId, String? name}) {
    socket.emit('joinRoom', {
      'role': role,
      'roomId': roomId,
      if (name != null) 'name': name,
    });
  }

  void sendSyncEvent(Map<String, dynamic> data) {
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
    socket.emit('rouletteEvent', data);
  }

  void addRouletteListener(void Function(Map<String, dynamic>) listener) {
    // Wrap the listener to match dynamic signature
    void wrappedListener(dynamic data) => listener(data as Map<String, dynamic>);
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
