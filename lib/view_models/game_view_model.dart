
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/game_models.dart';

class GameViewModel extends ChangeNotifier {
  static const int secondsPerQuestion = 10;
  static const int pointsPerCorrectAnswer = 1;
  static const int maxQuestions = 10;

  final List<GameCategory> categories = const [
    GameCategory(categoryId: 1, name: 'Science & Nature'),
    GameCategory(categoryId: 2, name: 'History'),
    GameCategory(categoryId: 3, name: 'General Knowledge'),
  ];

  // Mock data only. Replace this list with the question repository later.
  final List<GameQuestion> _mockQuestions = const [
    GameQuestion(
      sourceQuestionId: 'mock-001',
      categoryId: 1,
      questionText: 'Which planet is known as the Red Planet?',
      options: ['Venus', 'Mars', 'Jupiter', 'Mercury'],
      correctAnswer: 'Mars',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-002',
      categoryId: 1,
      questionText: 'What gas do plants absorb from the atmosphere?',
      options: ['Oxygen', 'Nitrogen', 'Carbon dioxide', 'Hydrogen'],
      correctAnswer: 'Carbon dioxide',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-003',
      categoryId: 1,
      questionText: 'What is the chemical symbol for gold?',
      options: ['Ag', 'Au', 'Gd', 'Go'],
      correctAnswer: 'Au',
      difficulty: GameDifficulty.medium,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-004',
      categoryId: 1,
      questionText: 'Which part of a plant absorbs most water?',
      options: ['Flower', 'Leaves', 'Roots', 'Stem'],
      correctAnswer: 'Roots',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-005',
      categoryId: 2,
      questionText: 'Which civilization built the pyramids at Giza?',
      options: ['Romans', 'Greeks', 'Egyptians', 'Persians'],
      correctAnswer: 'Egyptians',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-006',
      categoryId: 2,
      questionText: 'In which year did World War II end?',
      options: ['1942', '1945', '1948', '1950'],
      correctAnswer: '1945',
      difficulty: GameDifficulty.medium,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-007',
      categoryId: 2,
      questionText: 'The Renaissance began in which country?',
      options: ['France', 'Italy', 'Spain', 'Germany'],
      correctAnswer: 'Italy',
      difficulty: GameDifficulty.medium,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-008',
      categoryId: 3,
      questionText: 'How many sides does a hexagon have?',
      options: ['Five', 'Six', 'Seven', 'Eight'],
      correctAnswer: 'Six',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-009',
      categoryId: 3,
      questionText: 'What is the largest ocean on Earth?',
      options: ['Atlantic', 'Indian', 'Arctic', 'Pacific'],
      correctAnswer: 'Pacific',
      difficulty: GameDifficulty.easy,
    ),
    GameQuestion(
      sourceQuestionId: 'mock-010',
      categoryId: 3,
      questionText: 'Which language is primarily used to style web pages?',
      options: ['HTML', 'CSS', 'SQL', 'Python'],
      correctAnswer: 'CSS',
      difficulty: GameDifficulty.easy,
    ),
  ];

  GameStatus status = GameStatus.setup;
  GameMode mode = GameMode.solo;
  GameDifficulty difficulty = GameDifficulty.easy;
  int categoryId = 1;
  int questionCount = 10;

  List<GameQuestion> questions = [];
  List<GamePlayer> players = [];
  final List<MatchAnswer> answers = [];

  GameMatch? match;
  int currentQuestionIndex = 0;
  int currentPlayerIndex = 0;
  int secondsRemaining = secondsPerQuestion;

  Set<int> hiddenOptionIndexes = {};

  // Each player can use 50/50 once during the game.
  // Player turnOrder uniquely identifies each player in this game.
  final Set<int> _playersWhoUsedFiftyFifty = {};

  // Returns whether the current player has already used 50/50.
  bool get fiftyFiftyUsed {
    final player = currentPlayer;

    return player != null &&
        _playersWhoUsedFiftyFifty.contains(player.turnOrder);
  }

  // Skip is unlimited, so it is never considered used.
  bool get skipUsed => false;

  Timer? _timer;
  DateTime? _questionStartedAt;

  GameQuestion? get currentQuestion =>
      currentQuestionIndex < questions.length
          ? questions[currentQuestionIndex]
          : null;

  GamePlayer? get currentPlayer =>
      players.isEmpty ? null : players[currentPlayerIndex];

  int get totalScore =>
      players.fold(0, (sum, player) => sum + player.score);

