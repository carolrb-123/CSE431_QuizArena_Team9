
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/game_models.dart';
import '../data/repositories/game_repository.dart';

class GameViewModel extends ChangeNotifier {
  final GameRepository _gameRepository;

  GameViewModel(this._gameRepository);

  static const int secondsPerQuestion = 35;
  static const int pointsPerCorrectAnswer = 1;
  static const int maxQuestions = 10;

  // --------------------------------------------------
  // CATEGORIES
  // --------------------------------------------------

  List<GameCategory> _categories = [];

  List<GameCategory> get categories => _categories;

  bool isLoadingCategories = false;
  String? categoriesError;

  Future<void> loadCategories() async {
    isLoadingCategories = true;
    categoriesError = null;
    notifyListeners();

    try {
      _categories = await _gameRepository.getCategories();
    } catch (error) {
      categoriesError = error.toString();
      debugPrint('Failed to load categories: $error');
    } finally {
      isLoadingCategories = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // GAME STATE
  // --------------------------------------------------

  GameStatus status = GameStatus.setup;
  GameMode mode = GameMode.solo;
  GameDifficulty difficulty = GameDifficulty.easy;
  bool isDailyGame = false;

  int categoryId = 1;
  int questionCount = 10;
  String? selectedPackId;

  List<GameQuestion> questions = [];
  List<GamePlayer> players = [];

  final List<MatchAnswer> answers = [];

  GameMatch? match;

  int currentQuestionIndex = 0;
  int currentPlayerIndex = 0;
  int secondsRemaining = secondsPerQuestion;

  Set<int> hiddenOptionIndexes = {};

  final Set<int> _playersWhoUsedFiftyFifty = {};

  Timer? _timer;
  DateTime? _questionStartedAt;

  bool _isSavingResult = false;

  bool get isSavingResult => _isSavingResult;

  bool get fiftyFiftyUsed {
    final player = currentPlayer;
    return player != null &&
        _playersWhoUsedFiftyFifty.contains(player.turnOrder);
  }

  bool get skipUsed => false;

  // --------------------------------------------------
  // GETTERS
  // --------------------------------------------------

  GameQuestion? get currentQuestion {
    if (currentQuestionIndex < 0 ||
        currentQuestionIndex >= questions.length) {
      return null;
    }

    return questions[currentQuestionIndex];
  }

  GamePlayer? get currentPlayer {
    if (players.isEmpty ||
        currentPlayerIndex < 0 ||
        currentPlayerIndex >= players.length) {
      return null;
    }

    return players[currentPlayerIndex];
  }

  int get totalScore =>
      players.fold(0, (sum, player) => sum + player.score);

  // --------------------------------------------------
  // START GAME
  // --------------------------------------------------

  Future<void> startGame({
    required GameMode selectedMode,
    required int selectedCategoryId,
    required GameDifficulty selectedDifficulty,
    required int selectedQuestionCount,
    required List<String> playerNames,
    bool isDaily = false,
    String? selectedPackId,
    String? createdByPlayerId,
  }) async {
    _timer?.cancel();

    status = GameStatus.setup;
    notifyListeners();

    mode = selectedMode;
    categoryId = selectedCategoryId;
    difficulty = selectedDifficulty;
    isDailyGame = isDaily;

    questionCount = selectedQuestionCount.clamp(
      selectedPackId == null ? 3 : 2,
      maxQuestions,
    );
    this.selectedPackId = selectedPackId;

    // Load questions from the real repository.
    final List<GameQuestion> loadedQuestions;

    if (selectedPackId != null) {
      final packQuestions =
          await _gameRepository.getPackQuestions(selectedPackId);

      if (packQuestions.length < questionCount) {
        throw StateError(
          'This pack only contains ${packQuestions.length} questions. '
          'Choose a shorter game or another pack.',
        );
      }

      loadedQuestions = packQuestions.take(questionCount).toList();
    } else {
      loadedQuestions = await _gameRepository.getQuestions(
        categoryId: categoryId,
        difficulty: difficulty,
        count: questionCount,
      );
    }

    if (loadedQuestions.length < questionCount) {
      throw StateError(
        'Not enough questions are available for this game.',
      );
    }

    questions = loadedQuestions;

    // Validate player names.
    final cleanedNames = playerNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (mode == GameMode.solo) {
      players = [
        GamePlayer(
          playerId: createdByPlayerId,
          displayName: 'Player 1',
          turnOrder: 1,
        ),
      ];
    } else {
      if (cleanedNames.length < 2 || cleanedNames.length > 4) {
        throw StateError(
          'Pass & Play requires between two and four players.',
        );
      }

      if (cleanedNames.toSet().length != cleanedNames.length) {
        throw StateError(
          'Each player must have a unique name.',
        );
      }

      players = List.generate(
        cleanedNames.length,
        (index) => GamePlayer(
          displayName: cleanedNames[index],
          turnOrder: index + 1,
        ),
      );
    }

    answers.clear();

    currentQuestionIndex = 0;
    currentPlayerIndex = 0;

    hiddenOptionIndexes = {};
    _playersWhoUsedFiftyFifty.clear();

    secondsRemaining = secondsPerQuestion;

    match = GameMatch(
      createdByPlayerId: createdByPlayerId,
      categoryId: selectedPackId == null ? categoryId : null,
      packId: selectedPackId,
      mode: mode,
      difficulty: difficulty,
      status: GameStatus.playing,
      startedAt: DateTime.now(),
    );

    status = GameStatus.playing;

    _startQuestionTimer();
    notifyListeners();
  }

  // --------------------------------------------------
  // TIMER
  // --------------------------------------------------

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

  // --------------------------------------------------
  // ANSWERING
  // --------------------------------------------------

  void answerQuestion(String answer) {
    if (status != GameStatus.playing || currentQuestion == null) {
      return;
    }

    _recordAnswer(answer, 'answered');
  }

  void skipQuestion() {
    if (status != GameStatus.playing) {
      return;
    }

    _recordAnswer(null, 'skipped');
  }

  // --------------------------------------------------
  // 50/50
  // --------------------------------------------------

  void useFiftyFifty() {
    final question = currentQuestion;
    final player = currentPlayer;

    if (status != GameStatus.playing ||
        question == null ||
        player == null ||
        fiftyFiftyUsed) {
      return;
    }

    _playersWhoUsedFiftyFifty.add(player.turnOrder);

    final wrongIndexes = <int>[];

    for (var i = 0; i < question.options.length; i++) {
      if (question.options[i] != question.correctAnswer) {
        wrongIndexes.add(i);
      }
    }

    wrongIndexes.shuffle();

    hiddenOptionIndexes = wrongIndexes.take(2).toSet();

    notifyListeners();
  }

  // --------------------------------------------------
  // RECORD ANSWER
  // --------------------------------------------------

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

    final timeTakenMs = elapsed
        .clamp(0, secondsPerQuestion * 1000)
        .toInt();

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

    if (mode == GameMode.passAndPlay && players.isNotEmpty) {
      currentPlayerIndex =
          (currentPlayerIndex + 1) % players.length;
    }

    hiddenOptionIndexes = {};

    _startQuestionTimer();
    notifyListeners();
  }

  // --------------------------------------------------
  // FINISH AND SAVE GAME
  // --------------------------------------------------

  void _finishGame() {
    _timer?.cancel();

    status = GameStatus.finished;

    match = match?.copyWith(
      status: GameStatus.finished,
      completedAt: DateTime.now(),
    );

    notifyListeners();

    _saveGameResult();
  }

  Future<void> _saveGameResult() async {
    final completedMatch = match;

    if (completedMatch == null || _isSavingResult) {
      return;
    }

    final completedAnswers =
        List<MatchAnswer>.unmodifiable(answers);

    final completedPlayers =
        List<GamePlayer>.unmodifiable(players);

    _isSavingResult = true;
    notifyListeners();

    try {
      final matchId = await _gameRepository.saveMatch(
        completedMatch,
        completedPlayers,
      );

      await _gameRepository.saveAnswers(
        matchId,
        completedAnswers,
      );

      debugPrint('Game result saved successfully: $matchId');
    } catch (error, stackTrace) {
      debugPrint('Failed to save game result: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isSavingResult = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // RESET
  // --------------------------------------------------

  void resetGame() {
    _timer?.cancel();

    status = GameStatus.setup;
    match = null;
    isDailyGame = false;

    questions = [];
    players = [];
    answers.clear();

    currentQuestionIndex = 0;
    currentPlayerIndex = 0;

    secondsRemaining = secondsPerQuestion;
    hiddenOptionIndexes = {};

    selectedPackId = null;
    _playersWhoUsedFiftyFifty.clear();

    _questionStartedAt = null;

    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
