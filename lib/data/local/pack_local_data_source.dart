import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../models/pack.dart';
import '../../models/question.dart';

class PackLocalDataSource {
  PackLocalDataSource(this._db);

  final Database _db;

  Future<void> saveShared(List<Pack> packs, {bool fullSnapshot = false}) {
    return _db.transaction((txn) async {
      final owners = <String, String>{};
      final now = DateTime.now().toUtc().toIso8601String();
      if (fullSnapshot) {
        // Keep historical match references intact when a pack is unpublished.
        final ids = packs.map((p) => p.id).toSet();
        final previous = await txn.query(
          'question_packs',
          columns: ['pack_id'],
          where: "sync_status = 'synced'",
        );
        for (final row in previous) {
          if (!ids.contains(row['pack_id'])) {
            await txn.update(
              'question_packs',
              {'sync_status': 'unshared'},
              where: 'pack_id = ?',
              whereArgs: [row['pack_id']],
            );
          }
        }
      }
      for (final pack in packs) {
        if (pack.id.isEmpty ||
            pack.creatorId.isEmpty ||
            pack.syncStatus != 'synced') {
          throw const FormatException('Invalid shared pack identity');
        }
        final uid = pack.creatorId;
        final owner = owners[uid] ??= await _resolveOwner(txn, uid, now);
        final values = {
          'owner_player_id': owner,
          'title': pack.title,
          'description': pack.description,
          'cloud_id': pack.id,
          'updated_at': pack.updatedAt?.toUtc().toIso8601String() ?? now,
          'sync_status': 'synced',
        };
        // REPLACE would delete the parent row referenced by matches.
        final updated = await txn.update(
          'question_packs',
          values,
          where: 'pack_id = ?',
          whereArgs: [pack.id],
        );
        if (updated == 0) {
          await txn.insert('question_packs', {'pack_id': pack.id, ...values});
        }
        final batch = txn.batch();
        batch.delete(
          'pack_questions',
          where: 'pack_id = ?',
          whereArgs: [pack.id],
        );
        for (final entry in pack.questions.asMap().entries) {
          final q = entry.value;
          final position = entry.key + 1;
          batch.insert('pack_questions', {
            'pack_question_id': '${pack.id}:$position',
            'pack_id': pack.id,
            'question_text': q.text,
            'options_json': jsonEncode(q.options),
            'correct_answer': q.correctAnswer,
            'position': position,
          });
        }
        // Preserve the cloud-only attributes without changing the ERD.
        batch.insert('api_cache', {
          'cache_key': 'pack-meta:${pack.id}',
          'response_json': jsonEncode({
            'playCount': pack.playCount,
            'questions': [
              for (final q in pack.questions)
                {
                  'id': q.id,
                  'category': q.category,
                  'difficulty': q.difficulty,
                },
            ],
          }),
          'fetched_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        await batch.commit(noResult: true);
      }
    });
  }

  Future<String> _resolveOwner(Transaction txn, String uid, String now) async {
    final rows = await txn.query(
      'players',
      columns: ['player_id'],
      where: 'firebase_uid = ?',
      whereArgs: [uid],
    );
    if (rows.isNotEmpty) return rows.first['player_id'] as String;
    // This is only a foreign-key target, never an authenticated session.
    final localId = 'pack-owner:$uid';
    await txn.insert('players', {
      'player_id': localId,
      'firebase_uid': uid,
      'nickname': 'Player',
      'created_at': now,
    });
    return localId;
  }

  Future<List<Pack>> readShared({String? packId}) async {
    final rows = await _db.rawQuery(
      '''
      SELECT p.*, owner.firebase_uid,
             CASE WHEN q.position = 1 OR q.position IS NULL
                  THEN meta.response_json END AS response_json,
             q.pack_question_id, q.question_text, q.options_json, q.correct_answer
      FROM question_packs p
      JOIN players owner ON owner.player_id = p.owner_player_id
      LEFT JOIN api_cache meta ON meta.cache_key = 'pack-meta:' || p.pack_id
      LEFT JOIN pack_questions q ON q.pack_id = p.pack_id
      WHERE p.sync_status = 'synced' AND (? IS NULL OR p.pack_id = ?)
      ORDER BY p.pack_id, q.position
    ''',
      [packId, packId],
    );
    final packs = <Pack>[];
    List<dynamic> attributes = const [];
    for (final row in rows) {
      if (packs.isEmpty || packs.last.id != row['pack_id']) {
        final meta = jsonDecode(row['response_json'] as String? ?? '{}') as Map;
        attributes = meta['questions'] as List? ?? const [];
        packs.add(
          Pack(
            id: row['pack_id'] as String,
            cloudId: row['cloud_id'] as String?,
            creatorId: row['firebase_uid'] as String,
            title: row['title'] as String,
            description: row['description'] as String? ?? '',
            updatedAt: DateTime.tryParse(row['updated_at'] as String),
            syncStatus: 'synced',
            playCount: meta['playCount'] as int? ?? 0,
            questions: [],
          ),
        );
      }
      if (row['pack_question_id'] == null) continue;
      final questions = packs.last.questions;
      questions.add(
        Question.fromMap({
          'id': row['pack_question_id'],
          if (questions.length < attributes.length)
            ...Map<String, dynamic>.from(attributes[questions.length] as Map),
          'text': row['question_text'],
          'options': jsonDecode(row['options_json'] as String),
          'correctAnswer': row['correct_answer'],
        }),
      );
    }
    return packs;
  }
}
