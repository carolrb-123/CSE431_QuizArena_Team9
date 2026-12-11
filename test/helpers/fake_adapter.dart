import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:project/core/config/api_config.dart';

typedef Responder = ResponseBody Function(RequestOptions options);

/// Replays queued responses in order - no internet needed.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.queue);
  final List<Responder> queue;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture) async {
    requests.add(options);
    return queue.removeAt(0)(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(Map<String, dynamic> map, {int status = 200}) =>
    ResponseBody.fromString(jsonEncode(map), status,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});

String b64(String s) => base64.encode(utf8.encode(s));

Map<String, dynamic> apiQuestion(String q, String correct, List<String> wrong,
        {String difficulty = 'easy'}) =>
    {
      'category': b64('Science'),
      'type': b64('multiple'),
      'difficulty': b64(difficulty),
      'question': b64(q),
      'correct_answer': b64(correct),
      'incorrect_answers': wrong.map(b64).toList(),
    };

/// No waiting in tests.
const testConfig = ApiConfig(
  environment: AppEnvironment.prod,
  baseUrl: 'https://opentdb.test',
  maxRetries: 2,
  retryBaseDelay: Duration.zero,
  minRequestInterval: Duration.zero,
);
