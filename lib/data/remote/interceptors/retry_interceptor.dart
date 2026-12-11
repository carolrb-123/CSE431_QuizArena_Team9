import 'dart:math';

import 'package:dio/dio.dart';

import '../../../core/config/api_config.dart';
import '../../../core/errors/app_exceptions.dart';

/// 1) Spaces question requests at least `minRequestInterval` apart
///    (Open Trivia DB: 1 request / 5 s / IP).
/// 2) Retries timeouts, connection errors, 5xx and rate-limit errors with
///    exponential backoff (rate-limit retries wait the full interval).
/// Must be registered AFTER ErrorMappingInterceptor.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({required this.dio, required this.config});

  final Dio dio;
  final ApiConfig config;

  static const _attemptKey = 'retry_attempt';
  DateTime _nextSlot = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.path.endsWith('api.php') && config.minRequestInterval > Duration.zero) {
      final now = DateTime.now();
      final start = _nextSlot.isAfter(now) ? _nextSlot : now;
      _nextSlot = start.add(config.minRequestInterval); // reserve synchronously
      final wait = start.difference(now);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;

    if (attempt >= config.maxRetries || !_shouldRetry(err)) {
      return handler.next(err);
    }

    final delay = err.error is RateLimitException
        ? config.minRequestInterval
        : config.retryBaseDelay * pow(2, attempt).toInt();
    if (delay > Duration.zero) await Future<void>.delayed(delay);

    options.extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _shouldRetry(DioException e) {
    if (e.error is RateLimitException) return true;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        return (e.response?.statusCode ?? 0) >= 500;
      default:
        return false;
    }
  }
}
