
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/pack.dart';
import 'pack_repository.dart';

class FirestorePackRepository implements PackRepository {
  final FirebaseFirestore _firestore;

  FirestorePackRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<String> createPack(Pack pack) async {
    try {
      // Let Firestore generate a unique document ID.
      final docRef = _firestore.collection('packs').doc();

      // Store the generated ID inside the pack as well.
      final newPack = Pack(
        id: docRef.id,
        creatorId: pack.creatorId,
        title: pack.title,
        description: pack.description,
        questions: pack.questions,
        syncStatus: 'synced',
        playCount: pack.playCount,
        updatedAt: DateTime.now(),
      );

      await docRef.set(newPack.toMap());

      debugPrint('Pack created successfully: ${docRef.id}');

      return docRef.id;
    } catch (e, stackTrace) {
      debugPrint('Error creating pack: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  @override
  Future<Pack?> getPack(String packId) async {
    if (packId.trim().isEmpty) {
      debugPrint('Cannot fetch pack: empty pack ID.');
      return null;
    }

    try {
      final doc = await _firestore
          .collection('packs')
          .doc(packId)
          .get();

      if (doc.exists && doc.data() != null) {
        return Pack.fromMap({
          ...doc.data()!,
          'id': doc.id,
        });
      }

      return null;
    } catch (e, stackTrace) {
      debugPrint('Error fetching pack: $e');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  @override
  Future<List<Pack>> getSharedPacks() async {
    try {
      final querySnapshot = await _firestore
          .collection('packs')
          .where('syncStatus', isEqualTo: 'synced')
          .get();

      return querySnapshot.docs.map((doc) {
        return Pack.fromMap({
          ...doc.data(),
          'id': doc.id,
        });
      }).toList();
    } catch (e, stackTrace) {
      debugPrint('Error fetching shared packs: $e');
      debugPrintStack(stackTrace: stackTrace);
      return [];
    }
  }
  @override
  Future<void> updatePack(Pack pack) async {
    try {
      final docRef = _firestore.collection('packs').doc(pack.id);

      final updatedPack = Pack(
        id: pack.id,
        creatorId: pack.creatorId,
        title: pack.title,
        description: pack.description,
        questions: pack.questions,
        syncStatus: 'synced',
        playCount: pack.playCount,
        updatedAt: DateTime.now(),
      );

      await docRef.update(updatedPack.toMap());
      debugPrint('Pack updated successfully: ${docRef.id}');
    } catch (e, stackTrace) {
      debugPrint('Error updating pack: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }
}