  void startGame({
    required GameMode selectedMode,
    required int selectedCategoryId,
    required GameDifficulty selectedDifficulty,
    required int selectedQuestionCount,
    required List<String> playerNames,
    String? createdByPlayerId,
  }) {
    _timer?.cancel();

    mode = selectedMode;
    categoryId = selectedCategoryId;
    difficulty = selectedDifficulty;
    questionCount = selectedQuestionCount.clamp(3, maxQuestions);

    final categoryQuestions = _mockQuestions
        .where(
          (q) =>
              q.categoryId == categoryId &&
              q.difficulty == difficulty,
        )
        .toList();

    // Use questions from the selected category first.
    // If there are not enough, use all mock questions.
    final categoryPool = _mockQuestions
        .where((q) => q.categoryId == categoryId)
        .toList();

    final pool = categoryQuestions.length >= questionCount
        ? categoryQuestions
        : (categoryPool.length >= questionCount
            ? categoryPool
            : _mockQuestions);

    questions = List<GameQuestion>.from(pool)..shuffle();
    questions = questions.take(questionCount).toList();

    final cleanedNames = playerNames
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList();

    if (mode == GameMode.solo) {
      players = [
        const GamePlayer(
          displayName: 'Player 1',
          turnOrder: 1,
        ),
      ];
    } else {
      players = List.generate(
        cleanedNames.length,
        (i) => GamePlayer(
          displayName: cleanedNames[i],
          turnOrder: i + 1,
        ),
      );
    }

    answers.clear();
    currentQuestionIndex = 0;
    currentPlayerIndex = 0;

    hiddenOptionIndexes = {};
    _playersWhoUsedFiftyFifty.clear();

    secondsRemaining = secondsPerQuestion;
    status = GameStatus.playing;

    match = GameMatch(
      createdByPlayerId: createdByPlayerId,
      categoryId: categoryId,
      mode: mode,
      difficulty: difficulty,
      status: GameStatus.playing,
      startedAt: DateTime.now(),
    );

    _startQuestionTimer();
    notifyListeners();
  }

  void _startQuestionTimer() {
    _timer?.cancel();

    secondsRemaining = secondsPerQuestion;
    _questionStartedAt = DateTime.now();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (status != GameStatus.playing) {
          timer.cancel();
          return;
        }

        secondsRemaining--;

        if (secondsRemaining <= 0) {
          secondsRemaining = 0;
          timer.cancel();
          _recordAnswer(null, 'timeout');
        } else {
          notifyListeners();
        }
      },
    );
  }

  void answerQuestion(String answer) {
    if (status != GameStatus.playing || currentQuestion == null) {
      return;
    }

    _recordAnswer(answer, 'answered');
  }

  // Skip can be used an unlimited number of times.
  // In Pass & Play, skipping also moves to the next player's turn.
  void skipQuestion() {
    if (status != GameStatus.playing) {
      return;
    }

    _recordAnswer(null, 'skipped');
  }

  // Each player can use 50/50 once per game.
  void useFiftyFifty() {
    final question = currentQuestion;
    final player = currentPlayer;

    if (status != GameStatus.playing ||
        question == null ||
        player == null ||
        fiftyFiftyUsed) {
      return;
    }

    // Mark only the current player as having used 50/50.
    _playersWhoUsedFiftyFifty.add(player.turnOrder);

    final wrongIndexes = <int>[];

    for (var i = 0; i < question.options.length; i++) {
      if (question.options[i] != question.correctAnswer) {
        wrongIndexes.add(i);
      }
    }

    wrongIndexes.shuffle();

    // Hide exactly two incorrect options.
    hiddenOptionIndexes = wrongIndexes.take(2).toSet();

    notifyListeners();
  }

  void _recordAnswer(String? chosenAnswer, String outcome) {
    final question = currentQuestion;
    final player = currentPlayer;

    if (question == null ||
        player == null ||
        status != GameStatus.playing) {
      return;
    }

    _timer?.cancel();

    final elapsed = _questionStartedAt == null
        ? 0
        : DateTime.now()
            .difference(_questionStartedAt!)
            .inMilliseconds;

    final timeTakenMs = elapsed.clamp(
      0,
      secondsPerQuestion * 1000,
    );

    final isCorrect = chosenAnswer == question.correctAnswer;
    final points = isCorrect ? pointsPerCorrectAnswer : 0;

    answers.add(
      MatchAnswer(
        playerTurnOrder: player.turnOrder,
        questionPosition: currentQuestionIndex + 1,
        sourceQuestionId: question.sourceQuestionId,
        questionText: question.questionText,
        options: List<String>.unmodifiable(question.options),
        correctAnswer: question.correctAnswer,
        chosenAnswer: chosenAnswer,
        outcome: outcome,
        isCorrect: isCorrect,
        timeTakenMs: timeTakenMs,
        pointsAwarded: points,
      ),
    );

    players[currentPlayerIndex] = player.copyWith(
      score: player.score + points,
      correctCount: player.correctCount + (isCorrect ? 1 : 0),
    );

    if (currentQuestionIndex + 1 >= questions.length) {
      _finishGame();
      return;
    }

    currentQuestionIndex++;

    // Rotate players in Pass & Play.
    if (mode == GameMode.passAndPlay && players.isNotEmpty) {
      currentPlayerIndex =
          (currentPlayerIndex + 1) % players.length;
    }

    // Reset the hidden options for the next question.
    // 50/50 usage remains tracked separately for each player.
    hiddenOptionIndexes = {};

    _startQuestionTimer();
    notifyListeners();
  }

  void _finishGame() {
    _timer?.cancel();

    status = GameStatus.finished;

    match = match?.copyWith(
      status: GameStatus.finished,
      completedAt: DateTime.now(),
    );

    notifyListeners();
  }

  void resetGame() {
    _timer?.cancel();

    status = GameStatus.setup;
    match = null;

    questions = [];
    players = [];
    answers.clear();

    currentQuestionIndex = 0;
    currentPlayerIndex = 0;

    secondsRemaining = secondsPerQuestion;
    hiddenOptionIndexes = {};

    _playersWhoUsedFiftyFifty.clear();

    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
