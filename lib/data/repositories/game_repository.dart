
import '../../models/game_models.dart';

abstract class GameRepository {
  Future<List<GameCategory>> getCategories();

  Future<List<GameQuestion>> getQuestions({
    required int categoryId,
    required GameDifficulty difficulty,
    required int count,
  });

  Future<List<GameQuestion>> getPackQuestions(String packId);

  /// Saves the match and its players, returning the match ID.
  Future<String> saveMatch(
    GameMatch match,
    List<GamePlayer> players,
  );

  /// Saves answers, associating each with its player using turn order.
  Future<void> saveAnswers(
    String matchId,
    List<MatchAnswer> answers,
  );
}
