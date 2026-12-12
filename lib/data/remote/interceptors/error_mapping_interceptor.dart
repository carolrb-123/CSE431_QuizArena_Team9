import 'package:dio/dio.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/json_utils.dart';

/// Converts API response codes and Dio errors into AppExceptions
/// (stored in DioException.error; TriviaApiService unwraps them).
class ErrorMappingInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final code = triviaResponseCode(response.data);
    if (code != null && code != 0) {
      return handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: mapResponseCode(code),
        ),
        true, // let the retry interceptor (and any later onError) see this error
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is AppException) return handler.next(err);
    handler.next(err.copyWith(error: mapDioError(err)));
  }

  static AppException mapResponseCode(int code) {
    switch (code) {
      case 1:
        return const NoResultsException();
      case 2:
        return const InvalidParameterException();
      case 3:
        return const TokenException('Your question session was not found.');
      case 4:
        return const TokenException('You have seen every available question for this selection.');
      case 5:
        return const RateLimitException();
      default:
        return const UnknownApiException();
    }
  }

  static AppException mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiTimeoutException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        if (status == 429) return const RateLimitException();
        if (status >= 500) return const ServerException();
        return const UnknownApiException();
      default:
        return const UnknownApiException();
    }
  }
}
