
import 'dart:async';
import 'dart:math';

import '../../../models/game_models.dart';
import '../game_repository.dart';
import '../pack_repository.dart';

class FakeGameRepository implements GameRepository {
  FakeGameRepository(this._packRepository);

  final PackRepository _packRepository;
  final Random _random = Random();

  final Map<String, GameMatch> _savedMatches = {};
  final Map<String, List<MatchAnswer>> _savedAnswers = {};

  final List<GameQuestion> _questions = [
    GameQuestion(
      sourceQuestionId: 'q1',
      categoryId: 1,
      questionText: 'Which planet is known as the Red Planet?',
      options: ['Venus', 'Mars', 'Jupiter', 'Saturn'],
      correctAnswer: 'Mars',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'q2',
      categoryId: 1,
      questionText: 'Which gas do plants absorb from the atmosphere?',
      options: ['Oxygen', 'Nitrogen', 'Carbon dioxide', 'Hydrogen'],
      correctAnswer: 'Carbon dioxide',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'q3',
      categoryId: 1,
      questionText: 'What is the chemical symbol for gold?',
      options: ['Ag', 'Au', 'Fe', 'Go'],
      correctAnswer: 'Au',
      difficulty: GameDifficulty.medium,
    ),
    GameQuestion(
      sourceQuestionId: 'q4',
      categoryId: 1,
      questionText: 'Which part of a plant absorbs water?',
      options: ['Leaves', 'Flowers', 'Roots', 'Stem'],
      correctAnswer: 'Roots',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'q5',
      categoryId: 2,
      questionText: 'Where are the Great Pyramids of Giza located?',
      options: ['Greece', 'Egypt', 'Mexico', 'India'],
      correctAnswer: 'Egypt',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'q6',
      categoryId: 2,
      questionText: 'In which year did World War II end?',
      options: ['1939', '1942', '1945', '1950'],
      correctAnswer: '1945',
      difficulty: GameDifficulty.medium,
    ),
    GameQuestion(
      sourceQuestionId: 'q7',
      categoryId: 2,
      questionText: 'The Renaissance began in which country?',
      options: ['France', 'Italy', 'Germany', 'England'],
      correctAnswer: 'Italy',
      difficulty: GameDifficulty.medium,
    ),
    GameQuestion(
      sourceQuestionId: 'q8',
      categoryId: 3,
      questionText: 'How many sides does a hexagon have?',
      options: ['Five', 'Six', 'Seven', 'Eight'],
      correctAnswer: 'Six',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'q9',
      categoryId: 3,
      questionText: 'What is the largest ocean on Earth?',
      options: ['Atlantic', 'Indian', 'Arctic', 'Pacific'],
      correctAnswer: 'Pacific',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'q10',
      categoryId: 3,
      questionText: 'What does CSS primarily control in web development?',
      options: [
        'Database storage',
        'Page styling',
        'Server requests',
        'User authentication',
      ],
      correctAnswer: 'Page styling',
      difficulty: GameDifficulty.easy,
    ),
  ];

  @override
  Future<List<GameCategory>> getCategories() async {
    return [
      GameCategory(categoryId: 1, name: 'Science'),
      GameCategory(categoryId: 2, name: 'History'),
      GameCategory(categoryId: 3, name: 'General Knowledge'),
    ];
  }

  @override
Future<void> syncPendingScores() async {
  // No score uploads are needed in the fake repository.
} 
  @override
  Future<List<GameQuestion>> getQuestions({
    required int categoryId,
    required GameDifficulty difficulty,
    required int count,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final categoryQuestions = _questions
        .where((question) => question.categoryId == categoryId)
        .toList();

    final difficultyQuestions = categoryQuestions
        .where((question) => question.difficulty == difficulty)
        .toList();

    final List<GameQuestion> pool;

    if (difficultyQuestions.length >= count) {
      pool = difficultyQuestions;
    } else if (categoryQuestions.length >= count) {
      pool = categoryQuestions;
    } else {
      pool = List<GameQuestion>.from(_questions);
    }

    pool.shuffle(_random);

    return pool.take(count).toList();
  }

  @override
  Future<List<GameQuestion>> getPackQuestions(String packId) async {
    final pack = await _packRepository.getPack(packId);

    if (pack == null) {
      return [];
    }

    return pack.questions.map((question) {
      final difficulty = switch (question.difficulty.toLowerCase()) {
        'easy' => GameDifficulty.easy,
        'hard' => GameDifficulty.hard,
        _ => GameDifficulty.medium,
      };

      return GameQuestion(
        sourceQuestionId: question.id,
        categoryId: null,
        questionText: question.text,
        options: question.options,
        correctAnswer: question.correctAnswer,
        difficulty: difficulty,
      );
    }).toList();
  }

  @override
  Future<String> saveMatch(
  GameMatch match,
  List<GamePlayer> players,
)async {
    await Future.delayed(const Duration(milliseconds: 300));

    final matchId =
        'match_${DateTime.now().microsecondsSinceEpoch}';

    _savedMatches[matchId] = match;

    return matchId;
  }

  @override
  Future<void> saveAnswers(
    String matchId,
    List<MatchAnswer> answers,
  ) async {
    await Future.delayed(const Duration(milliseconds: 300));

    _savedAnswers[matchId] = List<MatchAnswer>.from(answers);
  }
}
