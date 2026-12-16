
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';

import '../../models/game_models.dart';
import '../../models/pack.dart';
import '../local/database_helper.dart';
import 'game_repository.dart';
import 'pack_repository.dart';
import 'trivia_repository.dart';

class SqliteGameRepository implements GameRepository {
  SqliteGameRepository({
    required DatabaseHelper databaseHelper,
    required TriviaRepository triviaRepository,
    required PackRepository packRepository,
    FirebaseAuth? auth,
  })  : _databaseHelper = databaseHelper,
        _triviaRepository = triviaRepository,
        _packRepository = packRepository,
        _auth = auth ?? FirebaseAuth.instance;

  final DatabaseHelper _databaseHelper;
  final TriviaRepository _triviaRepository;
  final PackRepository _packRepository;
  final FirebaseAuth _auth;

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

    // TriviaRepository fetches from the API and caches the categories.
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
  Future<List<GameQuestion>> getPackQuestions(String packId) async {
    final db = _databaseHelper.database;

    // Prefer locally stored pack questions when available.
    final localRows = await db.query(
      'pack_questions',
      where: 'pack_id = ?',
      whereArgs: [packId],
      orderBy: 'position ASC',
    );

    if (localRows.isNotEmpty) {
      return localRows.map((row) {
        final options = (jsonDecode(row['options_json'] as String) as List)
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

    // Otherwise load the actual shared pack from Firestore.
    final Pack? pack = await _packRepository.getPack(packId);

    if (pack == null) {
      throw StateError('Question pack "$packId" could not be found.');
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

  Future<String> _resolveLocalPlayer({
    String? suppliedPlayerId,
    required String fallbackNickname,
  }) async {
    final db = _databaseHelper.database;

    final firebaseUser = _auth.currentUser;
    final firebaseUid = suppliedPlayerId ??
        (suppliedPlayerId == null ? firebaseUser?.uid : null);

    if (suppliedPlayerId != null) {
      final byLocalId = await db.query(
        'players',
        where: 'player_id = ?',
        whereArgs: [suppliedPlayerId],
        limit: 1,
      );

      if (byLocalId.isNotEmpty) {
        return suppliedPlayerId;
      }
    }

    if (firebaseUid != null) {
      final existing = await db.query(
        'players',
        where: 'firebase_uid = ?',
        whereArgs: [firebaseUid],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return existing.first['player_id'] as String;
      }
    }

    final localPlayerId = _newId('player');
    final nickname = firebaseUser?.displayName?.trim().isNotEmpty == true
        ? firebaseUser!.displayName!.trim()
        : fallbackNickname;

    await db.insert('players', {
      'player_id': localPlayerId,
      'firebase_uid': firebaseUid,
      'nickname': nickname,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });

    return localPlayerId;
  }

  @override
  Future<String> saveMatch(
    GameMatch match,
    List<GamePlayer> players,
  ) async {
    if (players.isEmpty) {
      throw ArgumentError('A match must have at least one player.');
    }

    final db = _databaseHelper.database;
    final matchId = match.matchId ?? _newId('match');

    final creatorId = await _resolveLocalPlayer(
      suppliedPlayerId: match.createdByPlayerId,
      fallbackNickname: 'Guest',
    );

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
            : match.status == GameStatus.setup
                ? 'playing'
                : 'playing',
        'started_at': (match.startedAt ?? DateTime.now())
            .toUtc()
            .toIso8601String(),
        'completed_at': match.completedAt?.toUtc().toIso8601String(),
      });

      for (final player in players) {
        String? localPlayerId;

        if (player.playerId != null) {
          final existing = await txn.query(
            'players',
            where: 'player_id = ? OR firebase_uid = ?',
            whereArgs: [player.playerId, player.playerId],
            limit: 1,
          );

          if (existing.isNotEmpty) {
            localPlayerId = existing.first['player_id'] as String;
          }
        }

        await txn.insert('match_players', {
          'match_player_id': _newId('match_player'),
          'match_id': matchId,
          'player_id': localPlayerId,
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
    if (answers.isEmpty) return;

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
          row['turn_order'] as int: row['match_player_id'] as String,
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
    });
  }
}
