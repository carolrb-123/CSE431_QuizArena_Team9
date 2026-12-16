import '../../core/utils/daily_challenge_picker.dart';
import '../../core/utils/streak_calculator.dart';
import '../../models/home_data.dart';
import '../../models/game_models.dart';
import '../../core/errors/app_exceptions.dart';
import '../local/play_history_source.dart';

abstract class HomeRepository {
  Future<HomeData> load(String playerId);

  /// Call when a match finishes (see HomeViewModel.onMatchFinished).
  Future<void> recordMatch(String playerId, {bool isDaily = false});
}

class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(
    this._history, {
    this._cloudHistory,
    DateTime Function()? clock,
    required this.dailyCategory,
  }) : _clock = clock ?? DateTime.now;

  final PlayHistorySource _history;
  final PlayHistorySource? _cloudHistory;
  final DateTime Function() _clock;
  final Future<GameCategory> Function(DateTime) dailyCategory;

  @override
  Future<HomeData> load(String playerId) async {
    final now = _clock();
    final days = {...await _history.getPlayDays(playerId)};
    if (_cloudHistory != null) {
      days.addAll(await _cloudHistory.getPlayDays(playerId));
    }
    final streak = StreakCalculator.compute(days, now);
    GameCategory? pick;
    try {
      pick = await dailyCategory(now);
    } on AppException {
      // Keep streaks, local packs and other modes usable on a first offline launch.
    }
    final doneLocally = await _history.hasCompletedDaily(playerId, now);
    final doneInCloud =
        await _cloudHistory?.hasCompletedDaily(playerId, now) ?? false;

    return HomeData(
      category: pick,
      dayKey: DailyChallengePicker.dayKey(now),
      currentStreak: streak.current,
      bestStreak: streak.best,
      last7Days: streak.last7Days,
      completedToday: doneLocally || doneInCloud,
    );
  }

  @override
  Future<void> recordMatch(String playerId, {bool isDaily = false}) async {
    final when = _clock();
    await _history.recordMatch(playerId, when: when, isDaily: isDaily);
    await _cloudHistory?.recordMatch(playerId, when: when, isDaily: isDaily);
  }
}
