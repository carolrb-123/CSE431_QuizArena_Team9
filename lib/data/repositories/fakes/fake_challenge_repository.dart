
import 'dart:async';
import 'dart:math';

import '../../../models/challenge_models.dart';
import '../challenge_repository.dart';

class FakeChallengeRepository implements ChallengeRepository {
  final Random _random = Random();

  final Map<String, ChallengeSession> _sessions = {};

  final List<OnlinePlayer> _players = const [
    OnlinePlayer(
      id: 'player1',
      username: 'Alex',
      isOnline: true,
      isAvailable: true,
    ),
    OnlinePlayer(
      id: 'player2',
      username: 'Sarah',
      isOnline: true,
      isAvailable: true,
    ),
    OnlinePlayer(
      id: 'player3',
      username: 'Mohamed',
      isOnline: true,
      isAvailable: false,
    ),
    OnlinePlayer(
      id: 'player4',
      username: 'Lina',
      isOnline: true,
      isAvailable: true,
    ),
    OnlinePlayer(
      id: 'player5',
      username: 'Omar',
      isOnline: false,
      isAvailable: false,
    ),
  ];

  final List<ChallengeQuestion> _questions = const [
    ChallengeQuestion(
      id: 'cq1',
      question: 'Which planet is known as the Red Planet?',
      options: ['Venus', 'Mars', 'Jupiter', 'Saturn'],
      correctAnswer: 'Mars',
      difficulty: ChallengeDifficulty.easy,
      explanation: 'Mars appears reddish because of iron oxide on its surface.',
    ),
    ChallengeQuestion(
      id: 'cq2',
      question: 'What is the largest ocean on Earth?',
      options: ['Atlantic', 'Indian', 'Arctic', 'Pacific'],
      correctAnswer: 'Pacific',
      difficulty: ChallengeDifficulty.easy,
    ),
    ChallengeQuestion(
      id: 'cq3',
      question: 'How many sides does a hexagon have?',
      options: ['Five', 'Six', 'Seven', 'Eight'],
      correctAnswer: 'Six',
      difficulty: ChallengeDifficulty.easy,
    ),
    ChallengeQuestion(
      id: 'cq4',
      question: 'What is the chemical symbol for gold?',
      options: ['Ag', 'Au', 'Fe', 'Pb'],
      correctAnswer: 'Au',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'cq5',
      question: 'In which year did World War II end?',
      options: ['1939', '1942', '1945', '1950'],
      correctAnswer: '1945',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'cq6',
      question: 'Which country is credited with inventing paper?',
      options: ['Greece', 'China', 'Egypt', 'India'],
      correctAnswer: 'China',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'cq7',
      question: 'What is the square root of 144?',
      options: ['10', '11', '12', '14'],
      correctAnswer: '12',
      difficulty: ChallengeDifficulty.medium,
    ),
    ChallengeQuestion(
      id: 'cq8',
      question: 'Which element has the atomic number 1?',
      options: ['Helium', 'Oxygen', 'Hydrogen', 'Carbon'],
      correctAnswer: 'Hydrogen',
      difficulty: ChallengeDifficulty.hard,
    ),
    ChallengeQuestion(
      id: 'cq9',
      question: 'What is the smallest prime number?',
      options: ['0', '1', '2', '3'],
      correctAnswer: '2',
      difficulty: ChallengeDifficulty.hard,
    ),
    ChallengeQuestion(
      id: 'cq10',
      question: 'Which scientist formulated the uncertainty principle?',
      options: [
        'Albert Einstein',
        'Niels Bohr',
        'Werner Heisenberg',
        'Isaac Newton',
      ],
      correctAnswer: 'Werner Heisenberg',
      difficulty: ChallengeDifficulty.hard,
    ),
  ];

  @override
  Future<List<OnlinePlayer>> getOnlinePlayers() async {
    await Future.delayed(const Duration(milliseconds: 300));

    return List<OnlinePlayer>.from(_players);
  }

  @override
  Future<List<ChallengeQuestion>> getQuestions({
    required int count,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final availableQuestions =
        List<ChallengeQuestion>.from(_questions);

    availableQuestions.shuffle(_random);

    return availableQuestions.take(count).toList();
  }

  @override
Future<void> createChallenge(ChallengeSession session) async {
  await Future.delayed(const Duration(milliseconds: 300));

  _sessions[session.sessionId] = session;
}

  @override
  Future<ChallengeSession?> getChallenge(String sessionId) async {
    await Future.delayed(const Duration(milliseconds: 300));

    return _sessions[sessionId];
  }

  @override
Future<void> completeChallenge(
  String sessionId,
  List<ChallengeParticipantState> participants,
) async {
  await Future.delayed(const Duration(milliseconds: 300));

  final existingSession = _sessions[sessionId];

  if (existingSession == null) {
    throw StateError('Challenge session $sessionId was not found.');
  }

  _sessions[sessionId] = existingSession.copyWith(
    status: ChallengeSessionStatus.finished,
    participants: participants,
  );
}
}
