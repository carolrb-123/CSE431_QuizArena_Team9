class Question {
  final String id;
  final String text;
  final List<String> options;
  final String correctAnswer; // Stores text (matches ERD correct_answer)
  final String category;
  final String difficulty;

  Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correctAnswer,
    this.category = 'General',
    this.difficulty = 'medium',
  });

  /// Helper getter to obtain index when needed by game engine UI
  int get correctOptionIndex => options.indexOf(correctAnswer);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'options': options,
      'correctAnswer': correctAnswer,
      'category': category,
      'difficulty': difficulty,
    };
  }

  factory Question.fromMap(Map<String, dynamic> map) {
    final opts = List<String>.from(map['options'] ?? []);
    String correct = map['correctAnswer'] ?? map['correct_answer'] ?? '';

    // Fallback if an index was passed in older mock data
    if (correct.isEmpty && map['correctOptionIndex'] != null) {
      final idx = map['correctOptionIndex'] as int;
      if (idx >= 0 && idx < opts.length) {
        correct = opts[idx];
      }
    }

    return Question(
      id: map['id'] ?? map['question_id'] ?? '',
      text: map['text'] ?? map['question_text'] ?? '',
      options: opts,
      correctAnswer: correct,
      category: map['category'] ?? 'General',
      difficulty: map['difficulty'] ?? 'medium',
    );
  }
}