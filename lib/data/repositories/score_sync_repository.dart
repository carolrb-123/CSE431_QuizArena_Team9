
abstract class ScoreSyncRepository {
  Future<void> uploadMatchScore({
    required String firebaseUid,
    required String matchId,
    required int score,
    required int correctAnswers,
    required int totalAnswers,
  });
}
