import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/core/errors/app_exceptions.dart';
import 'package:project/data/remote/dio_client.dart';
import 'package:project/data/remote/trivia_api_service.dart';

import '../helpers/fake_adapter.dart';

ResponseBody _token(String t) => jsonBody({'response_code': 0, 'token': t});
ResponseBody _ok() => jsonBody({
      'response_code': 0,
      'results': [apiQuestion('Q?', 'A', ['B', 'C', 'D'])]
    });

TriviaApiService _service(FakeAdapter main, FakeAdapter tokens) =>
    TriviaApiService(createTriviaDio(testConfig, adapter: main, tokenAdapter: tokens));

void main() {
  test('token interceptor adds token and requests base64 encoding', () async {
    final main = FakeAdapter([(_) => _ok()]);
    final tokens = FakeAdapter([(_) => _token('T1')]);
    await _service(main, tokens).fetchQuestions(amount: 1, categoryId: 9);

    final q = main.requests.single.queryParameters;
    expect(q['token'], 'T1');
    expect(q['encode'], 'base64');
    expect(q['type'], 'multiple');
    expect(q['category'], 9);
  });

  test('token interceptor recovers from an expired token (code 3)', () async {
    final main = FakeAdapter([
      (_) => jsonBody({'response_code': 3, 'results': []}),
      (_) => _ok(),
    ]);
    final tokens = FakeAdapter([(_) => _token('T1'), (_) => _token('T2')]);

    final result = await _service(main, tokens).fetchQuestions(amount: 1);

    expect(result.length, 1);
    expect(tokens.requests.length, 2); // a new token was requested
    expect(main.requests.last.queryParameters['token'], 'T2');
  });

  test('token interceptor recovers from an exhausted token (code 4)', () async {
    final main = FakeAdapter([
      (_) => jsonBody({'response_code': 4, 'results': []}),
      (_) => _ok(),
    ]);
    final tokens = FakeAdapter([(_) => _token('T1'), (_) => _token('T2')]);
    expect((await _service(main, tokens).fetchQuestions(amount: 1)).length, 1);
  });

  test('error mapping: code 1 -> NoResultsException', () async {
    final main = FakeAdapter([(_) => jsonBody({'response_code': 1, 'results': []})]);
    final tokens = FakeAdapter([(_) => _token('T1')]);
    expect(_service(main, tokens).fetchQuestions(amount: 5),
        throwsA(isA<NoResultsException>()));
  });

  test('retry interceptor retries rate limit (code 5) then succeeds', () async {
    final main = FakeAdapter([
      (_) => jsonBody({'response_code': 5, 'results': []}),
      (_) => _ok(),
    ]);
    final tokens = FakeAdapter([(_) => _token('T1')]);
    expect((await _service(main, tokens).fetchQuestions(amount: 1)).length, 1);
    expect(main.requests.length, 2);
  });

  test('retry interceptor retries 500 and finally maps to ServerException', () async {
    final main = FakeAdapter([
      (_) => jsonBody({}, status: 500),
      (_) => jsonBody({}, status: 500),
      (_) => jsonBody({}, status: 500),
    ]);
    final tokens = FakeAdapter([(_) => _token('T1')]);
    await expectLater(_service(main, tokens).fetchQuestions(amount: 1),
        throwsA(isA<ServerException>()));
    expect(main.requests.length, 3); // 1 try + 2 retries
  });
}
