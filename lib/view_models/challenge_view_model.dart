
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;

import '../core/errors/app_exceptions.dart';
import '../models/challenge_models.dart';
import '../data/repositories/challenge_repository.dart';
import 'helpers/challenge_opponent_simulator.dart';

class ChallengeViewModel extends ChangeNotifier {
  ChallengeViewModel(this._challengeRepository, this._currentUser);

  final User? Function() _currentUser;
  String? _challengerId;
  final ChallengeRepository _challengeRepository;
  final ChallengeOpponentSimulator _opponentSimulator =
      ChallengeOpponentSimulator();

  static const int secondsPerQuestion = 35;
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

  List<OnlinePlayer> _onlinePlayers = [];

  bool _isLoadingPlayers = false;
  int _playerRequest = 0;
  String? _playersForUid;
  String? _playerLoadError;
  String? get playerLoadError => _playerLoadError;
  bool _isLoadingQuestions = false;
  String? _errorMessage;

  int _pendingSaves = 0;

  // Players

  List<OnlinePlayer> get onlinePlayers => _onlinePlayers;

  List<OnlinePlayer> get availablePlayers =>
      _onlinePlayers.where((player) {
        return player.isOnline && player.isAvailable;
      }).toList();

  bool get isLoadingPlayers => _isLoadingPlayers;

  bool get isLoadingQuestions => _isLoadingQuestions;

  bool get isSavingResult => _pendingSaves > 0;

  String? get errorMessage => _errorMessage;

  String? get selectedPlayerId => _selectedPlayerId;

  OnlinePlayer? get selectedPlayer {
    final playerId = _selectedPlayerId;

    if (playerId == null) return null;

    for (final player in _onlinePlayers) {
      if (player.id == playerId) return player;
    }

    return null;
  }

  Future<void> loadOnlinePlayers() async {
    final uid = _currentUser()?.uid;
    final request = ++_playerRequest;
    if (uid != _playersForUid) {
      _playersForUid = uid;
      _onlinePlayers = [];
      resetChallenge();
    }
    _isLoadingPlayers = true;
    _playerLoadError = null;
    notifyListeners();

    try {
      if (uid == null) return;
      final players = await _challengeRepository.getOnlinePlayers();
      if (request != _playerRequest || uid != _currentUser()?.uid) return;
      _onlinePlayers = players.where((player) =>
          player.id != uid && player.isOnline && player.isAvailable).toList();

      if (_selectedPlayerId != null &&
          !_onlinePlayers.any(
            (player) =>
                player.id == _selectedPlayerId &&
                player.isOnline &&
                player.isAvailable,
          )) {
        _selectedPlayerId = null;
        _invitationStatus = ChallengeInvitationStatus.none;
      }
    } catch (error) {
      if (request != _playerRequest || uid != _currentUser()?.uid) return;
      _playerLoadError = 'Could not load players. Tap refresh to try again.';
      debugPrint('Failed to load players: $error');
    } finally {
      if (request == _playerRequest) {
        _isLoadingPlayers = false;
        notifyListeners();
      }
    }
  }

  void selectPlayer(String playerId) {
    if (_isLoadingQuestions) return;
    final matchingPlayers =
        _onlinePlayers.where((player) => player.id == playerId);

    if (matchingPlayers.isEmpty) return;

    final player = matchingPlayers.first;

    if (!player.isOnline || !player.isAvailable) return;

    _selectedPlayerId = playerId;
    _invitationStatus = ChallengeInvitationStatus.none;
    _errorMessage = null;

    notifyListeners();
  }

  // Invitations

  ChallengeInvitationStatus get invitationStatus =>
      _invitationStatus;

  bool get invitationPending =>
      _invitationStatus == ChallengeInvitationStatus.pending;

  bool get invitationAccepted =>
      _invitationStatus == ChallengeInvitationStatus.accepted;

  bool get invitationDeclined =>
      _invitationStatus == ChallengeInvitationStatus.declined;

  void sendChallenge() {
    if (selectedPlayer == null) return;

    _invitationStatus = ChallengeInvitationStatus.pending;
    _errorMessage = null;

    notifyListeners();
  }

