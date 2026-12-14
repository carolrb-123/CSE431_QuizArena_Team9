import 'package:flutter_test/flutter_test.dart';
import 'package:project/data/repositories/firestore_challenge_repository.dart';
import 'package:project/models/challenge_models.dart';

void main() {
  group('ChallengeEvaluator Tests', () {
    test('Player with higher score wins', () {
      final challenger = ChallengeParticipantState(
        playerId: 'player1',
        displayName: 'Alice',
        isLocalPlayer: true,
        score: 100, // Higher score
      );

      final opponent = ChallengeParticipantState(
        playerId: 'player2',
        displayName: 'Bob',
        isLocalPlayer: false,
        score: 80,
      );

      final winnerId = ChallengeEvaluator.determineWinner(challenger, opponent);

      expect(winnerId, 'player1');
    });

    test('Opponent with higher score wins', () {
      final challenger = ChallengeParticipantState(
        playerId: 'player1',
        displayName: 'Alice',
        isLocalPlayer: true,
        score: 50,
      );

      final opponent = ChallengeParticipantState(
        playerId: 'player2',
        displayName: 'Bob',
        isLocalPlayer: false,
        score: 90, // Higher score
      );

      final winnerId = ChallengeEvaluator.determineWinner(challenger, opponent);

      expect(winnerId, 'player2');
    });

    test('Tie breaker: Faster player wins on equal score', () {
      final challenger = ChallengeParticipantState(
        playerId: 'player1',
        displayName: 'Alice',
        isLocalPlayer: true,
        score: 100,
        answers: [
          ChallengeAnswer(
            questionPosition: 1,
            outcome: 'correct',
            isCorrect: true,
            timeTakenMs: 1500, // Faster (total 2000)
            pointsAwarded: 50,
            chosenAnswer: 'A',
          ),
          ChallengeAnswer(
            questionPosition: 2,
            outcome: 'correct',
            isCorrect: true,
            timeTakenMs: 500,
            pointsAwarded: 50,
            chosenAnswer: 'B',
          ),
        ],
      );

      final opponent = ChallengeParticipantState(
        playerId: 'player2',
        displayName: 'Bob',
        isLocalPlayer: false,
        score: 100,
        answers: [
          ChallengeAnswer(
            questionPosition: 1,
            outcome: 'correct',
            isCorrect: true,
            timeTakenMs: 3000, // Slower (total 4000)
            pointsAwarded: 50,
            chosenAnswer: 'A',
          ),
          ChallengeAnswer(
            questionPosition: 2,
            outcome: 'correct',
            isCorrect: true,
            timeTakenMs: 1000,
            pointsAwarded: 50,
            chosenAnswer: 'B',
          ),
        ],
      );

      final winnerId = ChallengeEvaluator.determineWinner(challenger, opponent);

      expect(winnerId, 'player1');
    });

    test('Exact Draw returns "draw"', () {
      final answers = [
        ChallengeAnswer(
          questionPosition: 1,
          outcome: 'correct',
          isCorrect: true,
          timeTakenMs: 2000,
          pointsAwarded: 50,
          chosenAnswer: 'A',
        ),
      ];

      final challenger = ChallengeParticipantState(
        playerId: 'player1',
        displayName: 'Alice',
        isLocalPlayer: true,
        score: 50,
        answers: answers, // Exact same answers & time
      );

      final opponent = ChallengeParticipantState(
        playerId: 'player2',
        displayName: 'Bob',
        isLocalPlayer: false,
        score: 50,
        answers: answers,
      );

      final winnerId = ChallengeEvaluator.determineWinner(challenger, opponent);

      expect(winnerId, 'draw');
    });
  });
}