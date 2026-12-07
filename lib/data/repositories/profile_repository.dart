import '../../models/player.dart';

abstract class ProfileRepository {
  Future<Player?> getProfile(String userId);
  Future<void> updateProfile(Player player);
  Future<List<Player>> getGlobalLeaderboard({int limit = 10});
  Future<List<Player>> getWeeklyLeaderboard({int limit = 10});
}