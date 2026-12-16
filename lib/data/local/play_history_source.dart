import 'package:sqflite_common/sqlite_api.dart';

import '../../core/utils/streak_calculator.dart';

abstract class PlayHistorySource {
  Future<Set<DateTime>> getPlayDays(String playerId);
  Future<bool> hasCompletedDaily(String playerId, DateTime day);
  Future<void> recordMatch(
    String playerId, {
    required DateTime when,
    bool isDaily = false,
  });
}

/// Stores finished-match days in the local SQLite database.
class SqlitePlayHistorySource implements PlayHistorySource {
  SqlitePlayHistorySource(this._openDb);

  final Future<Database> Function() _openDb;

  static String _format(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  static DateTime? _parse(String value) {
    final day = DateTime.tryParse(value);
    return day == null ? null : StreakCalculator.dateOnly(day);
  }

  @override
  Future<Set<DateTime>> getPlayDays(String playerId) async {
    final db = await _openDb();
    final rows = await db.query(
      'home_play_days',
      columns: ['played_on'],
      where: 'player_id = ?',
      whereArgs: [playerId],
    );
    return rows
        .map((row) => _parse(row['played_on'] as String))
        .whereType<DateTime>()
        .toSet();
  }

  @override
  Future<bool> hasCompletedDaily(String playerId, DateTime day) async {
    final db = await _openDb();
    final rows = await db.query(
      'home_play_days',
      columns: ['daily_completed'],
      where: 'player_id = ? AND played_on = ?',
      whereArgs: [playerId, _format(day)],
      limit: 1,
    );
    return rows.isNotEmpty && rows.first['daily_completed'] == 1;
  }

  @override
  Future<void> recordMatch(
    String playerId, {
    required DateTime when,
    bool isDaily = false,
  }) async {
    final db = await _openDb();
    final day = StreakCalculator.dateOnly(when);
    await db.transaction((transaction) async {
      await transaction.insert('home_play_days', {
        'player_id': playerId,
        'played_on': _format(day),
        'daily_completed': isDaily ? 1 : 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      if (isDaily) {
        await transaction.update(
          'home_play_days',
          {'daily_completed': 1},
          where: 'player_id = ? AND played_on = ?',
          whereArgs: [playerId, _format(day)],
        );
      }
    });
  }
}
