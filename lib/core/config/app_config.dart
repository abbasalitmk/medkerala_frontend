enum AppEnvironment {
  dev,
  staging,
  prod;

  static AppEnvironment fromString(String value) {
    switch (value.toLowerCase()) {
      case 'staging':
        return AppEnvironment.staging;
      case 'prod':
      case 'production':
        return AppEnvironment.prod;
      default:
        return AppEnvironment.dev;
    }
  }
}

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.wsBaseUrl,
    required this.mapsApiKey,
  });

  final AppEnvironment environment;
  final String apiBaseUrl;
  final String wsBaseUrl;
  final String mapsApiKey;

  bool get isProd => environment == AppEnvironment.prod;
  bool get isDev => environment == AppEnvironment.dev;

  String get apiV1BaseUrl {
    final trimmed = apiBaseUrl.endsWith('/')
        ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
        : apiBaseUrl;
    return '$trimmed/api/v1/';
  }

  String get wsV1BaseUrl {
    final trimmed = wsBaseUrl.endsWith('/')
        ? wsBaseUrl.substring(0, wsBaseUrl.length - 1)
        : wsBaseUrl;
    return '$trimmed/ws/v1/';
  }

  factory AppConfig.fromEnvironment({required AppEnvironment fallbackEnv}) {
    const rawEnv = String.fromEnvironment('ENV');
    const rawApiBase = String.fromEnvironment('API_BASE_URL');
    const rawWsBase = String.fromEnvironment('WS_BASE_URL');
    const rawMapsKey = String.fromEnvironment('MAPS_API_KEY');

    final resolvedEnv = rawEnv.isEmpty
        ? fallbackEnv
        : AppEnvironment.fromString(rawEnv);

    final defaultApi = resolvedEnv == AppEnvironment.prod
        ? 'https://medkerala.abbasali.cloud'
        : 'http://10.0.2.2:8000';
    final defaultWs = resolvedEnv == AppEnvironment.prod
        ? 'wss://medkerala.abbasali.cloud'
        : 'ws://10.0.2.2:8000';

    return AppConfig(
      environment: resolvedEnv,
      apiBaseUrl: rawApiBase.isEmpty ? defaultApi : rawApiBase,
      wsBaseUrl: rawWsBase.isEmpty ? defaultWs : rawWsBase,
      mapsApiKey: rawMapsKey,
    );
  }
}