  Future<void> simulateAcceptance() async {
    if (_isLoadingQuestions) return;
    final user = _currentUser();
    if (user == null || !invitationPending || selectedPlayer == null) return;

    _isLoadingQuestions = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final questions = await _challengeRepository.getQuestions(
        count: totalQuestions,
      );

      if (questions.isEmpty) {
        throw StateError('No challenge questions are available.');
      }

      if (_currentUser()?.uid != user.uid) return;
      final opponent = selectedPlayer;

      if (opponent == null) {
        throw StateError(
          'The selected player is no longer available.',
        );
      }

      final now = DateTime.now();
      final sessionId = now.microsecondsSinceEpoch.toString();

      final newSession = ChallengeSession(
        sessionId: sessionId,
        challengerName: user.displayName ?? 'Player',
        opponent: opponent,
        questions: questions,
        status: ChallengeSessionStatus.ready,
        createdAt: now,
      );

      await _challengeRepository.createChallenge(newSession);

      if (_currentUser()?.uid != user.uid) return;
      _challengerId = user.uid;
      _session = newSession;
      _invitationStatus = ChallengeInvitationStatus.accepted;
    } on AppException catch (error) {
      _errorMessage = error.message;
    } catch (error) {
      _errorMessage = 'Could not prepare the challenge. Please try again.';
      debugPrint('Failed to prepare challenge: $error');
    } finally {
      _isLoadingQuestions = false;
      notifyListeners();
    }
  }

  void simulateRejection() {
    if (_isLoadingQuestions || !invitationPending) return;

    _invitationStatus = ChallengeInvitationStatus.declined;
    notifyListeners();
  }

  // Session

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

  // Gameplay

  void startChallengeMatch() {
    final currentSession = _session;
    final user = _currentUser();

    if (user == null || user.uid != _challengerId || currentSession == null ||
        currentSession.status != ChallengeSessionStatus.ready) {
      return;
    }

    _session = currentSession.copyWith(
      status: ChallengeSessionStatus.inProgress,
      currentQuestionIndex: 0,
      participants: [
        ChallengeParticipantState(
          playerId: user.uid,
          displayName: currentSession.challengerName,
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

  void answerQuestion(String answer) {
    if (!isPlaying || _skipRequested) return;

    _submitLocalAnswer(
      chosenAnswer: answer,
      outcome: 'answered',
    );
  }

  // Skip requests wait for the timer to expire.
  void skipQuestion() {
    if (!isPlaying || _skipRequested) return;

    _skipRequested = true;
    notifyListeners();
  }

  void useFiftyFifty() {
    final question = currentQuestion;

    if (!isPlaying || question == null || _fiftyFiftyUsed) {
      return;
    }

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

  // Timer

  void _startQuestionTimer() {
    _timer?.cancel();

    _remainingSeconds = secondsPerQuestion;
    _questionStartedAt = DateTime.now();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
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
      },
    );
  }

  void _submitLocalAnswer({
    required String? chosenAnswer,
    required String outcome,
  }) {
    final currentSession = _session;
    final question = currentQuestion;

    if (currentSession == null ||
        question == null ||
        !isPlaying) {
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
        chosenAnswer != null &&
        chosenAnswer == question.correctAnswer;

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
        correctCount:
            participant.correctCount + (isCorrect ? 1 : 0),
        answers: [...participant.answers, localAnswer],
      );
    }

    final participantsAfterOpponentAnswer =
        _opponentSimulator.simulateAnswer(
      question: question,
      questionPosition: currentSession.currentQuestionIndex,
      participants: updatedParticipants,
    );

    final nextIndex = currentSession.currentQuestionIndex + 1;

    final isLastQuestion =
        nextIndex >= currentSession.questions.length;

    _session = currentSession.copyWith(
      participants: participantsAfterOpponentAnswer,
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
      _saveCompletedChallenge();
    } else {
      _startQuestionTimer();
    }

    notifyListeners();
  }

  // Saving

  Future<void> _saveCompletedChallenge() async {
    final completedSession = _session;

    if (completedSession == null) return;

    final completedParticipants =
        List<ChallengeParticipantState>.unmodifiable(
      completedSession.participants.map(
        (participant) => participant.copyWith(
          answers: List<ChallengeAnswer>.unmodifiable(
            participant.answers,
          ),
        ),
      ),
    );

    _pendingSaves++;
    notifyListeners();

    try {
      await _challengeRepository.completeChallenge(
        completedSession.sessionId,
        completedParticipants,
      );
    } catch (error, stackTrace) {
      debugPrint('Failed to save challenge result: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _pendingSaves--;
      notifyListeners();
    }
  }

  // Reset

  void resetChallenge() {
    _challengerId = null;
    _timer?.cancel();

    _remainingSeconds = secondsPerQuestion;
    _questionStartedAt = null;

    _selectedPlayerId = null;
    _invitationStatus = ChallengeInvitationStatus.none;
    _session = null;

    _skipRequested = false;
    _fiftyFiftyUsed = false;
    _hiddenOptionIndexes = {};

    _errorMessage = null;

    notifyListeners();
  }

  @override
  void dispose() {
    _playerRequest++;
    _timer?.cancel();
    super.dispose();
  }
}
