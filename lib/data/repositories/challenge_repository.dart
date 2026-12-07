import '../../models/challenge.dart';

abstract class ChallengeRepository {
  Future<String> createChallenge(Challenge challenge);
  Future<Challenge?> getChallenge(String challengeId);
  Future<void> completeChallenge(String challengeId, String challengedId, int score, int timeMs);
}