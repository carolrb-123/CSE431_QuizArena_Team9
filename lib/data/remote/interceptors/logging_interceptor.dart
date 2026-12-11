import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/json_utils.dart';

/// Dev builds only (see ApiConfig.enableLogging).
class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[API] -> ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('[API] <- ${response.statusCode} ${response.requestOptions.uri} '
        'response_code=${triviaResponseCode(response.data) ?? '-'}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('[API] !! ${err.type.name} ${err.requestOptions.uri} ${err.error ?? ''}');
    handler.next(err);
  }
}
