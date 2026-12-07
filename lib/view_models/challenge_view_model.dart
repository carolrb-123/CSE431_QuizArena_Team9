import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/challenge_models.dart';

class ChallengeViewModel extends ChangeNotifier {
  static const int secondsPerQuestion = 10;
  static const int pointsPerCorrectAnswer = 1;
  static const int totalQuestions = 10;

  final Random _random = Random();

  Timer? _timer;
  int _remainingSeconds = secondsPerQuestion;
  DateTime? _questionStartedAt;

  String? _selectedPlayerId;
  ChallengeInvitationStatus _invitationStatus =
      ChallengeInvitationStatus.none;

  ChallengeSession? _session;

  bool _skipRequested = false;
  bool _fiftyFiftyUsed = false;
  Set<int> _hiddenOptionIndexes = {};

  final List<OnlinePlayer> _onlinePlayers = const [
    OnlinePlayer(
      id: 'player_1',
      username: 'QuizMaster',
      isOnline: true,
      isAvailable: true,
    ),
    OnlinePlayer(
      id: 'player_2',
      username: 'BrainStorm',
      isOnline: true,
      isAvailable: true,
    ),
    OnlinePlayer(
      id: 'player_3',
      username: 'TriviaKing',
      isOnline: true,
      isAvailable: false,
    ),
    OnlinePlayer(
      id: 'player_4',
      username: 'SmartCookie',
      isOnline: false,
      isAvailable: false,
    ),
    OnlinePlayer(
      id: 'player_5',
      username: 'KnowledgeHunter',
      isOnline: true,
      isAvailable: true,
    ),
  ];

  final List<ChallengeQuestion> _questionBank = const [
    ChallengeQuestion(
      id: 'q1',
      question: 'Which planet is known as the Red Planet?',
      options: ['Venus', 'Mars', 'Jupiter', 'Mercury'],
      correctAnswer: 'Mars',
      difficulty: ChallengeDifficulty.easy,
    ),
    ChallengeQuestion(
      id: 'q2',
      question: 'The Great Pyramids of Giza are located in which country?',
      options: ['Mexico', 'Greece', 'Egypt', 'India'],
      correctAnswer: 'Egypt',
      difficulty: ChallengeDifficulty.easy,
    ),
    ChallengeQuestion(
      id: 'q3',
      question: 'How many sides does a hexagon have?',
      options: ['Five', 'Six', 'Seven', 'Eight'],
      correctAnswer: 'Six',
      difficulty: ChallengeDifficulty.easy,
    ),
    ChallengeQuestion(
      id: 'q4',
      question: 'What is the chemical symbol for gold?',
      options: ['Ag', 'Fe', 'Au', 'Go'],
      correctAnswer: 'Au',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'q5',
      question: 'In which year did World War II end?',
      options: ['1943', '1944', '1945', '1946'],
      correctAnswer: '1945',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'q6',
      question: 'What is the largest ocean on Earth?',
      options: [
        'Atlantic Ocean',
        'Indian Ocean',
        'Arctic Ocean',
        'Pacific Ocean',
      ],
      correctAnswer: 'Pacific Ocean',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'q7',
      question: 'Which gas makes up most of Earth’s atmosphere?',
      options: ['Oxygen', 'Carbon dioxide', 'Nitrogen', 'Hydrogen'],
      correctAnswer: 'Nitrogen',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'q8',
      question: 'Which treaty formally ended the state of war between '
          'Germany and the Allied Powers after World War I?',
      options: [
        'Treaty of Paris',
        'Treaty of Versailles',
        'Treaty of Rome',
        'Treaty of Vienna',
      ],
      correctAnswer: 'Treaty of Versailles',
      difficulty: ChallengeDifficulty.hard,
    ),
    ChallengeQuestion(
      id: 'q9',
      question: 'What is the SI unit of electrical capacitance?',
      options: ['Ohm', 'Volt', 'Farad', 'Watt'],
      correctAnswer: 'Farad',
      difficulty: ChallengeDifficulty.hard,
    ),
    ChallengeQuestion(
      id: 'q10',
      question: 'Which mathematician is commonly credited with introducing '
          'the use of imaginary numbers?',
      options: [
        'Leonhard Euler',
        'René Descartes',
        'Carl Friedrich Gauss',
        'Rafael Bombelli',
      ],
      correctAnswer: 'Rafael Bombelli',
      difficulty: ChallengeDifficulty.hard,
    ),
  ];

  List<OnlinePlayer> get onlinePlayers => _onlinePlayers;

  List<OnlinePlayer> get availablePlayers =>
      _onlinePlayers.where((player) {
        return player.isOnline && player.isAvailable;
      }).toList();

  String? get selectedPlayerId => _selectedPlayerId;

