import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/pack.dart';
import '../local/pack_local_data_source.dart';
import 'pack_repository.dart';
import 'cloud_access.dart';

class FirestorePackRepository implements PackRepository {
  final FirebaseFirestore _firestore;

  final CloudAccess _access;

  final PackLocalDataSource _local;

  FirestorePackRepository(
    this._access, {
    required PackLocalDataSource local,
    FirebaseFirestore? firestore,
  }) : _local = local,
       _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<String> createPack(Pack pack) async {
    _access.requireAccount(ownerId: pack.creatorId);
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
      try {
        await _local.saveShared([newPack]);
      } catch (error) {
        // Firestore already committed. Retry caching on the next list refresh.
        debugPrint('Pack published but not yet cached: $error');
      }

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

    final cached = await _local.readShared(packId: packId);
    if (cached.isNotEmpty) return cached.single;

    try {
      final doc = await _firestore
          .collection('packs')
          .doc(packId)
          .get(const GetOptions(source: Source.server));

      if (doc.exists && doc.data() != null) {
        if (doc.data()!['syncStatus'] != 'synced') return null;
        final pack = Pack.fromMap({...doc.data()!, 'id': doc.id});
        await _local.saveShared([pack]);
        return pack;
      }

      return null;
    } catch (e, stackTrace) {
      debugPrint('Error fetching pack: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  @override
  Future<List<Pack>> getSharedPacks() async {
    try {
      // Only a complete server response can tell us a pack was unpublished.
      final querySnapshot = await _firestore
          .collection('packs')
          .where('syncStatus', isEqualTo: 'synced')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 6));

      final packs = querySnapshot.docs.map((doc) {
        return Pack.fromMap({...doc.data(), 'id': doc.id});
      }).toList();
      await _local.saveShared(packs, fullSnapshot: true);
      return packs;
    } on TimeoutException {
      return _local.readShared();
    } on FirebaseException catch (e) {
      if (e.code != 'unavailable' && e.code != 'deadline-exceeded') rethrow;
      return _local.readShared();
    }
  }

  @override
  Future<void> updatePack(Pack pack) async {
    final uid = _access.requireAccount(ownerId: pack.creatorId);
    final ref = _firestore.collection('packs').doc(pack.id);
    final updated = await _firestore.runTransaction<Pack>((txn) async {
      final snapshot = await txn.get(ref);
      final data = snapshot.data();
      if (data == null ||
          data['creatorId'] != uid ||
          data['syncStatus'] != 'synced') {
        throw StateError('This pack is no longer available for editing.');
      }
      final previous = Pack.fromMap(data);
      if (previous.updatedAt != null &&
          pack.updatedAt?.isAtSameMomentAs(previous.updatedAt!) != true) {
        throw StateError(
          'This pack changed elsewhere. Reopen it before editing.',
        );
      }
      final changes = {
        'title': pack.title,
        'description': pack.description,
        'questions': pack.questions.map((q) => q.toMap()).toList(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      };
      txn.update(ref, changes);
      return Pack.fromMap({...data, ...changes, 'id': ref.id});
    });
    try {
      await _local.saveShared([updated]);
    } catch (error) {
      debugPrint('Pack updated remotely. Refresh the offline copy: $error');
    }
  }
}
