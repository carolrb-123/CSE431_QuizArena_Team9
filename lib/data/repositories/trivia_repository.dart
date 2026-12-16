import 'dart:convert';
import 'dart:math';

import '../../core/errors/app_exceptions.dart';
import '../../core/utils/daily_challenge_picker.dart';
import '../../models/game_models.dart';
import '../../models/trivia_category.dart';
import '../local/trivia_local_data_source.dart';
import '../remote/trivia_api_service.dart';

/// Categories + questions. Online: API -> cache in SQLite. Offline (or API
/// failure): serve from SQLite without repeating questions.
class TriviaRepository {
  TriviaRepository({
    required TriviaApiService api,
    required TriviaLocalDataSource local,
    required String Function() currentPlayerId,
    Random? random,
  })  : _api = api,
        _local = local,
        _playerId = currentPlayerId,
        _random = random ?? Random();

  final TriviaApiService _api;
  final TriviaLocalDataSource _local;
  final Random _random;

  /// players.player_id of whoever is playing (a players row must exist for it,
  /// player_question_usage has a foreign key to it).
  final String Function() _playerId;

  static const _categoriesCacheKey = 'categories';

  Future<List<GameCategory>> getCategories() async {
    try {
      final remote = await _api.fetchCategories();
      await _local.saveCategories(remote);
      await _local.putCache(
          _categoriesCacheKey, jsonEncode(remote.map((c) => c.toJson()).toList()));
      return _toGame(remote);
    } on AppException {
      final cached = await _local.getCategories();
      if (cached.isNotEmpty) return _toGame(cached);
      rethrow;
    }
  }

  GameCategory? _dailyCategory;
  int? _dailyKey;

  Future<GameCategory> dailyCategory(DateTime day) async {
    final key = DailyChallengePicker.dayKey(day);
    if (_dailyKey == key && _dailyCategory != null) return _dailyCategory!;
    final cached = await _local.getCategories();
    final categories = cached.isEmpty ? await getCategories() : _toGame(cached);
    final chosen = DailyChallengePicker.forDay(day, categories);
    _dailyKey = key;
    _dailyCategory = chosen;
    return chosen;
  }

  Future<List<GameQuestion>> getQuestions({
    required int categoryId,
    required GameDifficulty difficulty,
    required int count,
  }) async {
    final playerId = _playerId();
    try {
      final fetched = await _api.fetchQuestions(
        amount: count,
        categoryId: categoryId,
        difficulty: difficulty,
      );
      await _local.saveQuestions(fetched);
      await _local.recordUsage(playerId: playerId, questions: fetched);
      return fetched.map((q) => q.toGameQuestion(_random)).toList();
    } on AppException catch (error) {
      final cached = await _local.pickAndMarkUsed(
        playerId: playerId,
        categoryId: categoryId,
        difficulty: difficulty,
        count: count,
      );
      if (cached.length >= count) return cached.map((q) => q.toGameQuestion(_random)).toList();
      if (error is NetworkException || error is ApiTimeoutException || error is ServerException) {
        throw NotEnoughCachedQuestionsException(cached.length, count);
      }
      rethrow;
    }
  }

  /// Download a batch while online so the category can be played offline.
  /// Does NOT record the questions as used.
  Future<int> prefetchForOffline({required int categoryId, int amount = 50}) async {
    final fetched = await _api.fetchQuestions(amount: amount, categoryId: categoryId);
    await _local.saveQuestions(fetched);
    return fetched.length;
  }

  List<GameCategory> _toGame(List<TriviaCategory> list) =>
      list.map((c) => GameCategory(categoryId: c.id, name: c.name)).toList();
}
