import 'question.dart';

class Pack {
  final String id;
  final String creatorId; // Matches owner_player_id in ERD
  final String title;
  final String description;
  final String? cloudId; // Firestore sync document ID (ERD cloud_id)
  final String syncStatus; // 'local', 'pending', 'synced' (ERD sync_status)
  final List<Question> questions;
  final int playCount;
  final DateTime? updatedAt;

  Pack({
    required this.id,
    required this.creatorId,
    required this.title,
    required this.description,
    this.cloudId,
    this.syncStatus = 'local',
    required this.questions,
    this.playCount = 0,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'creatorId': creatorId,
      'title': title,
      'description': description,
      'cloudId': cloudId,
      'syncStatus': syncStatus,
      'questions': questions.map((x) => x.toMap()).toList(),
      'playCount': playCount,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory Pack.fromMap(Map<String, dynamic> map) {
    return Pack(
      id: map['id'] ?? map['pack_id'] ?? '',
      creatorId: map['creatorId'] ?? map['owner_player_id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      cloudId: map['cloudId'] ?? map['cloud_id'],
      syncStatus: map['syncStatus'] ?? map['sync_status'] ?? 'local',
      questions: List<Question>.from(
        (map['questions'] as List<dynamic>?)?.map((x) => Question.fromMap(x as Map<String, dynamic>)) ?? [],
      ),
      playCount: map['playCount']?.toInt() ?? 0,
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'])
          : (map['updated_at'] != null ? DateTime.tryParse(map['updated_at']) : null),
    );
  }
}