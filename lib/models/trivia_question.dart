import 'dart:convert';
import 'dart:math';

import '../core/errors/app_exceptions.dart';
import 'game_models.dart';

/// A question from Open Trivia DB (requested with encode=base64, decoded here).
class TriviaQuestion {
  const TriviaQuestion({
    required this.id,
    this.categoryId,
    required this.difficulty,
    required this.question,
    required this.correctAnswer,
    required this.incorrectAnswers,
  });

  final String id; // stable id -> cached_questions.question_id
  final int? categoryId;
  final GameDifficulty difficulty;
  final String question;
  final String correctAnswer;
  final List<String> incorrectAnswers;

  /// Parses one element of `results` from an `encode=base64` response.
  factory TriviaQuestion.fromApiJson(Map<String, dynamic> json, {int? categoryId}) {
    try {
      final question = _b64(json['question']);
      final difficultyName = _b64(json['difficulty']);
      final incorrect = (json['incorrect_answers'] as List).map(_b64).toList();
      return TriviaQuestion(
        id: stableId(question),
        categoryId: categoryId,
        difficulty: GameDifficulty.values.firstWhere(
          (d) => d.name == difficultyName,
          orElse: () => GameDifficulty.medium,
        ),
        question: question,
        correctAnswer: _b64(json['correct_answer']),
        incorrectAnswers: incorrect,
      );
    } on FormatException {
      throw const DataFormatException();
    } on TypeError {
      throw const DataFormatException();
    }
  }

  /// Row of cached_questions: options_json holds all 4 options.
  factory TriviaQuestion.fromRow(Map<String, Object?> row) {
    final correct = row['correct_answer'] as String;
    final options = (jsonDecode(row['options_json'] as String) as List).cast<String>();
    final incorrect = [...options]..remove(correct); // removes first match only
    return TriviaQuestion(
      id: row['question_id'] as String,
      categoryId: row['category_id'] as int?,
      difficulty: GameDifficulty.values.firstWhere(
        (d) => d.name == row['difficulty'],
        orElse: () => GameDifficulty.medium,
      ),
      question: row['question_text'] as String,
      correctAnswer: correct,
      incorrectAnswers: incorrect,
    );
  }

  /// category_id is NOT NULL in the schema, so only questions requested with
  /// a category can be cached.
  Map<String, Object?> toRow() => {
        'question_id': id,
        'category_id': categoryId,
        'question_text': question,
        'options_json': jsonEncode([correctAnswer, ...incorrectAnswers]),
        'correct_answer': correctAnswer,
        'difficulty': difficulty.name,
        'fetched_at': DateTime.now().toUtc().toIso8601String(),
      };

  TriviaQuestion withCategory(int? id) => TriviaQuestion(
        id: this.id,
        categoryId: id,
        difficulty: difficulty,
        question: question,
        correctAnswer: correctAnswer,
        incorrectAnswers: incorrectAnswers,
      );

  /// Shuffles the 4 options; the 50/50 lifeline (Person 3) relies on
  /// `correctAnswer` matching exactly one option.
  GameQuestion toGameQuestion([Random? random]) {
    final options = [correctAnswer, ...incorrectAnswers]..shuffle(random);
    return GameQuestion(
      sourceQuestionId: id,
      categoryId: categoryId,
      questionText: question,
      options: options,
      correctAnswer: correctAnswer,
      difficulty: difficulty,
    );
  }

  static String _b64(Object? value) => utf8.decode(base64.decode(value as String));

  /// Deterministic id (two FNV-1a hashes) so the same question is never cached twice.
  static String stableId(String text) {
    int fnv(int seed) {
      var h = seed;
      for (final unit in text.codeUnits) {
        h ^= unit;
        h = (h * 0x01000193) & 0xFFFFFFFF;
      }
      return h;
    }

    String hex(int v) => v.toRadixString(16).padLeft(8, '0');
    return 'otdb_${hex(fnv(0x811c9dc5))}${hex(fnv(0x9747b28c))}';
  }
}
