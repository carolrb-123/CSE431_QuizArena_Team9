
enum GameMode { solo, passAndPlay }

enum GameStatus { setup, playing, finished }

enum GameDifficulty { easy, medium, hard }

class GameCategory {
  const GameCategory({
    required this.categoryId,
    required this.name,
  });

  final int categoryId;
  final String name;
}

class GameQuestion {
  const GameQuestion({
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    required this.difficulty,
    this.sourceQuestionId,
    this.categoryId,
  });

  // Maps to cached_questions.question_id, or the corresponding pack question ID.
  final String? sourceQuestionId;
  final int? categoryId;
  final String questionText;
  final List<String> options;
  final String correctAnswer;
  final GameDifficulty difficulty;
}

class GamePlayer {
  const GamePlayer({
    this.playerId,
    required this.displayName,
    required this.turnOrder,
    this.score = 0,
    this.correctCount = 0,
  });

  final String? playerId;
  final String displayName;
  final int turnOrder;
  final int score;
  final int correctCount;

  GamePlayer copyWith({
    int? score,
    int? correctCount,
  }) =>
      GamePlayer(
        playerId: playerId,
        displayName: displayName,
        turnOrder: turnOrder,
        score: score ?? this.score,
        correctCount: correctCount ?? this.correctCount,
      );
}

class GameMatch {
  const GameMatch({
    this.matchId,
    this.createdByPlayerId,
    this.categoryId,
    this.packId,
    this.challengeId,
    required this.mode,
    required this.difficulty,
    required this.status,
    this.startedAt,
    this.completedAt,
  });

  final String? matchId;
  final String? createdByPlayerId;

  // Nullable because custom-pack matches may not belong to an API category.
  final int? categoryId;

  final String? packId;
  final String? challengeId;
  final GameMode mode;
  final GameDifficulty difficulty;
  final GameStatus status;
  final DateTime? startedAt;
  final DateTime? completedAt;

  GameMatch copyWith({
    GameStatus? status,
    DateTime? completedAt,
  }) =>
      GameMatch(
        matchId: matchId,
        createdByPlayerId: createdByPlayerId,
        categoryId: categoryId,
        packId: packId,
        challengeId: challengeId,
        mode: mode,
        difficulty: difficulty,
        status: status ?? this.status,
        startedAt: startedAt,
        completedAt: completedAt ?? this.completedAt,
      );
}

class MatchAnswer {
  const MatchAnswer({
    this.matchPlayerId,
    required this.playerTurnOrder,
    required this.questionPosition,
    this.sourceQuestionId,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    this.chosenAnswer,
    required this.outcome,
    required this.isCorrect,
    required this.timeTakenMs,
    required this.pointsAwarded,
  });

  // Set by the repository after match_players rows have been created.
  final String? matchPlayerId;

  // Runtime-only link used to associate this answer with a player.
  final int playerTurnOrder;

  final int questionPosition;
  final String? sourceQuestionId;
  final String questionText;
  final List<String> options;
  final String correctAnswer;
  final String? chosenAnswer;

  // Current values: answered, skipped, timeout.
  // Repository must map timeout to timed_out for SQLite.
  final String outcome;

  final bool isCorrect;
  final int timeTakenMs;
  final int pointsAwarded;
}
