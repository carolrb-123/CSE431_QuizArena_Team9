
import '../../models/game_models.dart';

abstract class GameRepository {
  Future<List<GameCategory>> getCategories();

  Future<List<GameQuestion>> getQuestions({
    required int categoryId,
    required GameDifficulty difficulty,
    required int count,
  });

  Future<List<GameQuestion>> getPackQuestions(String packId);

  Future<String> saveMatch(
    GameMatch match,
    List<GamePlayer> players,
  );

  Future<void> saveAnswers(
    String matchId,
    List<MatchAnswer> answers,
  );

  /// Uploads locally queued scores to Firestore.
  /// Failed uploads remain queued for retry.
  Future<void> syncPendingScores();
}
