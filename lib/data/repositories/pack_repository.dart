import '../../models/pack.dart';

abstract class PackRepository {
  Future<String> createPack(Pack pack);
  Future<Pack?> getPack(String packId);
  Future<List<Pack>> getSharedPacks();
}