  OnlinePlayer? get selectedPlayer {
    if (_selectedPlayerId == null) return null;

    for (final player in _onlinePlayers) {
      if (player.id == _selectedPlayerId) return player;
    }

    return null;
  }

  ChallengeInvitationStatus get invitationStatus => _invitationStatus;

  bool get invitationPending =>
      _invitationStatus == ChallengeInvitationStatus.pending;

  bool get invitationAccepted =>
      _invitationStatus == ChallengeInvitationStatus.accepted;

  bool get invitationDeclined =>
      _invitationStatus == ChallengeInvitationStatus.declined;

  ChallengeSession? get session => _session;

  bool get isPlaying =>
      _session?.status == ChallengeSessionStatus.inProgress;

  bool get isFinished =>
      _session?.status == ChallengeSessionStatus.finished;

  int get remainingSeconds => _remainingSeconds;

  bool get skipRequested => _skipRequested;

  bool get fiftyFiftyUsed => _fiftyFiftyUsed;

  Set<int> get hiddenOptionIndexes => _hiddenOptionIndexes;

  int get currentQuestionIndex =>
      _session?.currentQuestionIndex ?? 0;

  ChallengeQuestion? get currentQuestion {
    final currentSession = _session;

    if (currentSession == null) return null;

    final index = currentSession.currentQuestionIndex;

    if (index < 0 || index >= currentSession.questions.length) {
      return null;
    }

    return currentSession.questions[index];
  }

  ChallengeParticipantState? get localParticipant {
    final participants = _session?.participants ?? [];

    for (final participant in participants) {
      if (participant.isLocalPlayer) return participant;
    }

    return null;
  }

  ChallengeParticipantState? get opponentParticipant {
    final participants = _session?.participants ?? [];

    for (final participant in participants) {
      if (!participant.isLocalPlayer) return participant;
    }

    return null;
  }

  void selectPlayer(String playerId) {
    final player = _onlinePlayers.where((p) => p.id == playerId);

    if (player.isEmpty ||
        !player.first.isOnline ||
        !player.first.isAvailable) {
      return;
    }

    _selectedPlayerId = playerId;
    _invitationStatus = ChallengeInvitationStatus.none;
    notifyListeners();
  }

  void sendChallenge() {
    if (selectedPlayer == null) return;

    _invitationStatus = ChallengeInvitationStatus.pending;
    notifyListeners();
  }

  void simulateAcceptance() {
    if (!invitationPending || selectedPlayer == null) return;

    _invitationStatus = ChallengeInvitationStatus.accepted;

    final questions = List<ChallengeQuestion>.from(_questionBank)
      ..shuffle(_random);

    _session = ChallengeSession(
      sessionId: DateTime.now().microsecondsSinceEpoch.toString(),
      challengerName: 'You',
      opponent: selectedPlayer!,
      questions: questions,
      status: ChallengeSessionStatus.ready,
      createdAt: DateTime.now(),
    );

    notifyListeners();
  }

  void simulateRejection() {
    if (!invitationPending) return;

    _invitationStatus = ChallengeInvitationStatus.declined;
    notifyListeners();
  }

  void startChallengeMatch() {
    final currentSession = _session;

    if (currentSession == null ||
        currentSession.status != ChallengeSessionStatus.ready) {
      return;
    }

    _session = currentSession.copyWith(
      status: ChallengeSessionStatus.inProgress,
      currentQuestionIndex: 0,
      participants: [
        const ChallengeParticipantState(
          playerId: 'local_player',
          displayName: 'You',
          isLocalPlayer: true,
        ),
        ChallengeParticipantState(
          playerId: currentSession.opponent.id,
          displayName: currentSession.opponent.username,
          isLocalPlayer: false,
        ),
      ],
    );

    _fiftyFiftyUsed = false;
    _skipRequested = false;
    _hiddenOptionIndexes = {};
    _startQuestionTimer();

    notifyListeners();
  }

