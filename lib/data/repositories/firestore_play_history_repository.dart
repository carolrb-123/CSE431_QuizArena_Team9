import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../core/utils/streak_calculator.dart';
import '../local/play_history_source.dart';
import 'cloud_access.dart';

class FirestorePlayHistoryRepository implements PlayHistorySource {
  final CloudAccess _access;

  FirestorePlayHistoryRepository(this._access, {FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static String _format(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  static DateTime? _parse(String value) {
    final day = DateTime.tryParse(value);
    return day == null ? null : StreakCalculator.dateOnly(day);
  }

  CollectionReference<Map<String, dynamic>>? _playDays(String playerId) {
    if (playerId == 'guest' || playerId != _access.currentUid()) return null;
    return _firestore
        .collection('players')
        .doc(playerId)
        .collection('home_play_days');
  }

  @override
  Future<Set<DateTime>> getPlayDays(String playerId) async {
    final collection = _playDays(playerId);
    if (collection == null) return {};

    try {
      final snapshot = await collection.get();
      return snapshot.docs
          .map((document) => _parse(document.id))
          .whereType<DateTime>()
          .toSet();
    } on FirebaseException catch (error) {
      debugPrint('Could not load cloud play history: ${error.message}');
      return {};
    }
  }

  @override
  Future<bool> hasCompletedDaily(String playerId, DateTime day) async {
    final document = _playDays(playerId)?.doc(_format(day));
    if (document == null) return false;

    try {
      final snapshot = await document.get();
      return snapshot.data()?['dailyCompleted'] == true;
    } on FirebaseException catch (error) {
      debugPrint('Could not load cloud daily completion: ${error.message}');
      return false;
    }
  }

  @override
  Future<void> recordMatch(
    String playerId, {
    required DateTime when,
    bool isDaily = false,
  }) async {
    final day = StreakCalculator.dateOnly(when);
    final document = _playDays(playerId)?.doc(_format(day));
    if (document != null) unawaited(_save(document, day, isDaily));
  }

  Future<void> _save(
    DocumentReference<Map<String, dynamic>> document,
    DateTime day,
    bool isDaily,
  ) async {
    try {
      final values = <String, dynamic>{'playedOn': _format(day)};
      if (isDaily) values['dailyCompleted'] = true;
      await document.set(values, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      debugPrint('Could not sync play history: ${error.message}');
    }
  }
}
