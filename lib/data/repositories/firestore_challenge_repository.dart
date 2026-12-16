import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/challenge_models.dart';
import 'challenge_repository.dart';
import 'cloud_access.dart';

/// Helper class to compare scores/times. (Easy to Unit Test!)
class ChallengeEvaluator {
  static String determineWinner(ChallengeParticipantState challenger, ChallengeParticipantState opponent) {
    if (challenger.score > opponent.score) {
      return challenger.playerId;
    } else if (opponent.score > challenger.score) {
      return opponent.playerId;
    } else {
      // Tie-breaker: Time taken
      final challengerTime = challenger.answers.fold(0, (sum, a) => sum + (a.timeTakenMs));
      final opponentTime = opponent.answers.fold(0, (sum, a) => sum + (a.timeTakenMs));

      if (challengerTime < opponentTime) {
        return challenger.playerId;
      } else if (opponentTime < challengerTime) {
        return opponent.playerId;
      }
    }
    return 'draw'; // In case of an exact tie in both score and time!
  }
}

class FirestoreChallengeRepository implements ChallengeRepository {
  final FirebaseFirestore _firestore;

  final CloudAccess _access;

  FirestoreChallengeRepository(this._access, {FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<OnlinePlayer>> getOnlinePlayers() async {
    _access.requireAccount();
    try {
      final snapshot = await _firestore.collection('online_players').where('isAvailable', isEqualTo: true).get();
      return snapshot.docs.map((doc) => _mapOnlinePlayer(doc.data(), doc.id)).toList();
    } catch (e) {
      print('Error getting online players: $e');
      return [];
    }
  }

  @override
  Future<List<ChallengeQuestion>> getQuestions({required int count}) async {
    _access.requireAccount();
    // In a full implementation, you'd fetch random questions from a pool here.
    return [];
  }

  @override
  Future<void> createChallenge(ChallengeSession session) async {
    final uid = _access.requireAccount();
    try {
      await _firestore.collection('challenges').doc(session.sessionId).set({
        ..._sessionToMap(session),
        'challengerId': uid,
      });
    } catch (e) {
      print('Error creating challenge: $e');
      rethrow;
    }
  }

  @override
  Future<ChallengeSession?> getChallenge(String sessionId) async {
    _access.requireAccount();
    try {
      final doc = await _firestore.collection('challenges').doc(sessionId).get();
      if (doc.exists && doc.data() != null) {
        return _mapSession(doc.data()!, doc.id);
      }
    } catch (e) {
      print('Error getting challenge: $e');
    }
    return null;
  }

  @override
  Future<void> completeChallenge(String sessionId, List<ChallengeParticipantState> participants) async {
    final uid = _access.requireAccount();
    if (!participants.any((p) => p.isLocalPlayer && p.playerId == uid)) {
      throw StateError('The active account is not the local participant.');
    }
    try {
      String winnerId = 'draw';

      if (participants.length == 2) {
        winnerId = ChallengeEvaluator.determineWinner(participants[0], participants[1]);
      }

      await _firestore.collection('challenges').doc(sessionId).update({
        'status': ChallengeSessionStatus.finished.name,
        'participants': participants.map((p) => _participantToMap(p)).toList(),
        'winnerId': winnerId,
        'finishedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error completing challenge: $e');
      rethrow;
    }
  }

  // --- Manual Mapping Helpers ---
  // (Since ChallengeSession models don't have toMap/fromMap implemented yet)

  Map<String, dynamic> _sessionToMap(ChallengeSession s) => {
    'sessionId': s.sessionId,
    'challengerName': s.challengerName,
    'opponent': _onlinePlayerToMap(s.opponent),
    'questions': s.questions.map((q) => _questionToMap(q)).toList(),
    'status': s.status.name,
    'createdAt': s.createdAt.toIso8601String(),
    'participants': s.participants.map((p) => _participantToMap(p)).toList(),
    'currentQuestionIndex': s.currentQuestionIndex,
  };

  ChallengeSession _mapSession(Map<String, dynamic> map, String id) => ChallengeSession(
    sessionId: map['sessionId'] ?? id,
    challengerName: map['challengerName'] ?? '',
    opponent: _mapOnlinePlayer(map['opponent'] ?? {}, ''),
    questions: (map['questions'] as List<dynamic>?)?.map((q) => _mapQuestion(q)).toList() ?? [],
    status: ChallengeSessionStatus.values.firstWhere((e) => e.name == map['status'], orElse: () => ChallengeSessionStatus.ready),
    createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    participants: (map['participants'] as List<dynamic>?)?.map((p) => _mapParticipant(p)).toList() ?? [],
    currentQuestionIndex: map['currentQuestionIndex'] ?? 0,
  );

  Map<String, dynamic> _onlinePlayerToMap(OnlinePlayer p) => {
    'id': p.id,
    'username': p.username,
    'isOnline': p.isOnline,
    'isAvailable': p.isAvailable,
  };

  OnlinePlayer _mapOnlinePlayer(Map<String, dynamic> map, String docId) => OnlinePlayer(
    id: map['id'] ?? docId,
    username: map['username'] ?? '',
    isOnline: map['isOnline'] ?? false,
    isAvailable: map['isAvailable'] ?? false,
  );

  Map<String, dynamic> _questionToMap(ChallengeQuestion q) => {
    'id': q.id,
    'question': q.question,
    'options': q.options,
    'correctAnswer': q.correctAnswer,
    'difficulty': q.difficulty.name,
    'explanation': q.explanation,
  };

  ChallengeQuestion _mapQuestion(Map<String, dynamic> map) => ChallengeQuestion(
    id: map['id'] ?? '',
    question: map['question'] ?? '',
    options: List<String>.from(map['options'] ?? []),
    correctAnswer: map['correctAnswer'] ?? '',
    difficulty: ChallengeDifficulty.values.firstWhere((e) => e.name == map['difficulty'], orElse: () => ChallengeDifficulty.medium),
    explanation: map['explanation'] ?? '',
  );

  Map<String, dynamic> _participantToMap(ChallengeParticipantState p) => {
    'playerId': p.playerId,
    'displayName': p.displayName,
    'isLocalPlayer': p.isLocalPlayer,
    'score': p.score,
    'correctCount': p.correctCount,
    'answers': p.answers.map((a) => _answerToMap(a)).toList(),
  };

  ChallengeParticipantState _mapParticipant(Map<String, dynamic> map) => ChallengeParticipantState(
    playerId: map['playerId'] ?? '',
    displayName: map['displayName'] ?? '',
    isLocalPlayer: map['isLocalPlayer'] ?? false,
    score: map['score'] ?? 0,
    correctCount: map['correctCount'] ?? 0,
    answers: (map['answers'] as List<dynamic>?)?.map((a) => _mapAnswer(a)).toList() ?? [],
  );

  Map<String, dynamic> _answerToMap(ChallengeAnswer a) => {
    'questionPosition': a.questionPosition,
    'chosenAnswer': a.chosenAnswer,
    'outcome': a.outcome,
    'isCorrect': a.isCorrect,
    'timeTakenMs': a.timeTakenMs,
    'pointsAwarded': a.pointsAwarded,
  };

  ChallengeAnswer _mapAnswer(Map<String, dynamic> map) => ChallengeAnswer(
    questionPosition: map['questionPosition'] ?? 0,
    chosenAnswer: map['chosenAnswer'],
    outcome: map['outcome'] ?? '',
    isCorrect: map['isCorrect'] ?? false,
    timeTakenMs: map['timeTakenMs'] ?? 0,
    pointsAwarded: map['pointsAwarded'] ?? 0,
  );
}
