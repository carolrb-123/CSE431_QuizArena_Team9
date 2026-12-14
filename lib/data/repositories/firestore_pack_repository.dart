import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/pack.dart';
import 'pack_repository.dart';

class FirestorePackRepository implements PackRepository {
  final FirebaseFirestore _firestore;

  FirestorePackRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<String> createPack(Pack pack) async {
    try {
      final docRef = _firestore.collection('packs').doc(pack.id);
      await docRef.set(pack.toMap());
      return pack.id;
    } catch (e) {
      print('Error creating pack: $e');
      rethrow;
    }
  }

  @override
  Future<Pack?> getPack(String packId) async {
    try {
      final doc = await _firestore.collection('packs').doc(packId).get();
      if (doc.exists && doc.data() != null) {
        return Pack.fromMap(doc.data()!);
      }
    } catch (e) {
      print('Error fetching pack: $e');
    }
    return null;
  }

  @override
  Future<List<Pack>> getSharedPacks() async {
    try {
      final querySnapshot = await _firestore
          .collection('packs')
          .where('syncStatus', isEqualTo: 'synced')
          .get();

      return querySnapshot.docs
          .map((doc) => Pack.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error fetching shared packs: $e');
      return [];
    }
  }
}