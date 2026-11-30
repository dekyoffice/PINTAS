class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static const bool realtimeEnabled = bool.fromEnvironment(
    'REALTIME_ENABLED',
    defaultValue: false,
  );

  static const String reverbAppKey = String.fromEnvironment(
    'REVERB_APP_KEY',
    defaultValue: 'agyyeuapaslb9ecxowrt',
  );

  static const String reverbHost = String.fromEnvironment(
    'REVERB_HOST',
    defaultValue: '10.0.2.2',
  );

  static const int reverbPort = 8080;

  static String get _host {
    final base = baseUrl.endsWith('/api')
        ? baseUrl.substring(0, baseUrl.length - 4)
        : baseUrl;
    final clean = base.endsWith('/')
        ? base.substring(0, base.length - 1)
        : base;
    return clean;
  }

  static String get authEndpoint => '$_host/broadcasting/auth';

  static String resolveUrl(String value) {
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final base = baseUrl.endsWith('/api')
        ? baseUrl.substring(0, baseUrl.length - 4)
        : baseUrl;
    final clean = base.endsWith('/')
        ? base.substring(0, base.length - 1)
        : base;
    return '$clean${value.startsWith('/') ? value : '/$value'}';
  }
}
