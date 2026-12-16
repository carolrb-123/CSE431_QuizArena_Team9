import 'package:flutter/foundation.dart';

enum ChallengeDifficulty {
  easy,
  medium,
  hard,
}

enum ChallengeInvitationStatus {
  none,
  pending,
  accepted,
  declined,
}

enum ChallengeSessionStatus {
  ready,
  inProgress,
  finished,
}

@immutable
class OnlinePlayer {
  const OnlinePlayer({
    required this.id,
    required this.username,
    required this.isOnline,
    required this.isAvailable,
  });

  final String id;
  final String username;
  final bool isOnline;
  final bool isAvailable;
}

@immutable
class ChallengeQuestion {
  const ChallengeQuestion({
    this.category = '',
    required this.id,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.difficulty,
    this.explanation = '',
  });

  final String id;
  final String question;
  final String category;
  final List<String> options;
  final String correctAnswer;
  final ChallengeDifficulty difficulty;
  final String explanation;
}

@immutable
class ChallengeAnswer {
  const ChallengeAnswer({
    required this.questionPosition,
    required this.chosenAnswer,
    required this.outcome,
    required this.isCorrect,
    required this.timeTakenMs,
    required this.pointsAwarded,
  });

  final int questionPosition;
  final String? chosenAnswer;
  final String outcome;
  final bool isCorrect;
  final int timeTakenMs;
  final int pointsAwarded;
}

@immutable
class ChallengeParticipantState {
  const ChallengeParticipantState({
    required this.playerId,
    required this.displayName,
    required this.isLocalPlayer,
    this.score = 0,
    this.correctCount = 0,
    this.answers = const [],
  });

  final String playerId;
  final String displayName;
  final bool isLocalPlayer;
  final int score;
  final int correctCount;
  final List<ChallengeAnswer> answers;

  ChallengeParticipantState copyWith({
    int? score,
    int? correctCount,
    List<ChallengeAnswer>? answers,
  }) {
    return ChallengeParticipantState(
      playerId: playerId,
      displayName: displayName,
      isLocalPlayer: isLocalPlayer,
      score: score ?? this.score,
      correctCount: correctCount ?? this.correctCount,
      answers: answers ?? this.answers,
    );
  }
}

@immutable
class ChallengeSession {
  const ChallengeSession({
    required this.sessionId,
    required this.challengerName,
    required this.opponent,
    required this.questions,
    required this.status,
    required this.createdAt,
    this.participants = const [],
    this.currentQuestionIndex = 0,
  });

  final String sessionId;
  final String challengerName;
  final OnlinePlayer opponent;
  final List<ChallengeQuestion> questions;
  final ChallengeSessionStatus status;
  final DateTime createdAt;
  final List<ChallengeParticipantState> participants;
  final int currentQuestionIndex;

  ChallengeSession copyWith({
    ChallengeSessionStatus? status,
    List<ChallengeParticipantState>? participants,
    int? currentQuestionIndex,
  }) {
    return ChallengeSession(
      sessionId: sessionId,
      challengerName: challengerName,
      opponent: opponent,
      questions: questions,
      status: status ?? this.status,
      createdAt: createdAt,
      participants: participants ?? this.participants,
      currentQuestionIndex:
          currentQuestionIndex ?? this.currentQuestionIndex,
    );
  }
}
