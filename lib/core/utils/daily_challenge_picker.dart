import 'dart:math';

import '../../models/game_models.dart';
import '../errors/app_exceptions.dart';

abstract final class DailyChallengePicker {
  static const questionCount = 10;
  static const difficulty = GameDifficulty.medium;

  static int dayKey(DateTime day) =>
      day.year * 10000 + day.month * 100 + day.day;

  static GameCategory forDay(DateTime day, List<GameCategory> categories) {
    if (categories.isEmpty) {
      throw const AppException(
        'No trivia categories available. Please reconnect.',
      );
    }
    // API and SQLite can return the same catalog in different orders.
    final sorted = [...categories]
      ..sort((a, b) => a.categoryId.compareTo(b.categoryId));
    return sorted[Random(dayKey(day)).nextInt(sorted.length)];
  }
}
