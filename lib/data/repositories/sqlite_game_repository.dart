
import 'dart:convert';
import 'dart:math';

import '../../models/game_models.dart';
import '../../models/pack.dart';
import '../local/database_helper.dart';
import 'game_repository.dart';
import 'pack_repository.dart';
import 'score_sync_repository.dart';
import 'trivia_repository.dart';
import 'package:flutter/foundation.dart';

class SqliteGameRepository implements GameRepository {
  SqliteGameRepository({
    required DatabaseHelper databaseHelper,
    required TriviaRepository triviaRepository,
    required PackRepository packRepository,
    required ScoreSyncRepository scoreSyncRepository,
  })  : _databaseHelper = databaseHelper,
        _triviaRepository = triviaRepository,
        _packRepository = packRepository,
        _scoreSyncRepository = scoreSyncRepository;

  final DatabaseHelper _databaseHelper;
  final TriviaRepository _triviaRepository;
  final PackRepository _packRepository;
  final ScoreSyncRepository _scoreSyncRepository;

  String _newId(String prefix) {
    final random = Random.secure();

    final suffix = List.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();

    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$suffix';
  }

  String _difficultyToDb(GameDifficulty difficulty) {
    return difficulty.name;
  }

  GameDifficulty _difficultyFromString(String? value) {
    return GameDifficulty.values.firstWhere(
      (difficulty) => difficulty.name == value,
      orElse: () => GameDifficulty.medium,
    );
  }

  @override
  Future<List<GameCategory>> getCategories() async {
    final db = _databaseHelper.database;

    final rows = await db.query(
      'categories',
      columns: ['category_id', 'name'],
      orderBy: 'name COLLATE NOCASE',
    );

    if (rows.isNotEmpty) {
      return rows.map((row) {
        return GameCategory(
          categoryId: row['category_id'] as int,
          name: row['name'] as String,
        );
      }).toList();
    }

    return _triviaRepository.getCategories();
  }

  @override
  Future<List<GameQuestion>> getQuestions({
    required int categoryId,
    required GameDifficulty difficulty,
    required int count,
  }) {
    return _triviaRepository.getQuestions(
      categoryId: categoryId,
      difficulty: difficulty,
      count: count,
    );
  }

  @override
  Future<List<GameQuestion>> getPackQuestions(
    String packId,
  ) async {
    final db = _databaseHelper.database;

    final localRows = await db.query(
      'pack_questions',
      where: 'pack_id = ?',
      whereArgs: [packId],
      orderBy: 'position ASC',
    );

    if (localRows.isNotEmpty) {
      return localRows.map((row) {
        final options =
            (jsonDecode(row['options_json'] as String) as List)
                .map((option) => option.toString())
                .toList();

        return GameQuestion(
          sourceQuestionId: row['pack_question_id'] as String,
          categoryId: null,
          questionText: row['question_text'] as String,
          options: options,
          correctAnswer: row['correct_answer'] as String,
          difficulty: GameDifficulty.medium,
        );
      }).toList();
    }

    final Pack? pack = await _packRepository.getPack(packId);

    if (pack == null) {
      throw StateError(
        'Question pack "$packId" could not be found.',
      );
    }

    return pack.questions.map((question) {
      return GameQuestion(
        sourceQuestionId: question.id,
        categoryId: null,
        questionText: question.text,
        options: List<String>.from(question.options),
        correctAnswer: question.correctAnswer,
        difficulty: _difficultyFromString(question.difficulty),
      );
    }).toList();
  }

  @override
  Future<String> saveMatch(
    GameMatch match,
    List<GamePlayer> players,
  ) async {
    if (players.isEmpty) {
      throw ArgumentError(
        'A match must have at least one player.',
      );
    }

    final db = _databaseHelper.database;
    final matchId = match.matchId ?? _newId('match');

    final creatorId = match.createdByPlayerId;

    if (creatorId == null || creatorId.isEmpty) {
      throw StateError(
        'Missing local match creator. '
        'The authenticated or guest player ID must be supplied.',
      );
    }

    await db.transaction((txn) async {
      await txn.insert('matches', {
        'match_id': matchId,
        'created_by_player_id': creatorId,
        'category_id': match.categoryId,
        'pack_id': match.packId,
        'challenge_id': match.challengeId,
        'mode': match.packId != null
            ? 'custom_pack'
            : match.mode == GameMode.passAndPlay
                ? 'pass_and_play'
                : 'solo',
        'difficulty': _difficultyToDb(match.difficulty),
        'status': match.status == GameStatus.finished
            ? 'completed'
            : 'playing',
        'started_at': (match.startedAt ?? DateTime.now())
            .toUtc()
            .toIso8601String(),
        'completed_at': match.completedAt
            ?.toUtc()
            .toIso8601String(),
      });

      for (final player in players) {
        await txn.insert('match_players', {
          'match_player_id': _newId('match_player'),
          'match_id': matchId,
          'player_id': player.playerId,
          'display_name': player.displayName.trim(),
          'turn_order': player.turnOrder,
          'score': player.score,
          'correct_count': player.correctCount,
        });
      }
    });

    return matchId;
  }

