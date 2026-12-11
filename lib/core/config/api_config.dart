/// Environment configuration for the REST layer.
/// Select with:  flutter run --dart-define=ENV=prod
/// (defaults to dev). Optional: --dart-define=API_BASE_URL=https://...
enum AppEnvironment { dev, prod }

class ApiConfig {
  const ApiConfig({
    required this.environment,
    required this.baseUrl,
    this.connectTimeout = const Duration(seconds: 10),
    this.sendTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 15),
    this.maxRetries = 3,
    this.retryBaseDelay = const Duration(seconds: 1),
    // Open Trivia DB allows 1 request per IP every 5 seconds.
    this.minRequestInterval = const Duration(seconds: 5),
  });

  static const String devBaseUrl = 'https://opentdb.com';
  static const String prodBaseUrl = 'https://opentdb.com';

  static const String _envName = String.fromEnvironment('ENV', defaultValue: 'dev');
  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

  final AppEnvironment environment;
  final String baseUrl;
  final Duration connectTimeout;
  final Duration sendTimeout;
  final Duration receiveTimeout;
  final int maxRetries;
  final Duration retryBaseDelay;
  final Duration minRequestInterval;

  /// Logging interceptor is only attached in dev builds.
  bool get enableLogging => environment == AppEnvironment.dev;

  factory ApiConfig.fromEnvironment() {
    final isProd = _envName == 'prod';
    final url = _baseUrlOverride.isNotEmpty
        ? _baseUrlOverride
        : (isProd ? prodBaseUrl : devBaseUrl);
    return ApiConfig(
      environment: isProd ? AppEnvironment.prod : AppEnvironment.dev,
      baseUrl: url,
      maxRetries: isProd ? 2 : 3,
    );
  }
}
