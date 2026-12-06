import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medkerala/core/config/app_config.dart';
import 'package:medkerala/core/errors/app_exception.dart';
import 'package:medkerala/core/network/api_client.dart';
import 'package:medkerala/core/network/endpoints.dart';

import '../storage/storage_test.dart';

typedef AdapterHandler = Future<ResponseBody> Function(RequestOptions options);

class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this.handler);

  final AdapterHandler handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

ResponseBody jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  const testConfig = AppConfig(
    environment: AppEnvironment.dev,
    apiBaseUrl: 'http://localhost:8000',
    wsBaseUrl: 'ws://localhost:8000',
    mapsApiKey: '',
  );

  test('parses API error envelope into AppException', () async {
    final store = InMemorySecureStore();
    final adapter = FakeHttpClientAdapter((options) async {
      return jsonResponse(
        <String, dynamic>{
          'error': <String, dynamic>{
            'code': 'ACTIVE_SOS_EXISTS',
            'message': 'SOS already active',
            'details': <String, dynamic>{'emergency_id': 'sos-1'},
          },
        },
        409,
      );
    });

    final client = ApiClient(
      config: testConfig,
      secureStore: store,
      localeCodeGetter: () => 'ml',
      appVersionGetter: () async => '1.0.0+12',
      platformGetter: () => 'android',
      httpClientAdapter: adapter,
    );

    await expectLater(
      () => client.post<dynamic>(Endpoints.emergencies),
      throwsA(
        isA<AppException>()
            .having((e) => e.code, 'code', 'ACTIVE_SOS_EXISTS')
            .having((e) => e.statusCode, 'statusCode', 409)
            .having(
              (e) => e.details['emergency_id'],
              'details.emergency_id',
              'sos-1',
            ),
      ),
    );
    client.dispose();
  });

  test('emits upgradeRequiredStream event on HTTP 426', () async {
    final store = InMemorySecureStore();
    final adapter = FakeHttpClientAdapter((options) async {
      return jsonResponse(
        <String, dynamic>{
          'error': <String, dynamic>{
            'code': 'UPGRADE_REQUIRED',
            'message': 'Update required',
            'details': <String, dynamic>{'min_supported_version': '2.0.0'},
          },
        },
        426,
      );
    });

    final client = ApiClient(
      config: testConfig,
      secureStore: store,
      localeCodeGetter: () => 'en',
      appVersionGetter: () async => '1.0.0+1',
      platformGetter: () => 'android',
      httpClientAdapter: adapter,
    );

    final eventFuture = client.upgradeRequiredStream.first;
    await expectLater(
      () => client.get<dynamic>(Endpoints.hospitals),
      throwsA(
        isA<AppException>().having((e) => e.isUpgradeRequired, 'upgrade', true),
      ),
    );

    final event = await eventFuture;
    expect(event.minSupportedVersion, '2.0.0');
    client.dispose();
  });

  test('single-flight refresh runs once for 3 concurrent 401 responses',
      () async {
    final store = InMemorySecureStore();
    await store.saveTokens(accessToken: 'expired', refreshToken: 'ref-1');

    var refreshCount = 0;
    final adapter = FakeHttpClientAdapter((options) async {
      if (options.path.contains(Endpoints.authTokenRefresh)) {
        refreshCount += 1;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return jsonResponse(
          <String, dynamic>{
            'access': 'fresh-access',
            'refresh': 'fresh-refresh',
          },
          200,
        );
      }

      if (options.headers['Authorization'] == 'Bearer fresh-access') {
        return jsonResponse(<String, dynamic>{'ok': true}, 200);
      }

      return jsonResponse(
        <String, dynamic>{
          'error': <String, dynamic>{
            'code': 'TOKEN_INVALID',
            'message': 'Expired',
            'details': <String, dynamic>{},
          },
        },
        401,
      );
    });

    final client = ApiClient(
      config: testConfig,
      secureStore: store,
      localeCodeGetter: () => 'en',
      appVersionGetter: () async => '1.0.0+1',
      platformGetter: () => 'android',
      httpClientAdapter: adapter,
    );

    final responses = await Future.wait([
      client.get<Map<String, dynamic>>(Endpoints.me),
      client.get<Map<String, dynamic>>(Endpoints.me),
      client.get<Map<String, dynamic>>(Endpoints.me),
    ]);

    expect(refreshCount, 1);
    expect(responses.every((r) => r.statusCode == 200), isTrue);
    expect(await store.getAccessToken(), 'fresh-access');
    expect(await store.getRefreshToken(), 'fresh-refresh');
    client.dispose();
  });

  test('clears tokens and triggers onSessionExpired when refresh fails',
      () async {
    final store = InMemorySecureStore();
    await store.saveTokens(accessToken: 'expired', refreshToken: 'bad-ref');

    var expiredCalled = false;
    final adapter = FakeHttpClientAdapter((options) async {
      return jsonResponse(
        <String, dynamic>{
          'error': <String, dynamic>{
            'code': 'TOKEN_INVALID',
            'message': 'Expired',
            'details': <String, dynamic>{},
          },
        },
        401,
      );
    });

    final client = ApiClient(
      config: testConfig,
      secureStore: store,
      localeCodeGetter: () => 'en',
      appVersionGetter: () async => '1.0.0+1',
      platformGetter: () => 'android',
      onSessionExpired: () {
        expiredCalled = true;
      },
      httpClientAdapter: adapter,
    );

    await expectLater(
      () => client.get<dynamic>(Endpoints.me),
      throwsA(isA<AppException>()),
    );

    expect(expiredCalled, isTrue);
    expect(await store.getAccessToken(), isNull);
    expect(await store.getRefreshToken(), isNull);
    client.dispose();
  });
}
