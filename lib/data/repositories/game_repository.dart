
import '../../models/game_models.dart';

abstract class GameRepository {
  List<GameCategory> getCategories();

  Future<List<GameQuestion>> getQuestions({
    required int categoryId,
    required GameDifficulty difficulty,
    required int count,
  });

  Future<List<GameQuestion>> getPackQuestions(String packId);

  Future<String> saveMatch(GameMatch match);

  Future<void> saveAnswers(
    String matchId,
    List<MatchAnswer> answers,
  );
}