  @override
  Future<void> saveAnswers(
    String matchId,
    List<MatchAnswer> answers,
  ) async {
    final db = _databaseHelper.database;

    await db.transaction((txn) async {
      final playerRows = await txn.query(
        'match_players',
        columns: ['match_player_id', 'turn_order'],
        where: 'match_id = ?',
        whereArgs: [matchId],
      );

      final playerIdsByTurn = <int, String>{
        for (final row in playerRows)
          row['turn_order'] as int:
              row['match_player_id'] as String,
      };

      for (final answer in answers) {
        final matchPlayerId =
            playerIdsByTurn[answer.playerTurnOrder];

        if (matchPlayerId == null) {
          throw StateError(
            'No match player found for turn order '
            '${answer.playerTurnOrder} in match $matchId.',
          );
        }

        final outcome = answer.outcome == 'timeout'
            ? 'timed_out'
            : answer.outcome;

        await txn.insert('match_answers', {
          'match_answer_id': _newId('answer'),
          'match_player_id': matchPlayerId,
          'question_position': answer.questionPosition,
          'source_question_id': answer.sourceQuestionId,
          'question_text': answer.questionText,
          'options_json': jsonEncode(answer.options),
          'correct_answer': answer.correctAnswer,
          'chosen_answer': answer.chosenAnswer,
          'outcome': outcome,
          'is_correct': answer.isCorrect ? 1 : 0,
          'time_taken_ms': answer.timeTakenMs,
          'points_awarded': answer.pointsAwarded,
        });
      }

      // Queue scores only for completed, single-player account games.
      final matchRows = await txn.rawQuery(
        '''
        SELECT
          m.mode,
          m.status,
          mp.match_player_id,
          mp.score,
          p.firebase_uid
        FROM matches m
        JOIN match_players mp
          ON mp.match_id = m.match_id
        LEFT JOIN players p
          ON p.player_id = mp.player_id
        WHERE m.match_id = ?
        ''',
        [matchId],
      );

      if (matchRows.length != 1) {
        return;
      }

      final row = matchRows.first;

      final mode = row['mode'] as String?;
      final status = row['status'] as String?;
      final firebaseUid = row['firebase_uid'] as String?;

      if (status != 'completed' ||
          firebaseUid == null ||
          firebaseUid.isEmpty ||
          (mode != 'solo' && mode != 'custom_pack')) {
        return;
      }

      final matchPlayerId =
          row['match_player_id'] as String;

      final existing = await txn.query(
        'pending_scores',
        columns: ['upload_id'],
        where: 'match_player_id = ?',
        whereArgs: [matchPlayerId],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return;
      }

      final answerStats = await txn.rawQuery(
        '''
        SELECT
          COUNT(*) AS total_answers,
          COALESCE(SUM(is_correct), 0) AS correct_answers
        FROM match_answers
        WHERE match_player_id = ?
        ''',
        [matchPlayerId],
      );

      final stats = answerStats.first;

      final payload = {
        'firebaseUid': firebaseUid,
        'matchId': matchId,
        'score': row['score'],
        'correctAnswers': stats['correct_answers'],
        'totalAnswers': stats['total_answers'],
      };

      await txn.insert('pending_scores', {
        'upload_id': matchId,
        'match_player_id': matchPlayerId,
        'payload_json': jsonEncode(payload),
        'queued_at': DateTime.now()
            .toUtc()
            .toIso8601String(),
        'retry_count': 0,
        'next_retry_at': null,
        'last_error': null,
      });
    });
  }

  @override
  Future<void> syncPendingScores() async {
    final db = _databaseHelper.database;

    final now = DateTime.now().toUtc().toIso8601String();

    final pending = await db.query(
      'pending_scores',
      where: 'next_retry_at IS NULL OR next_retry_at <= ?',
      whereArgs: [now],
      orderBy: 'queued_at ASC',
    );

    for (final item in pending) {
      final uploadId = item['upload_id'] as String;

      final payload = jsonDecode(
        item['payload_json'] as String,
      ) as Map<String, dynamic>;

      try {
        await _scoreSyncRepository.uploadMatchScore(
          firebaseUid: payload['firebaseUid'] as String,
          matchId: payload['matchId'] as String,
          score: (payload['score'] as num).toInt(),
          correctAnswers:
              (payload['correctAnswers'] as num).toInt(),
          totalAnswers:
              (payload['totalAnswers'] as num).toInt(),
        );

        await db.delete(
          'pending_scores',
          where: 'upload_id = ?',
          whereArgs: [uploadId],
        );

        debugPrint('Score uploaded successfully: $uploadId');
      } catch (error) {
        final retryCount =
            (item['retry_count'] as int) + 1;

        final delayMinutes =
            (1 << (retryCount - 1)).clamp(1, 60);

        final nextRetry = DateTime.now()
            .toUtc()
            .add(Duration(minutes: delayMinutes))
            .toIso8601String();

        await db.update(
          'pending_scores',
          {
            'retry_count': retryCount,
            'next_retry_at': nextRetry,
            'last_error': error.toString(),
          },
          where: 'upload_id = ?',
          whereArgs: [uploadId],
        );

        debugPrint(
          'Score upload failed. Retry $retryCount scheduled: $error',
        );
      }
    }
  }
}
