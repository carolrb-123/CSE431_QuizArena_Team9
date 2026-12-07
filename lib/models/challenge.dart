import 'question.dart';

class Challenge {
  final String id;
  final String challengerId;
  final String? challengedId;
  final int challengerScore;
  final int challengerTimeMs;
  final List<Question> questions;
  final bool isCompleted;

  Challenge({
    required this.id,
    required this.challengerId,
    this.challengedId,
    required this.challengerScore,
    required this.challengerTimeMs,
    required this.questions,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'challengerId': challengerId,
      'challengedId': challengedId,
      'challengerScore': challengerScore,
      'challengerTimeMs': challengerTimeMs,
      'questions': questions.map((x) => x.toMap()).toList(),
      'isCompleted': isCompleted,
    };
  }

  factory Challenge.fromMap(Map<String, dynamic> map) {
    return Challenge(
      id: map['id'] ?? map['challenge_id'] ?? '',
      challengerId: map['challengerId'] ?? map['challenger_id'] ?? '',
      challengedId: map['challengedId'] ?? map['challenged_id'],
      challengerScore: map['challengerScore']?.toInt() ?? 0,
      challengerTimeMs: map['challengerTimeMs']?.toInt() ?? 0,
      questions: List<Question>.from(
        (map['questions'] as List<dynamic>?)?.map((x) => Question.fromMap(x as Map<String, dynamic>)) ?? [],
      ),
      isCompleted: map['isCompleted'] ?? map['is_completed'] ?? false,
    );
  }
}