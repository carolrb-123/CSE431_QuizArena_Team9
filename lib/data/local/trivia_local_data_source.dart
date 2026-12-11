import 'package:sqflite_common/sqlite_api.dart';

import '../../models/game_models.dart';
import '../../models/trivia_category.dart';
import '../../models/trivia_question.dart';

/// Tables used (owned by Person 4's database_schema.dart):
/// api_cache, categories, cached_questions, player_question_usage.
abstract class TriviaLocalDataSource {
  Future<void> saveCategories(List<TriviaCategory> categories);
  Future<List<TriviaCategory>> getCategories();
  Future<void> putCache(String key, String body);
  Future<String?> getCache(String key);

  /// Only questions with a categoryId are stored (NOT NULL column).
  /// Categories must be saved first (foreign key).
  Future<void> saveQuestions(List<TriviaQuestion> questions);

  /// Offline selection with per-player category cycles: never returns a
  /// question already used in the player's current cycle for that category.
  /// When the cycle is exhausted a new cycle starts. Usage is recorded only
  /// if `count` questions could be supplied; otherwise returns what exists
  /// (fewer than count) and records nothing.
  Future<List<TriviaQuestion>> pickAndMarkUsed({
    required String playerId,
    required int categoryId,
    GameDifficulty? difficulty,
    required int count,
  });

  /// Records questions served online so they count as used offline later.
  Future<void> recordUsage({
    required String playerId,
    required List<TriviaQuestion> questions,
  });
}

/// Works with sqflite or sqflite_sqlcipher: pass Person 4's database getter.
class SqliteTriviaLocalDataSource implements TriviaLocalDataSource {
  SqliteTriviaLocalDataSource(this._openDb);

  final Future<Database> Function() _openDb;

  String _now() => DateTime.now().toUtc().toIso8601String();

  @override
  Future<void> saveCategories(List<TriviaCategory> categories) async {
    final db = await _openDb();
    final batch = db.batch();
    for (final c in categories) {
      // Not REPLACE: that deletes the row and breaks cached_questions FK.
      batch.insert('categories', {'category_id': c.id, 'name': c.name},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      batch.update('categories', {'name': c.name},
          where: 'category_id = ?', whereArgs: [c.id]);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<TriviaCategory>> getCategories() async {
    final db = await _openDb();
    final rows = await db.query('categories', orderBy: 'name ASC');
    return rows
        .map((r) => TriviaCategory(id: r['category_id'] as int, name: r['name'] as String))
        .toList();
  }

  @override
  Future<void> putCache(String key, String body) async {
    final db = await _openDb();
    await db.insert(
      'api_cache',
      {'cache_key': key, 'response_json': body, 'fetched_at': _now()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<String?> getCache(String key) async {
    final db = await _openDb();
    final rows = await db.query('api_cache', where: 'cache_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['response_json'] as String;
  }

  @override
  Future<void> saveQuestions(List<TriviaQuestion> questions) async {
    final db = await _openDb();
    final batch = db.batch();
    for (final q in questions.where((q) => q.categoryId != null)) {
      batch.insert('cached_questions', q.toRow(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<int> _currentCycle(DatabaseExecutor db, String playerId, int categoryId) async {
    final rows = await db.rawQuery(
      'SELECT MAX(u.cycle_number) AS c FROM player_question_usage u '
      'JOIN cached_questions q ON q.question_id = u.question_id '
      'WHERE u.player_id = ? AND q.category_id = ?',
      [playerId, categoryId],
    );
    return (rows.first['c'] as int?) ?? 1;
  }

  Future<List<TriviaQuestion>> _unused(
    DatabaseExecutor db, {
    required String playerId,
    required int categoryId,
    required int cycle,
    GameDifficulty? difficulty,
    required Set<String> exclude,
    required int limit,
  }) async {
    if (limit <= 0) return [];
    final sql = StringBuffer(
        'SELECT q.* FROM cached_questions q WHERE q.category_id = ? ');
    final args = <Object?>[categoryId];
    if (difficulty != null) {
      sql.write('AND q.difficulty = ? ');
      args.add(difficulty.name);
    }
    sql.write('AND q.question_id NOT IN (SELECT question_id FROM player_question_usage '
        'WHERE player_id = ? AND cycle_number = ?) ');
    args.addAll([playerId, cycle]);
    if (exclude.isNotEmpty) {
      sql.write('AND q.question_id NOT IN (${List.filled(exclude.length, '?').join(',')}) ');
      args.addAll(exclude);
    }
    sql.write('ORDER BY RANDOM() LIMIT ?');
    args.add(limit);
    final rows = await db.rawQuery(sql.toString(), args);
    return rows.map(TriviaQuestion.fromRow).toList();
  }

  @override
  Future<List<TriviaQuestion>> pickAndMarkUsed({
    required String playerId,
    required int categoryId,
    GameDifficulty? difficulty,
    required int count,
  }) async {
    final db = await _openDb();
    return db.transaction((txn) async {
      var cycle = await _currentCycle(txn, playerId, categoryId);
      final picked = <TriviaQuestion>[];
      final cycleOf = <String, int>{};

      Future<void> fill(GameDifficulty? diff) async {
        final more = await _unused(txn,
            playerId: playerId,
            categoryId: categoryId,
            cycle: cycle,
            difficulty: diff,
            exclude: picked.map((q) => q.id).toSet(),
            limit: count - picked.length);
        for (final q in more) {
          picked.add(q);
          cycleOf[q.id] = cycle;
        }
      }

      await fill(difficulty); // preferred difficulty first
      if (difficulty != null) await fill(null); // then any difficulty
      if (picked.length < count) {
        cycle++; // every cached question of the category was used: new cycle
        await fill(difficulty);
        if (difficulty != null) await fill(null);
      }

      if (picked.length < count) return picked; // not enough: record nothing

      final now = _now();
      for (final q in picked) {
        await txn.insert(
          'player_question_usage',
          {
            'player_id': playerId,
            'question_id': q.id,
            'cycle_number': cycleOf[q.id],
            'used_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      return picked;
    });
  }

  @override
  Future<void> recordUsage({
    required String playerId,
    required List<TriviaQuestion> questions,
  }) async {
    final db = await _openDb();
    await db.transaction((txn) async {
      final cycles = <int, int>{};
      for (final q in questions.where((q) => q.categoryId != null)) {
        final cat = q.categoryId!;
        final cycle = cycles[cat] ??= await _currentCycle(txn, playerId, cat);
        await txn.insert(
          'player_question_usage',
          {
            'player_id': playerId,
            'question_id': q.id,
            'cycle_number': cycle,
            'used_at': _now(),
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }
}
