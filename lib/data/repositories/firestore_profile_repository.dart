import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/player.dart';
import 'profile_repository.dart';
import 'cloud_access.dart';

class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _firestore;

  final CloudAccess _access;

  FirestoreProfileRepository(this._access, {FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<void> setPresence(String uid, String username, bool online) async {
    _access.requireAccount(ownerId: uid);
    await _firestore.collection('online_players').doc(uid).set({
      'id': uid,
      'username': username,
      'isOnline': online,
      'isAvailable': online,
    }, SetOptions(merge: true));
  }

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

  @override
  Future<Player?> getProfile(String userId) async {
    _access.requireAccount(ownerId: userId);
    try {
      final doc = await _firestore.collection('players').doc(userId).get();
      if (doc.exists && doc.data() != null) {
        return Player.fromMap(doc.data()!);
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
          .set(player.toMap(), SetOptions(merge: true));
    } catch (e) {
      print('Error updating profile: $e');
    }
  }

  @override
  Future<List<Player>> getGlobalLeaderboard({int limit = 10}) async {
    try {
      final querySnapshot = await _firestore
          .collection('players')
          .orderBy('totalScore', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => Player.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error fetching global leaderboard: $e');
      rethrow;
    }
  }

  @override
  Future<List<Player>> getWeeklyLeaderboard({int limit = 10}) async {
    try {
      final querySnapshot = await _firestore
          .collection('players')
          .orderBy('weeklyScore', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => Player.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error fetching weekly leaderboard: $e');
      rethrow;
    }
  }
}
