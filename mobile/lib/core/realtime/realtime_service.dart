import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../api/api_config.dart';
import '../api/token_storage.dart';

class RealtimeEvent {
  const RealtimeEvent({
    required this.channel,
    required this.event,
    required this.data,
  });

  final String channel;
  final String event;
  final Map<String, dynamic> data;

  bool get isMessageCreated => event.contains('MessageCreated');
  bool get isTicketUpdated => event.contains('TicketUpdated');
  bool get isTicketCreated => event.contains('TicketCreated');
  bool get isNotificationCreated => event.contains('NotificationCreated');
}

class RealtimeService {
  RealtimeService({required TokenStorage tokenStorage})
    : _tokenStorage = tokenStorage {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.authEndpoint,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
  }

  final TokenStorage _tokenStorage;
  late final Dio _dio;
  WebSocket? _socket;
  String? _socketId;
  bool _disposed = false;
  int _reconnectAttempts = 0;
  final _events = StreamController<RealtimeEvent>.broadcast();
  final Set<String> _subscribed = {};

  Stream<RealtimeEvent> get events => _events.stream;
  bool get isConnected => _socket != null;

  Future<void> connect() async {
    if (!ApiConfig.realtimeEnabled) return;
    if (_disposed) return;
    if (_socket != null) return;
    try {
      final url =
          'ws://${ApiConfig.reverbHost}:${ApiConfig.reverbPort}'
          '/app/${ApiConfig.reverbAppKey}?protocol=7&client=dart&version=1.0';
      final socket = await WebSocket.connect(url);
      _socket = socket;
      _reconnectAttempts = 0;
      socket.listen(_onMessage, onDone: _onClosed, onError: (_) => _onClosed());
    } catch (_) {
      _scheduleReconnect();
    }
  }

  Future<void> subscribe(String channel) async {
    if (_subscribed.contains(channel)) return;
    _subscribed.add(channel);
    if (_socket == null || _socketId == null) return;
    final auth = await _authorize(channel);
    _send({
      'event': 'pusher:subscribe',
      'data': {'channel': channel, if (auth != null) 'auth': auth},
    });
  }

  void unsubscribe(String channel) {
    _subscribed.remove(channel);
    if (_socket != null) {
      _send({
        'event': 'pusher:unsubscribe',
        'data': {'channel': channel},
      });
    }
  }

  Future<String?> _authorize(String channel) async {
    final socketId = _socketId;
    if (socketId == null) return null;
    try {
      final token = await _tokenStorage.readToken();
      final response = await _dio.post(
        '',
        data: {'socket_id': socketId, 'channel_name': channel},
        options: Options(
          headers: {
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
        ),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return data['auth']?.toString();
      }
      if (data is String) {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded['auth']?.toString();
        }
      }
    } catch (_) {
      // otorisasi gagal, abaikan
    }
    return null;
  }

  void _onMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw as String) as Map<String, dynamic>;
      final event = decoded['event']?.toString() ?? '';
      final channel = decoded['channel']?.toString() ?? '';

      if (event == 'pusher:connection_established') {
        final data = _decodeData(decoded['data']);
        _socketId = data['socket_id']?.toString();
        _resubscribeAll();
        return;
      }
      if (event == 'pusher_internal:subscription_succeeded') {
        return;
      }
      if (event == 'pusher:error') {
        return;
      }

      final payload = _decodeData(decoded['data']);
      if (event == 'App\\Events\\MessageCreated' ||
          event == 'App\\Events\\TicketUpdated' ||
          event.startsWith('App\\Events\\')) {
        _events.add(
          RealtimeEvent(channel: channel, event: event, data: payload),
        );
      }
    } catch (_) {
      // pesan tidak dikenal, abaikan
    }
  }

  Map<String, dynamic> _decodeData(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }
    return const {};
  }

  void _resubscribeAll() {
    final channels = List<String>.of(_subscribed);
    _subscribed.clear();
    for (final channel in channels) {
      subscribe(channel);
    }
  }

  void _send(Map<String, dynamic> message) {
    _socket?.add(jsonEncode(message));
  }

  void _onClosed() {
    _socket = null;
    _socketId = null;
    if (!_disposed) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    final attempts = _reconnectAttempts++;
    final delay = Duration(seconds: (attempts < 6 ? (attempts + 1) * 2 : 12));
    Timer(delay, () {
      if (!_disposed) {
        connect();
      }
    });
  }

  Future<void> disconnect() async {
    _subscribed.clear();
    try {
      await _socket?.close();
    } catch (_) {}
    _socket = null;
    _socketId = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    if (!_events.isClosed) {
      await _events.close();
    }
  }

  bool get isDisposed => _disposed;
}
