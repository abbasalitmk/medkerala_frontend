import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:medkerala/core/realtime/ws_event.dart';
import 'package:medkerala/core/utils/app_logger.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

typedef WsChannelFactory = WebSocketChannel Function(Uri uri);
typedef TokenGetter = Future<String?> Function();
typedef TokenRefresher = Future<String?> Function();

class WsClient {
  WsClient({
    required String baseWsUrl,
    required String path,
    required TokenGetter getAccessToken,
    TokenRefresher? refreshAccessToken,
    WsChannelFactory? channelFactory,
    this.heartbeatInterval = const Duration(seconds: 25),
  })  : _baseWsUrl = baseWsUrl,
        _path = path,
        _getAccessToken = getAccessToken,
        _refreshAccessToken = refreshAccessToken,
        _channelFactory = channelFactory ?? WebSocketChannel.connect;

  static const Set<int> terminalCloseCodes = <int>{4403, 4404, 4409};
  static const int unauthorizedCloseCode = 4401;
  static const int maxBackoffSeconds = 30;

  final String _baseWsUrl;
  final String _path;
  final TokenGetter _getAccessToken;
  final TokenRefresher? _refreshAccessToken;
  final WsChannelFactory _channelFactory;
  final Duration heartbeatInterval;

  final StreamController<WsEvent> _eventsController =
      StreamController<WsEvent>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;

  bool _disposed = false;
  bool _stopped = false;
  int _reconnectAttempt = 0;
  bool _retriedAfter4401 = false;

  Stream<WsEvent> get events => _eventsController.stream;

  Future<void> connect() async {
    if (_disposed || _stopped) {
      return;
    }

    final token = await _getAccessToken();
    if (_disposed || _stopped) {
      return;
    }

    final uri = _buildUri(token);
    _openChannel(uri);
  }

  Uri _buildUri(String? token) {
    final normalizedBase = _baseWsUrl.endsWith('/')
        ? _baseWsUrl
        : '$_baseWsUrl/';
    final normalizedPath = _path.startsWith('/') ? _path.substring(1) : _path;
    final parsed = Uri.parse('$normalizedBase$normalizedPath');
    final params = Map<String, String>.from(parsed.queryParameters);
    if (token != null && token.isNotEmpty) {
      params['token'] = token;
    }
    return parsed.replace(queryParameters: params);
  }

  void _openChannel(Uri uri) {
    _cleanupChannel();

    try {
      final channel = _channelFactory(uri);
      _channel = channel;
      _startHeartbeat();

      _subscription = channel.stream.listen(
        _handleMessage,
        onError: (Object error, StackTrace stackTrace) {
          AppLogger.w('WebSocket error on $_path', error, stackTrace);
          _scheduleReconnect();
        },
        onDone: () {
          final closeCode = channel.closeCode;
          unawaited(_handleDone(closeCode));
        },
      );
    } catch (error, stackTrace) {
      AppLogger.w('Failed to open WebSocket $_path', error, stackTrace);
      _scheduleReconnect();
    }
  }

  void _handleMessage(dynamic raw) {
    if (raw is! String) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }

      _reconnectAttempt = 0;
      _retriedAfter4401 = false;

      final type = decoded['type'] as String?;
      if (type == 'pong') {
        return;
      }

      _eventsController.add(WsEvent.fromJson(decoded));
    } catch (error, stackTrace) {
      AppLogger.w('Invalid WS JSON message on $_path', error, stackTrace);
    }
  }

  Future<void> _handleDone(int? closeCode) async {
    _heartbeatTimer?.cancel();
    if (_disposed || _stopped) {
      return;
    }

    if (closeCode != null && terminalCloseCodes.contains(closeCode)) {
      _stopped = true;
      return;
    }

    if (closeCode == unauthorizedCloseCode) {
      if (_retriedAfter4401 || _refreshAccessToken == null) {
        _stopped = true;
        return;
      }
      _retriedAfter4401 = true;
      final newToken = await _refreshAccessToken();
      if (newToken == null || newToken.isEmpty || _disposed || _stopped) {
        _stopped = true;
        return;
      }
      _openChannel(_buildUri(newToken));
      return;
    }

    _scheduleReconnect();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(heartbeatInterval, (_) {
      send('ping');
    });
  }

  void _scheduleReconnect() {
    if (_disposed || _stopped) {
      return;
    }
    if (_reconnectTimer?.isActive ?? false) {
      return;
    }

    final delaySeconds = min(
      1 << min(_reconnectAttempt, 5),
      maxBackoffSeconds,
    );
    _reconnectAttempt += 1;

    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      unawaited(connect());
    });
  }

  void send(String type, [Map<String, dynamic>? data]) {
    final channel = _channel;
    if (channel == null || _disposed || _stopped) {
      return;
    }

    final payload = <String, dynamic>{
      'type': type,
      if (data != null) 'data': data,
      'ts': DateTime.now().toUtc().toIso8601String(),
    };
    channel.sink.add(jsonEncode(payload));
  }

  void _cleanupChannel() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    final sub = _subscription;
    _subscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      unawaited(ch.sink.close());
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _stopped = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cleanupChannel();
    await _eventsController.close();
  }
}
