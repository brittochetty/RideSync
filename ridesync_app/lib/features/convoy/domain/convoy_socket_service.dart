import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/network/api_client.dart';

/// Live GPS telemetry broadcast for a single rider in the convoy.
class LiveRiderLocation {
  final String userId;
  final String name;
  final String role;
  final double latitude;
  final double longitude;
  final double speedKmh;
  final DateTime updatedAt;

  const LiveRiderLocation({
    required this.userId,
    required this.name,
    required this.role,
    required this.latitude,
    required this.longitude,
    this.speedKmh = 0,
    required this.updatedAt,
  });

  factory LiveRiderLocation.fromJson(Map<String, dynamic> json) {
    return LiveRiderLocation(
      userId: (json['userId'] ?? '').toString(),
      name: (json['name'] ?? 'Rider').toString(),
      role: (json['role'] ?? 'member').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      speedKmh: (json['speed'] as num?)?.toDouble() ?? 0,
      updatedAt: DateTime.now(),
    );
  }
}

/// One-tap status reaction broadcast to the convoy room.
class RiderReactionEvent {
  final String userId;
  final String name;
  final String reaction;
  final DateTime timestamp;

  const RiderReactionEvent({
    required this.userId,
    required this.name,
    required this.reaction,
    required this.timestamp,
  });

  factory RiderReactionEvent.fromJson(Map<String, dynamic> json) {
    return RiderReactionEvent(
      userId: (json['userId'] ?? '').toString(),
      name: (json['name'] ?? 'Rider').toString(),
      reaction: (json['reaction'] ?? '').toString(),
      timestamp: DateTime.now(),
    );
  }
}

/// Abstract real-time transport contract for convoy telemetry and Family Watch.
abstract class IConvoySocketService {
  Stream<LiveRiderLocation> get locationStream;
  Stream<RiderReactionEvent> get reactionStream;
  Stream<int> get riderCountStream;
  bool get isConnected;

  void connectAndJoin(String rideCode);
  void emitLocation({
    required String rideCode,
    required String userId,
    required String name,
    required String role,
    required double latitude,
    required double longitude,
    required double speedKmh,
  });
  void emitReaction({
    required String rideCode,
    required String userId,
    required String name,
    required String reaction,
  });
  void disconnect();
}

/// Concrete [IConvoySocketService] using Native WebSockets (`web_socket_channel`)
/// with 15s heartbeat pings and automatic exponential-backoff reconnection.
class ConvoySocketServiceImpl implements IConvoySocketService {
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  String? _activeRideCode;
  bool _manualDisconnect = false;
  bool _connected = false;
  int _reconnectAttempt = 0;

  final _locationCtrl = StreamController<LiveRiderLocation>.broadcast();
  final _reactionCtrl = StreamController<RiderReactionEvent>.broadcast();
  final _countCtrl = StreamController<int>.broadcast();

  @override
  Stream<LiveRiderLocation> get locationStream => _locationCtrl.stream;

  @override
  Stream<RiderReactionEvent> get reactionStream => _reactionCtrl.stream;

  @override
  Stream<int> get riderCountStream => _countCtrl.stream;

  @override
  bool get isConnected => _connected;

  Uri get _wsUri {
    final httpBase = ApiClient.defaultBaseUrl.replaceFirst('/api', '');
    final parsed = Uri.parse(httpBase);
    final scheme = parsed.scheme == 'https' ? 'wss' : 'ws';
    return parsed.replace(scheme: scheme, path: '/ws');
  }

  @override
  void connectAndJoin(String rideCode) {
    _manualDisconnect = false;
    _activeRideCode = rideCode.trim().toUpperCase();
    _reconnectAttempt = 0;
    _openConnection();
  }

  void _openConnection() {
    _cleanupSocket();
    final code = _activeRideCode;
    if (code == null || _manualDisconnect) return;

    try {
      _channel = WebSocketChannel.connect(_wsUri);
      _connected = true;
      _reconnectAttempt = 0;

      _sendJson({'type': 'join-ride', 'rideCode': code});

      _pingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        _sendJson({'type': 'ping'});
      });

      _channelSub = _channel!.stream.listen(
        _handleMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: () => _scheduleReconnect(),
        cancelOnError: true,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _handleMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is! Map) return;
      final data = Map<String, dynamic>.from(decoded);
      final type = data['type'];

      if (type == 'receive-location') {
        _locationCtrl.add(LiveRiderLocation.fromJson(data));
      } else if (type == 'receive-reaction') {
        _reactionCtrl.add(RiderReactionEvent.fromJson(data));
      } else if (type == 'rider-count-update' && data['count'] != null) {
        _countCtrl.add((data['count'] as num).toInt());
      }
    } catch (_) {
      // Ignore malformed frames
    }
  }

  void _scheduleReconnect() {
    _connected = false;
    _cleanupSocket();
    if (_manualDisconnect || _activeRideCode == null) return;

    final delaySeconds = (_reconnectAttempt < 4) ? (1 << _reconnectAttempt) * 2 : 16;
    _reconnectAttempt++;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), _openConnection);
  }

  void _sendJson(Map<String, dynamic> payload) {
    if (_channel == null) return;
    try {
      _channel!.sink.add(jsonEncode(payload));
    } catch (_) {
      _connected = false;
    }
  }

  @override
  void emitLocation({
    required String rideCode,
    required String userId,
    required String name,
    required String role,
    required double latitude,
    required double longitude,
    required double speedKmh,
  }) {
    _sendJson({
      'type': 'send-location',
      'rideCode': rideCode.trim().toUpperCase(),
      'userId': userId,
      'name': name,
      'role': role,
      'latitude': latitude,
      'longitude': longitude,
      'speed': speedKmh,
    });
  }

  @override
  void emitReaction({
    required String rideCode,
    required String userId,
    required String name,
    required String reaction,
  }) {
    _sendJson({
      'type': 'send-reaction',
      'rideCode': rideCode.trim().toUpperCase(),
      'userId': userId,
      'name': name,
      'reaction': reaction,
    });
  }

  void _cleanupSocket() {
    _pingTimer?.cancel();
    _pingTimer = null;
    _channelSub?.cancel();
    _channelSub = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  @override
  void disconnect() {
    _manualDisconnect = true;
    _connected = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cleanupSocket();
  }
}

/// Riverpod provider for [IConvoySocketService].
final convoySocketServiceProvider = Provider<IConvoySocketService>((ref) {
  final service = ConvoySocketServiceImpl();
  ref.onDispose(service.disconnect);
  return service;
});
