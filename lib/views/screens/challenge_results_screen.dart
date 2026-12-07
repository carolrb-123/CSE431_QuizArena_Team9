import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../models/challenge_models.dart';
import '../../view_models/challenge_view_model.dart';

class ChallengeResultsScreen extends StatelessWidget {
  const ChallengeResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ChallengeViewModel>(
      builder: (context, challenge, child) {
        final session = challenge.session;

        if (session == null || !challenge.isFinished) {
          return Scaffold(
            appBar: AppBar(title: const Text('Challenge Results')),
            body: Center(
              child: FilledButton(
                onPressed: () => context.go('/challenge'),
                child: const Text('Back to Challenges'),
              ),
            ),
          );
        }

        final local = challenge.localParticipant;
        final opponent = challenge.opponentParticipant;

        final localScore = local?.score ?? 0;
        final opponentScore = opponent?.score ?? 0;

        String resultTitle;

        if (localScore > opponentScore) {
          resultTitle = 'You Won!';
        } else if (localScore < opponentScore) {
          resultTitle = 'You Lost!';
        } else {
          resultTitle = 'It’s a Draw!';
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Challenge Results'),
            centerTitle: true,
            automaticallyImplyLeading: false,
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        size: 64,
                        color: Colors.amber,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        resultTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Challenge completed · ${session.questions.length} questions',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: _ResultScoreCard(
                              name: 'You',
                              score: localScore,
                              correct: local?.correctCount ?? 0,
                              highlighted: localScore >= opponentScore,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ResultScoreCard(
                              name: session.opponent.username,
                              score: opponentScore,
                              correct: opponent?.correctCount ?? 0,
                              highlighted: opponentScore > localScore,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),
                      const Text(
                        'Answer Review',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      ...List.generate(
                        session.questions.length,
                        (index) {
                          final question = session.questions[index];

                          final localAnswer =
                              _answerAt(local?.answers ?? [], index);

                          final opponentAnswer =
                              _answerAt(opponent?.answers ?? [], index);

                          return _QuestionReviewCard(
                            questionNumber: index + 1,
                            question: question,
                            localAnswer: localAnswer,
                            opponentAnswer: opponentAnswer,
                          );
                        },
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        challenge.resetChallenge();
                        context.go('/home');
                      },
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Back to Home'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  ChallengeAnswer? _answerAt(
    List<ChallengeAnswer> answers,
    int questionIndex,
  ) {
    for (final answer in answers) {
      if (answer.questionPosition == questionIndex) {
        return answer;
      }
    }

    return null;
  }
}

class _ResultScoreCard extends StatelessWidget {
  const _ResultScoreCard({
    required this.name,
    required this.score,
    required this.correct,
    required this.highlighted,
  });

  final String name;
  final int score;
  final int correct;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: highlighted
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              '$score',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('POINTS'),
            const SizedBox(height: 8),
            Text('$correct / 10 correct'),
          ],
        ),
      ),
    );
  }
}

class _QuestionReviewCard extends StatelessWidget {
  const _QuestionReviewCard({
    required this.questionNumber,
    required this.question,
    required this.localAnswer,
    required this.opponentAnswer,
  });

  final int questionNumber;
  final ChallengeQuestion question;
  final ChallengeAnswer? localAnswer;
  final ChallengeAnswer? opponentAnswer;

  String _answerText(ChallengeAnswer? answer) {
    if (answer == null) return 'No answer';

    if (answer.outcome == 'skipped') return 'Skipped';
    if (answer.outcome == 'timeout') return 'Time expired';

    return answer.chosenAnswer ?? 'No answer';
  }

  String _timeText(ChallengeAnswer? answer) {
    if (answer == null) return '—';

    return '${(answer.timeTakenMs / 1000).toStringAsFixed(1)}s';
  }

  @override
  Widget build(BuildContext context) {
    final localCorrect = localAnswer?.isCorrect ?? false;
    final opponentCorrect = opponentAnswer?.isCorrect ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Question $questionNumber',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              question.question,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Text(
              'Correct answer: ${question.correctAnswer}',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Divider(height: 22),
            _AnswerReviewRow(
              name: 'You',
              answer: _answerText(localAnswer),
              time: _timeText(localAnswer),
              correct: localCorrect,
              points: localAnswer?.pointsAwarded ?? 0,
            ),
            const SizedBox(height: 8),
            _AnswerReviewRow(
              name: 'Opponent',
              answer: _answerText(opponentAnswer),
              time: _timeText(opponentAnswer),
              correct: opponentCorrect,
              points: opponentAnswer?.pointsAwarded ?? 0,
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerReviewRow extends StatelessWidget {
  const _AnswerReviewRow({
    required this.name,
    required this.answer,
    required this.time,
    required this.correct,
    required this.points,
  });

  final String name;
  final String answer;
  final String time;
  final bool correct;
  final int points;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          correct ? Icons.check_circle : Icons.cancel,
          color: correct ? Colors.green : Colors.red,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$name: $answer',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                '$time · $points point${points == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}