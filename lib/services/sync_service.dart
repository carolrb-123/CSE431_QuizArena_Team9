import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite_common/sqlite_api.dart';

class SyncService extends ChangeNotifier {
  final Database _localDb;
  final FirebaseFirestore _firestore;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  SyncService(this._localDb, {FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Call this when a match finishes or when app comes back online
  Future<void> syncPendingScores() async {
    if (_isSyncing) return;

    _isSyncing = true;
    notifyListeners();

    try {
      // 1. Fetch pending scores that are ready for retry
      final String now = DateTime.now().toIso8601String();

      final pendingRows = await _localDb.query(
        'pending_scores',
        where: 'next_retry_at IS NULL OR next_retry_at <= ?',
        whereArgs: [now],
        orderBy: 'queued_at ASC',
      );

      if (pendingRows.isEmpty) {
        debugPrint('SyncService: No pending scores to sync.');
        return;
      }

      debugPrint('SyncService: Found ${pendingRows.length} pending scores. Attempting upload...');

      // 2. Iterate and upload to Firestore
      for (final row in pendingRows) {
        final uploadId = row['upload_id'] as String;
        final payloadJson = row['payload_json'] as String;
        final retryCount = (row['retry_count'] as int?) ?? 0;

        try {
          // Parse the payload back to a Map
          final Map<String, dynamic> data = jsonDecode(payloadJson);

          // Use idempotent uploadId as the document ID in Firestore to prevent duplicates
          // (assuming we are saving to a 'match_results' collection)
          await _firestore.collection('match_results').doc(uploadId).set(data);

          // 3. SUCCESS: Remove from SQLite queue
          await _localDb.delete(
            'pending_scores',
            where: 'upload_id = ?',
            whereArgs: [uploadId],
          );

          debugPrint('SyncService: Successfully uploaded $uploadId');

        } catch (e) {
          // 4. FAILURE: Update retry logic with exponential backoff
          final newRetryCount = retryCount + 1;

          // Backoff: 1min, 2min, 4min, 8min... up to 24 hours
          final delayMinutes = (1 << retryCount).clamp(1, 1440);
          final nextRetryAt = DateTime.now().add(Duration(minutes: delayMinutes)).toIso8601String();

          await _localDb.update(
            'pending_scores',
            {
              'retry_count': newRetryCount,
              'next_retry_at': nextRetryAt,
              'last_error': e.toString(),
            },
            where: 'upload_id = ?',
            whereArgs: [uploadId],
          );

          debugPrint('SyncService: Failed to upload $uploadId. Scheduled retry at $nextRetryAt. Error: $e');
        }
      }
    } catch (e) {
      debugPrint('SyncService: Fatal error during sync loop: $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Helper to push a new score into the local queue
  Future<void> queueScoreForUpload(String matchPlayerId, Map<String, dynamic> payload) async {
    final uploadId = 'up_${DateTime.now().millisecondsSinceEpoch}_$matchPlayerId';

    await _localDb.insert('pending_scores', {
      'upload_id': uploadId,
      'match_player_id': matchPlayerId,
      'payload_json': jsonEncode(payload),
      'queued_at': DateTime.now().toIso8601String(),
      'retry_count': 0,
      'next_retry_at': null,
    });

    // Automatically attempt sync right away
    syncPendingScores();
  }
}