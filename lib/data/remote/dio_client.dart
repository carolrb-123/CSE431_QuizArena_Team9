import 'package:dio/dio.dart';

import '../../core/config/api_config.dart';
import 'interceptors/error_mapping_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/retry_interceptor.dart';
import 'interceptors/token_interceptor.dart';

/// The single configured Dio client for Open Trivia DB.
/// Interceptor order matters: logging -> token -> error mapping -> retry.
Dio createTriviaDio(
  ApiConfig config, {
  HttpClientAdapter? adapter, // test hooks
  HttpClientAdapter? tokenAdapter,
}) {
  BaseOptions baseOptions() => BaseOptions(
        baseUrl: config.baseUrl,
        connectTimeout: config.connectTimeout,
        sendTimeout: config.sendTimeout,
        receiveTimeout: config.receiveTimeout,
        headers: const {'Accept': 'application/json'},
        responseType: ResponseType.json,
      );

  final dio = Dio(baseOptions());
  final tokenDio = Dio(baseOptions());
  if (adapter != null) dio.httpClientAdapter = adapter;
  if (tokenAdapter != null) tokenDio.httpClientAdapter = tokenAdapter;

  final tokens = SessionTokenProvider(tokenDio);

  dio.interceptors.addAll([
    if (config.enableLogging) LoggingInterceptor(),
    TokenInterceptor(dio: dio, tokens: tokens),
    ErrorMappingInterceptor(),
    RetryInterceptor(dio: dio, config: config),
  ]);
  return dio;
}
