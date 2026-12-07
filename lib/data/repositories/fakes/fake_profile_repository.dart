import '../profile_repository.dart';
import '../../../models/player.dart';

class FakeProfileRepository implements ProfileRepository {
  final Map<String, Player> _profiles = {
    'user1': Player(
      id: 'user1',
      displayName: 'Alice (You)',
      totalScore: 2400,
      weeklyScore: 450,
      totalMatches: 20,
      correctAnswers: 160,
      totalAnswers: 200,
    ),
    'user2': Player(
      id: 'user2',
      displayName: 'Bob',
      totalScore: 1950,
      weeklyScore: 600,
      totalMatches: 15,
      correctAnswers: 120,
      totalAnswers: 150,
    ),
    'user3': Player(
      id: 'user3',
      displayName: 'Charlie',
      totalScore: 3100,
      weeklyScore: 200,
      totalMatches: 30,
      correctAnswers: 250,
      totalAnswers: 300,
    ),
  };

  @override
  Future<Player?> getProfile(String userId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _profiles[userId] ??
        Player(id: userId, displayName: 'Player_$userId');
  }

  @override
  Future<void> updateProfile(Player player) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _profiles[player.id] = player;
  }

  @override
  Future<List<Player>> getGlobalLeaderboard({int limit = 10}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    var list = _profiles.values.toList();
    list.sort((a, b) => b.totalScore.compareTo(a.totalScore));
    return list.take(limit).toList();
  }

  @override
  Future<List<Player>> getWeeklyLeaderboard({int limit = 10}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    var list = _profiles.values.toList();
    list.sort((a, b) => b.weeklyScore.compareTo(a.weeklyScore));
    return list.take(limit).toList();
  }
}