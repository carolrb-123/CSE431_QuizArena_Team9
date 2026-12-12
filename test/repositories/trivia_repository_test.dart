import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/core/errors/app_exceptions.dart';
import 'package:project/data/local/trivia_local_data_source.dart';
import 'package:project/data/remote/trivia_api_service.dart';
import 'package:project/data/repositories/trivia_repository.dart';
import 'package:project/models/game_models.dart';
import 'package:project/models/trivia_category.dart';
import 'package:project/models/trivia_question.dart';

class _OfflineApi extends TriviaApiService {
  _OfflineApi() : super(Dio());
  @override
  Future<List<TriviaCategory>> fetchCategories() async => throw const NetworkException();
  @override
  Future<List<TriviaQuestion>> fetchQuestions(
          {required int amount, int? categoryId, GameDifficulty? difficulty}) async =>
      throw const NetworkException();
}

class _MemoryLocal implements TriviaLocalDataSource {
  final questions = <String, TriviaQuestion>{};
  final used = <String>{};
  final categories = <TriviaCategory>[];

  @override
  Future<void> saveQuestions(List<TriviaQuestion> qs) async {
    for (final q in qs) {
      questions.putIfAbsent(q.id, () => q);
    }
  }

  @override
  Future<List<TriviaQuestion>> pickAndMarkUsed(
      {required String playerId,
      required int categoryId,
      GameDifficulty? difficulty,
      required int count}) async {
    final all = questions.values.where((q) => q.categoryId == categoryId).toList();
    var pool = all.where((q) => !used.contains(q.id)).toList();
    if (pool.length < count) {
      used.clear(); // new cycle
      pool = all;
    }
    final picked = pool.take(count).toList();
    if (picked.length >= count) used.addAll(picked.map((q) => q.id));
    return picked;
  }

  @override
  Future<void> recordUsage(
      {required String playerId, required List<TriviaQuestion> questions}) async {
    used.addAll(questions.map((q) => q.id));
  }

  @override
  Future<void> saveCategories(List<TriviaCategory> c) async => categories..clear()..addAll(c);
  @override
  Future<List<TriviaCategory>> getCategories() async => categories;
  @override
  Future<void> putCache(String key, String body) async {}
  @override
  Future<String?> getCache(String key) async => null;
}

TriviaQuestion _q(int i) => TriviaQuestion(
    id: 'q$i',
    categoryId: 9,
    difficulty: GameDifficulty.easy,
    question: 'Q$i',
    correctAnswer: 'A',
    incorrectAnswers: const ['B', 'C', 'D']);

void main() {
  test('offline play does not repeat cached questions until all are used', () async {
    final local = _MemoryLocal()..questions.addEntries([for (var i = 1; i <= 4; i++) MapEntry('q$i', _q(i))]);
    final repo = TriviaRepository(api: _OfflineApi(), local: local, currentPlayerId: () => 'p1');

    Future<List<String>> play() async => (await repo.getQuestions(
            categoryId: 9, difficulty: GameDifficulty.easy, count: 2))
        .map((g) => g.sourceQuestionId!)
        .toList();

    final first = await play();
    final second = await play();
    expect({...first, ...second}.length, 4); // 4 distinct questions
  });

  test('offline with too few cached questions -> NotEnoughCachedQuestionsException', () async {
    final local = _MemoryLocal()..questions['q1'] = _q(1);
    final repo = TriviaRepository(api: _OfflineApi(), local: local, currentPlayerId: () => 'p1');
    expect(
        repo.getQuestions(categoryId: 9, difficulty: GameDifficulty.easy, count: 3),
        throwsA(isA<NotEnoughCachedQuestionsException>()));
  });

  test('offline categories come from the cache', () async {
    final local = _MemoryLocal()..categories.add(const TriviaCategory(id: 9, name: 'General'));
    final repo = TriviaRepository(api: _OfflineApi(), local: local, currentPlayerId: () => 'p1');
    expect((await repo.getCategories()).single.name, 'General');
  });
}