  void _startQuestionTimer() {
    _timer?.cancel();

    _remainingSeconds = secondsPerQuestion;
    _questionStartedAt = DateTime.now();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!isPlaying) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        notifyListeners();
      }

      if (_remainingSeconds <= 0) {
        timer.cancel();
        _submitLocalAnswer(
          chosenAnswer: null,
          outcome: _skipRequested ? 'skipped' : 'timeout',
        );
      }
    });
  }

  void answerQuestion(String answer) {
    if (!isPlaying || _skipRequested) return;

    _submitLocalAnswer(
      chosenAnswer: answer,
      outcome: 'answered',
    );
  }

  void skipQuestion() {
    if (!isPlaying || _skipRequested) return;

    _skipRequested = true;
    notifyListeners();
  }

  void useFiftyFifty() {
    final question = currentQuestion;

    if (!isPlaying || question == null || _fiftyFiftyUsed) return;

    final wrongIndexes = <int>[];

    for (int i = 0; i < question.options.length; i++) {
      if (question.options[i] != question.correctAnswer) {
        wrongIndexes.add(i);
      }
    }

    wrongIndexes.shuffle(_random);

    _hiddenOptionIndexes = wrongIndexes.take(2).toSet();
    _fiftyFiftyUsed = true;

    notifyListeners();
  }

  void _submitLocalAnswer({
    required String? chosenAnswer,
    required String outcome,
  }) {
    final currentSession = _session;
    final question = currentQuestion;

    if (currentSession == null || question == null || !isPlaying) {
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

    final isCorrect =
        chosenAnswer != null && chosenAnswer == question.correctAnswer;

    final pointsAwarded =
        isCorrect ? pointsPerCorrectAnswer : 0;

    final localAnswer = ChallengeAnswer(
      questionPosition: currentSession.currentQuestionIndex,
      chosenAnswer: chosenAnswer,
      outcome: outcome,
      isCorrect: isCorrect,
      timeTakenMs: timeTakenMs,
      pointsAwarded: pointsAwarded,
    );

    final updatedParticipants =
        List<ChallengeParticipantState>.from(
      currentSession.participants,
    );

    final localIndex = updatedParticipants.indexWhere(
      (participant) => participant.isLocalPlayer,
    );

    if (localIndex != -1) {
      final participant = updatedParticipants[localIndex];

      updatedParticipants[localIndex] = participant.copyWith(
        score: participant.score + pointsAwarded,
        correctCount: participant.correctCount + (isCorrect ? 1 : 0),
        answers: [...participant.answers, localAnswer],
      );
    }

    _simulateOpponentAnswer(
      question: question,
      questionPosition: currentSession.currentQuestionIndex,
      participants: updatedParticipants,
    );

    final nextIndex = currentSession.currentQuestionIndex + 1;

    final isLastQuestion = nextIndex >= currentSession.questions.length;

    _session = currentSession.copyWith(
      participants: updatedParticipants,
      currentQuestionIndex: nextIndex,
      status: isLastQuestion
          ? ChallengeSessionStatus.finished
          : ChallengeSessionStatus.inProgress,
    );

    _skipRequested = false;
    _hiddenOptionIndexes = {};

    if (isLastQuestion) {
      _timer?.cancel();
      _remainingSeconds = 0;
    } else {
      _startQuestionTimer();
    }

    notifyListeners();
  }

  void _simulateOpponentAnswer({
    required ChallengeQuestion question,
    required int questionPosition,
    required List<ChallengeParticipantState> participants,
  }) {
    final opponentIndex = participants.indexWhere(
      (participant) => !participant.isLocalPlayer,
    );

    if (opponentIndex == -1) return;

    final probability =
        _opponentCorrectProbability(question.difficulty);

    final isCorrect = _random.nextDouble() < probability;

    String? chosenAnswer;

    if (isCorrect) {
      chosenAnswer = question.correctAnswer;
    } else {
      final wrongAnswers = question.options
          .where((option) => option != question.correctAnswer)
          .toList();

      chosenAnswer = wrongAnswers[
          _random.nextInt(wrongAnswers.length)];
    }

    final pointsAwarded =
        isCorrect ? pointsPerCorrectAnswer : 0;

    final answer = ChallengeAnswer(
      questionPosition: questionPosition,
      chosenAnswer: chosenAnswer,
      outcome: 'answered',
      isCorrect: isCorrect,
      timeTakenMs: 1000 + _random.nextInt(9000),
      pointsAwarded: pointsAwarded,
    );

    final opponent = participants[opponentIndex];

    participants[opponentIndex] = opponent.copyWith(
      score: opponent.score + pointsAwarded,
      correctCount: opponent.correctCount + (isCorrect ? 1 : 0),
      answers: [...opponent.answers, answer],
    );
  }

  double _opponentCorrectProbability(
    ChallengeDifficulty difficulty,
  ) {
    switch (difficulty) {
      case ChallengeDifficulty.easy:
        return 0.80;
      case ChallengeDifficulty.medium:
        return 0.60;
      case ChallengeDifficulty.hard:
        return 0.40;
    }
  }

  void resetChallenge() {
    _timer?.cancel();

    _remainingSeconds = secondsPerQuestion;
    _questionStartedAt = null;

    _selectedPlayerId = null;
    _invitationStatus = ChallengeInvitationStatus.none;
    _session = null;

    _skipRequested = false;
    _fiftyFiftyUsed = false;
    _hiddenOptionIndexes = {};

    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}