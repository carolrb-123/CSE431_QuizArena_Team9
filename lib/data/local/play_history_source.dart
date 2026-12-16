import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/streak_calculator.dart';

/// Where "which days did this player finish a match" comes from.
///
/// Person 4 can replace [PrefsPlayHistorySource] with a SQLite version:
///   getPlayDays:        SELECT DISTINCT date(played_at) FROM matches WHERE player_id = ?
///   hasCompletedDaily:  matches row with mode = 'daily' and today's date
///   recordMatch:        no-op if the match is already saved by the game flow
abstract class PlayHistorySource {
  Future<Set<DateTime>> getPlayDays(String playerId);
  Future<bool> hasCompletedDaily(String playerId, DateTime day);
  Future<void> recordMatch(
    String playerId, {
    required DateTime when,
    bool isDaily = false,
  });
}

/// Stores finished-match days in SharedPreferences (one string per day).
class PrefsPlayHistorySource implements PlayHistorySource {
  PrefsPlayHistorySource(this._prefs);

  final SharedPreferences _prefs;

  String _playKey(String id) => 'play_days_$id';
  String _dailyKey(String id) => 'daily_done_$id';

  static String _format(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime? _parse(String s) {
    final d = DateTime.tryParse(s);
    return d == null ? null : StreakCalculator.dateOnly(d);
  }

  @override
  Future<Set<DateTime>> getPlayDays(String playerId) async =>
      (_prefs.getStringList(_playKey(playerId)) ?? const <String>[])
          .map(_parse)
          .whereType<DateTime>()
          .toSet();

  @override
  Future<bool> hasCompletedDaily(String playerId, DateTime day) async =>
      (_prefs.getStringList(_dailyKey(playerId)) ?? const <String>[])
          .contains(_format(day));

  @override
  Future<void> recordMatch(
    String playerId, {
    required DateTime when,
    bool isDaily = false,
  }) async {
    final key = _format(when);
    await _add(_playKey(playerId), key);
    if (isDaily) await _add(_dailyKey(playerId), key);
  }

  Future<void> _add(String storageKey, String value) async {
    final list = [...?_prefs.getStringList(storageKey)];
    if (!list.contains(value)) {
      list.add(value);
      await _prefs.setStringList(storageKey, list);
    }
  }
}
