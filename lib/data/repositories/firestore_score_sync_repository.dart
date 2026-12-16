
import 'package:cloud_firestore/cloud_firestore.dart';

import 'score_sync_repository.dart';

class FirestoreScoreSyncRepository implements ScoreSyncRepository {
  FirestoreScoreSyncRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  String _currentWeekKey() {
    final now = DateTime.now().toUtc();

    final monday = DateTime.utc(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));

    final month = monday.month.toString().padLeft(2, '0');
    final day = monday.day.toString().padLeft(2, '0');

    return '${monday.year}-$month-$day';
  }

  @override
  Future<void> uploadMatchScore({
    required String firebaseUid,
    required String matchId,
    required int score,
    required int correctAnswers,
    required int totalAnswers,
  }) async {
    final playerRef = _firestore
        .collection('players')
        .doc(firebaseUid);

    final processedMatchRef = playerRef
        .collection('processedMatches')
        .doc(matchId);

    final weekKey = _currentWeekKey();

    await _firestore.runTransaction((transaction) async {
      // Check whether this match has already been uploaded.
      final processedSnapshot =
          await transaction.get(processedMatchRef);

      if (processedSnapshot.exists) {
        return;
      }

      final playerSnapshot =
          await transaction.get(playerRef);

      if (!playerSnapshot.exists) {
        throw StateError(
          'Player profile does not exist in Firestore.',
        );
      }

      final data = playerSnapshot.data() ?? {};

      final totalScore =
          (data['totalScore'] as num?)?.toInt() ?? 0;

      final weeklyScore =
          (data['weeklyScore'] as num?)?.toInt() ?? 0;

      final totalMatches =
          (data['totalMatches'] as num?)?.toInt() ?? 0;

      final oldCorrectAnswers =
          (data['correctAnswers'] as num?)?.toInt() ?? 0;

      final oldTotalAnswers =
          (data['totalAnswers'] as num?)?.toInt() ?? 0;

      final previousWeekKey =
          data['weeklyScoreWeek'] as String?;

      final currentWeeklyScore =
          previousWeekKey == weekKey ? weeklyScore : 0;

      // Update player statistics.
      transaction.update(playerRef, {
        'totalScore': totalScore + score,
        'weeklyScore': currentWeeklyScore + score,
        'weeklyScoreWeek': weekKey,
        'totalMatches': totalMatches + 1,
        'correctAnswers':
            oldCorrectAnswers + correctAnswers,
        'totalAnswers': oldTotalAnswers + totalAnswers,
      });

      // Record this match so it cannot be counted twice.
      transaction.set(processedMatchRef, {
        'matchId': matchId,
        'score': score,
        'processedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
