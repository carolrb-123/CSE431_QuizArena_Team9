
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/player.dart';
import 'profile_repository.dart';
import 'cloud_access.dart';

class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _firestore;
  final CloudAccess _access;

  FirestoreProfileRepository(
    this._access, {
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  // Online presence
  Future<void> setPresence(
    String uid,
    String username,
    bool online,
  ) async {
    _access.requireAccount(ownerId: uid);

    await _firestore.collection('online_players').doc(uid).set({
      'id': uid,
      'username': username,
      'isOnline': online,
      'isAvailable': online,
    }, SetOptions(merge: true));
  }

  // Create a profile only if it does not already exist.
  // Preserves existing registration/profile data.
  Future<void> createProfileIfMissing(Player player) async {
    _access.requireAccount(ownerId: player.id);

    final ref = _firestore.collection('players').doc(player.id);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        transaction.set(ref, player.toMap());
      }
    });
  }

  // Monday-based UTC week key.
  String _currentWeekKey() {
    final now = DateTime.now().toUtc();

    final monday = DateTime.utc(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));

    final month = monday.month.toString().padLeft(2, '0');
    final day = monday.day.toString().padLeft(2, '0');

    return '${monday.year}-$month-$day';
  }

  @override
  Future<Player?> getProfile(String userId) async {
    _access.requireAccount(ownerId: userId);

    try {
      final doc = await _firestore
          .collection('players')
          .doc(userId)
          .get();

      if (doc.exists && doc.data() != null) {
        return Player.fromMap({
          ...doc.data()!,
          'id': doc.id,
        });
      }
    } catch (e) {
      print('Error fetching profile: $e');
    }

    return null;
  }

  @override
  Future<void> updateProfile(Player player) async {
    _access.requireAccount(ownerId: player.id);

    try {
      await _firestore
          .collection('players')
          .doc(player.id)
          .set(
            player.toMap(),
            SetOptions(merge: true),
          );
    } catch (e) {
      print('Error updating profile: $e');
    }
  }

  // Global leaderboard: lifetime score.
  @override
  Future<List<Player>> getGlobalLeaderboard({
    int limit = 10,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('players')
          .orderBy('totalScore', descending: true)
          .orderBy('displayName')
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        return Player.fromMap({
          ...doc.data(),
          'id': doc.id,
        });
      }).toList();
    } catch (e) {
      print('Error fetching global leaderboard: $e');
      rethrow;
    }
  }

  // Weekly leaderboard: only players with scores in the current week.
  @override
  Future<List<Player>> getWeeklyLeaderboard({
    int limit = 10,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('players')
          .where(
            'weeklyScoreWeek',
            isEqualTo: _currentWeekKey(),
          )
          .orderBy('weeklyScore', descending: true)
          .orderBy('displayName')
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        return Player.fromMap({
          ...doc.data(),
          'id': doc.id,
        });
      }).toList();
    } catch (e) {
      print('Error fetching weekly leaderboard: $e');
      rethrow;
    }
  }
}
