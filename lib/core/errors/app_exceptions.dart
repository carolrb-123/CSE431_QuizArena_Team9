/// App-level exceptions. Views/view-models only ever see these, never DioException.
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection. Check your network and try again.']);
}

class ApiTimeoutException extends AppException {
  const ApiTimeoutException([super.message = 'The server took too long to respond. Please try again.']);
}

class ServerException extends AppException {
  const ServerException([super.message = 'The trivia server is having problems. Please try again later.']);
}

/// Open Trivia DB response_code 5 / HTTP 429.
class RateLimitException extends AppException {
  const RateLimitException([super.message = 'Too many requests. Please wait a few seconds and try again.']);
}

/// response_code 1.
class NoResultsException extends AppException {
  const NoResultsException([super.message = 'Not enough questions for that selection. Try fewer questions or another difficulty.']);
}

/// response_code 2.
class InvalidParameterException extends AppException {
  const InvalidParameterException([super.message = 'The request contained an invalid option.']);
}

/// response_code 3 / 4 (when recovery failed) or token request failure.
class TokenException extends AppException {
  const TokenException([super.message = 'Could not start a question session. Please try again.']);
}

class DataFormatException extends AppException {
  const DataFormatException([super.message = 'Received unreadable data from the server.']);
}

class UnknownApiException extends AppException {
  const UnknownApiException([super.message = 'Something went wrong. Please try again.']);
}

/// Offline and the local cache cannot supply enough questions.
class NotEnoughCachedQuestionsException extends AppException {
  const NotEnoughCachedQuestionsException(int have, int need)
      : super('You are offline and only $have cached questions are available (need $need).');
}
