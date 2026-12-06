import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medkerala/core/realtime/ws_client.dart';
import 'package:medkerala/core/realtime/ws_event.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class FakeWebSocketSink extends Fake implements WebSocketSink {
  final List<String> sentMessages = <String>[];
  bool closed = false;

  @override
  void add(dynamic data) {
    sentMessages.add(data as String);
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    closed = true;
  }
}

class FakeWebSocketChannel extends Fake implements WebSocketChannel {
  FakeWebSocketChannel({this.presetCloseCode});

  final StreamController<dynamic> incoming =
      StreamController<dynamic>.broadcast();
  final FakeWebSocketSink fakeSink = FakeWebSocketSink();
  int? presetCloseCode;

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  WebSocketSink get sink => fakeSink;

  @override
  int? get closeCode => presetCloseCode;

  @override
  Future<void> get ready async {}

  Future<void> closeWithCode(int code) async {
    presetCloseCode = code;
    await incoming.close();
  }
}

void main() {
  test('parses envelope events, ignores pong, and sends JSON payloads',
      () async {
    late FakeWebSocketChannel channel;
    Uri? connectedUri;

    final client = WsClient(
      baseWsUrl: 'ws://localhost:8000/ws/v1/',
      path: 'trips/t-1/',
      getAccessToken: () async => 'jwt-1',
      channelFactory: (uri) {
        connectedUri = uri;
        channel = FakeWebSocketChannel();
        return channel;
      },
    );

    final events = <WsEvent>[];
    final sub = client.events.listen(events.add);

    await client.connect();
    expect(
      connectedUri.toString(),
      'ws://localhost:8000/ws/v1/trips/t-1/?token=jwt-1',
    );

    channel.incoming.add(jsonEncode(<String, dynamic>{'type': 'pong'}));
    channel.incoming.add(
      jsonEncode(<String, dynamic>{
        'type': 'ambulance.location',
        'data': <String, dynamic>{'lat': 10.1, 'lng': 76.2},
        'ts': '2026-12-04T10:00:00Z',
      }),
    );

    await Future<void>.delayed(Duration.zero);
    expect(events.length, 1);
    expect(events.first.type, 'ambulance.location');
    expect(events.first.data['lat'], 10.1);

    client.send('ping');
    expect(channel.fakeSink.sentMessages.length, 1);
    final decodedSent =
        jsonDecode(channel.fakeSink.sentMessages.first) as Map<String, dynamic>;
    expect(decodedSent['type'], 'ping');

    await sub.cancel();
    await client.dispose();
  });

  test('refreshes token once on 4401 and stops on 4403', () async {
    final channels = <FakeWebSocketChannel>[];
    final uris = <Uri>[];
    var refreshCalls = 0;

    final client = WsClient(
      baseWsUrl: 'ws://localhost:8000/ws/v1/',
      path: 'driver/',
      getAccessToken: () async => 'old-token',
      refreshAccessToken: () async {
        refreshCalls += 1;
        return 'new-token';
      },
      channelFactory: (uri) {
        uris.add(uri);
        final ch = FakeWebSocketChannel();
        channels.add(ch);
        return ch;
      },
    );

    await client.connect();
    expect(uris.length, 1);
    expect(uris.first.queryParameters['token'], 'old-token');

    await channels.first.closeWithCode(4401);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(refreshCalls, 1);
    expect(uris.length, 2);
    expect(uris.last.queryParameters['token'], 'new-token');

    // Terminal close code 4403 must not reconnect
    await channels.last.closeWithCode(4403);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(uris.length, 2);

    await client.dispose();
  });
}
