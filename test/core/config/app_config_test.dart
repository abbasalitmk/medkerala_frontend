import 'package:flutter_test/flutter_test.dart';
import 'package:medkerala/core/config/app_config.dart';

void main() {
  test('builds versioned REST and WebSocket base URLs', () {
    const config = AppConfig(
      environment: AppEnvironment.prod,
      apiBaseUrl: 'https://medkerala.abbasali.cloud/',
      wsBaseUrl: 'wss://medkerala.abbasali.cloud/',
      mapsApiKey: '',
    );

    expect(
      config.apiV1BaseUrl,
      'https://medkerala.abbasali.cloud/api/v1/',
    );
    expect(
      config.wsV1BaseUrl,
      'wss://medkerala.abbasali.cloud/ws/v1/',
    );
  });
}
