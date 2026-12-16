
import 'package:cloud_firestore/cloud_firestore.dart';

class Player {
  final String id;
  final String? firebaseUid;
  final String displayName;

  final int totalScore;
  final int weeklyScore;
  final int totalMatches;
  final int correctAnswers;
  final int totalAnswers;

  final DateTime? createdAt;

  Player({
    required this.id,
    this.firebaseUid,
    required this.displayName,
    this.totalScore = 0,
    this.weeklyScore = 0,
    this.totalMatches = 0,
    this.correctAnswers = 0,
    this.totalAnswers = 0,
    this.createdAt,
  });

  double get accuracy {
    return totalAnswers == 0
        ? 0
        : correctAnswers / totalAnswers;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firebaseUid': firebaseUid,
      'displayName': displayName,
      'totalScore': totalScore,
      'weeklyScore': weeklyScore,
      'totalMatches': totalMatches,
      'correctAnswers': correctAnswers,
      'totalAnswers': totalAnswers,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  static DateTime? _parseCreatedAt(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) {
      return value;
    }

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      id: map['id'] ?? map['player_id'] ?? '',
      firebaseUid: map['firebaseUid'] ?? map['firebase_uid'],
      displayName: map['displayName'] ?? map['nickname'] ?? '',
      totalScore: (map['totalScore'] as num?)?.toInt() ?? 0,
      weeklyScore: (map['weeklyScore'] as num?)?.toInt() ?? 0,
      totalMatches: (map['totalMatches'] as num?)?.toInt() ?? 0,
      correctAnswers:
          (map['correctAnswers'] as num?)?.toInt() ?? 0,
      totalAnswers:
          (map['totalAnswers'] as num?)?.toInt() ?? 0,
      createdAt: _parseCreatedAt(
        map['createdAt'] ?? map['created_at'],
      ),
    );
  }
}
