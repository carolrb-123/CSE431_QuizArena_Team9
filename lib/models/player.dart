class Player {
  final String id;
  final String? firebaseUid; // Matches ERD firebase_uid
  final String displayName; // Matches ERD nickname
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

  /// Derived property for Profile Accuracy Chart (Task #5 requirement)
  double get accuracy => totalAnswers == 0 ? 0 : correctAnswers / totalAnswers;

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

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      id: map['id'] ?? map['player_id'] ?? '',
      firebaseUid: map['firebaseUid'] ?? map['firebase_uid'],
      displayName: map['displayName'] ?? map['nickname'] ?? '',
      totalScore: map['totalScore']?.toInt() ?? 0,
      weeklyScore: map['weeklyScore']?.toInt() ?? 0,
      totalMatches: map['totalMatches']?.toInt() ?? 0,
      correctAnswers: map['correctAnswers']?.toInt() ?? 0,
      totalAnswers: map['totalAnswers']?.toInt() ?? 0,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'])
          : (map['created_at'] != null ? DateTime.tryParse(map['created_at']) : null),
    );
  }
}