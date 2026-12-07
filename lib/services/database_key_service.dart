import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DatabaseKeyService {
  final _storage = FlutterSecureStorage();
  static const _keyName = 'quiz_arena_database_key';

  Future<String> getOrCreateKey() async {
    final savedKey = await _storage.read(key: _keyName);

    if (savedKey != null) {
      return savedKey;
    }

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final newKey = base64Encode(bytes);

    await _storage.write(key: _keyName, value: newKey);

    return newKey;
  }
}
