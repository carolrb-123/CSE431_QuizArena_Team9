import 'dart:convert';
import 'dart:math';

import '../../core/errors/app_exceptions.dart';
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

  /// A challenge can be the first game played, before setup has cached categories.
  Future<int> resolveCategoryId(String name) async {
    final cached = await _local.getCategories();
    for (final category in cached) {
      if (category.name == name) return category.id;
    }
    for (final category in await getCategories()) {
      if (category.name == name) return category.categoryId;
    }
    throw AppException('Could not find $name. Please try again.');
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
