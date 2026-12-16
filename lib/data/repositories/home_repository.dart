import '../../core/utils/daily_challenge_picker.dart';
import '../../core/utils/streak_calculator.dart';
import '../../models/home_data.dart';
import '../local/play_history_source.dart';

abstract class HomeRepository {
  Future<HomeData> load(String playerId);

  /// Call when a match finishes (see HomeViewModel.onMatchFinished).
  Future<void> recordMatch(String playerId, {bool isDaily = false});
}

class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(
    this._history, {
    DateTime Function()? clock,
    this.dailyQuestionCount = 10,
    this.dailyBonusPoints = 50,
  }) : _clock = clock ?? DateTime.now;

  final PlayHistorySource _history;
  final DateTime Function() _clock;
  final int dailyQuestionCount;
  final int dailyBonusPoints;

  @override
  Future<HomeData> load(String playerId) async {
    final now = _clock();
    final days = await _history.getPlayDays(playerId);
    final streak = StreakCalculator.compute(days, now);
    final pick = DailyChallengePicker.forDay(now);
    final done = await _history.hasCompletedDaily(playerId, now);

    return HomeData(
      category: pick.name,
      categoryId: pick.id,
      questionCount: dailyQuestionCount,
      bonusPoints: dailyBonusPoints,
      currentStreak: streak.current,
      bestStreak: streak.best,
      last7Days: streak.last7Days,
      completedToday: done,
    );
  }

  @override
  Future<void> recordMatch(String playerId, {bool isDaily = false}) =>
      _history.recordMatch(playerId, when: _clock(), isDaily: isDaily);
}
