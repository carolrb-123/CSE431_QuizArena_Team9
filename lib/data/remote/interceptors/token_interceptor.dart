import 'package:dio/dio.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/json_utils.dart';

/// Holds the Open Trivia DB session token. Uses its own bare Dio so that
/// requesting a token never passes through the interceptors below (no loops).
class SessionTokenProvider {
  SessionTokenProvider(this._tokenDio);

  final Dio _tokenDio;
  String? _token;
  Future<String>? _inFlight;

  String? get current => _token;

  Future<String> getToken() async => _token ?? await refresh();

  /// Always requests a brand-new token (concurrent callers share one request).
  Future<String> refresh() {
    return _inFlight ??= _request().whenComplete(() => _inFlight = null);
  }

  Future<String> _request() async {
    final response = await _tokenDio
        .get<dynamic>('/api_token.php', queryParameters: {'command': 'request'});
    final map = asJsonMap(response.data);
    final token = map?['token'];
    if (map?['response_code'] == 0 && token is String && token.isNotEmpty) {
      return _token = token;
    }
    throw const TokenException();
  }
}

/// "Header" interceptor of the spec: attaches the session token to every
/// question request (so questions do not repeat) and, when the API reports
/// response_code 3 (token not found) or 4 (token exhausted), requests a new
/// token and transparently replays the request once.
class TokenInterceptor extends Interceptor {
  TokenInterceptor({required this.dio, required this.tokens});

  final Dio dio;
  final SessionTokenProvider tokens;

  static const _retriedKey = 'token_retried';

  bool _needsToken(RequestOptions o) => o.path.endsWith('api.php');

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (_needsToken(options)) {
      try {
        options.queryParameters['token'] = await tokens.getToken();
      } catch (_) {
        // Degrade gracefully: questions still load, they just might repeat.
        options.queryParameters.remove('token');
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(Response response, ResponseInterceptorHandler handler) async {
    final options = response.requestOptions;
    final code = triviaResponseCode(response.data);

    if ((code == 3 || code == 4) &&
        _needsToken(options) &&
        options.extra[_retriedKey] != true) {
      try {
        options.queryParameters['token'] = await tokens.refresh();
        options.extra[_retriedKey] = true;
        final replay = await dio.fetch<dynamic>(options);
        return handler.resolve(replay);
      } on DioException catch (e) {
        return handler.reject(e);
      } on TokenException catch (e) {
        return handler.reject(DioException(requestOptions: options, error: e));
      }
    }
    handler.next(response);
  }
}
