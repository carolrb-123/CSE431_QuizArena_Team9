
import 'dart:math';

import '../../models/challenge_models.dart';

class ChallengeOpponentSimulator {
  ChallengeOpponentSimulator({Random? random})
      : _random = random ?? Random();

  final Random _random;

  List<ChallengeParticipantState> simulateAnswer({
    required ChallengeQuestion question,
    required int questionPosition,
    required List<ChallengeParticipantState> participants,
  }) {
    final updatedParticipants =
        List<ChallengeParticipantState>.from(participants);

    final opponentIndex = updatedParticipants.indexWhere(
      (participant) => !participant.isLocalPlayer,
    );

    if (opponentIndex == -1) {
      return updatedParticipants;
    }

    final isCorrect = _random.nextDouble() <
        _correctProbability(question.difficulty);

    String? chosenAnswer;

    if (isCorrect) {
      chosenAnswer = question.correctAnswer;
    } else {
      final wrongAnswers = question.options
          .where((option) => option != question.correctAnswer)
          .toList();

      if (wrongAnswers.isNotEmpty) {
        chosenAnswer =
            wrongAnswers[_random.nextInt(wrongAnswers.length)];
      }
    }

    final pointsAwarded = isCorrect ? 1 : 0;

    final answer = ChallengeAnswer(
      questionPosition: questionPosition,
      chosenAnswer: chosenAnswer,
      outcome: 'answered',
      isCorrect: isCorrect,
      timeTakenMs: 1000 + _random.nextInt(9000),
      pointsAwarded: pointsAwarded,
    );

    final opponent = updatedParticipants[opponentIndex];

    updatedParticipants[opponentIndex] = opponent.copyWith(
      score: opponent.score + pointsAwarded,
      correctCount:
          opponent.correctCount + (isCorrect ? 1 : 0),
      answers: [...opponent.answers, answer],
    );

    return updatedParticipants;
  }

  double _correctProbability(ChallengeDifficulty difficulty) {
    switch (difficulty) {
      case ChallengeDifficulty.easy:
        return 0.80;
      case ChallengeDifficulty.medium:
        return 0.60;
      case ChallengeDifficulty.hard:
        return 0.40;
    }
  }
}
