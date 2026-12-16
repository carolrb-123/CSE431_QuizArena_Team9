import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:path/path.dart';

import 'database_schema.dart';
import '../../services/database_key_service.dart';

class DatabaseHelper {
  Database? _database;

  Future<void> initialize() async {
    final keyService = DatabaseKeyService();
    final password = await keyService.getOrCreateKey();

    await open(password: password);
  }

  Future<void> open({required String password}) async {
    final folder = await getDatabasesPath();
    final databasePath = join(folder, 'quiz_arena.db');

    _database = await openDatabase(
      databasePath,
      password: password,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute(createPlayersTable);
        await _createAdditionalTables(db);
        await db.execute(createHomePlayDaysTable);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createAdditionalTables(db);
        }
        if (oldVersion < 3) {
          await db.execute(createHomePlayDaysTable);
        }
      },
    );
  }

  Future<void> _createAdditionalTables(Database db) async {
    for (final statement in additionalTableStatements) {
      await db.execute(statement);
    }
    for (final statement in createIndexStatements) {
      await db.execute(statement);
    }
  }

  Future<void> insertPlayer({
    required String playerId,
    required String nickname,
    String? firebaseUid,
  }) async {
    final db = _database;

    if (db == null) {
      throw StateError('Initialize the database before saving a player.');
    }

    await db.insert('players', {
      'player_id': playerId,
      'firebase_uid': firebaseUid,
      'nickname': nickname,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Database get database {
    final db = _database;
    if (db == null) {
      throw StateError('Initialize the database first.');
    }
    return db;
  }
}


