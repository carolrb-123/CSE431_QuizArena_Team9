
import '../../models/challenge_models.dart';

abstract class ChallengeRepository {
  Future<List<OnlinePlayer>> getOnlinePlayers();

  Future<List<ChallengeQuestion>> getQuestions({
    required int count,
  });

  Future<void> createChallenge(ChallengeSession session);

  Future<ChallengeSession?> getChallenge(String sessionId);

  Future<void> completeChallenge(
    String sessionId,
    List<ChallengeParticipantState> participants,
  );
}