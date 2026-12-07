import '../challenge_repository.dart';
import '../../../models/challenge.dart';
import '../../../models/question.dart';

class FakeChallengeRepository implements ChallengeRepository {
  final Map<String, Challenge> _challenges = {
    'c1': Challenge(
      id: 'c1',
      challengerId: 'user2',
      challengerScore: 80,
      challengerTimeMs: 45000,
      questions: [
        Question(
          id: 'q1',
          text: 'What is the capital of France?',
          options: ['Berlin', 'London', 'Paris', 'Madrid'],
          correctAnswer: 'Paris',
          category: 'Geography',
        ),
        Question(
          id: 'q2',
          text: 'What is 5 + 7?',
          options: ['10', '11', '12', '13'],
          correctAnswer: '12',
          category: 'Math',
        ),
      ],
      isCompleted: false,
    ),
  };

  @override
  Future<String> createChallenge(Challenge challenge) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final id = 'challenge_${DateTime.now().millisecondsSinceEpoch}';
    _challenges[id] = Challenge(
      id: id,
      challengerId: challenge.challengerId,
      challengedId: challenge.challengedId,
      challengerScore: challenge.challengerScore,
      challengerTimeMs: challenge.challengerTimeMs,
      questions: challenge.questions,
      isCompleted: false,
    );
    return id;
  }

  @override
  Future<Challenge?> getChallenge(String challengeId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _challenges[challengeId];
  }

  @override
  Future<void> completeChallenge(
      String challengeId,
      String challengedId,
      int score,
      int timeMs,
      ) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final existing = _challenges[challengeId];
    if (existing != null) {
      _challenges[challengeId] = Challenge(
        id: existing.id,
        challengerId: existing.challengerId,
        challengedId: challengedId,
        challengerScore: existing.challengerScore,
        challengerTimeMs: existing.challengerTimeMs,
        questions: existing.questions,
        isCompleted: true,
      );
    }
  }
}