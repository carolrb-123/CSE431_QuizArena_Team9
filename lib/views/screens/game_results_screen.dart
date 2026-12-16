import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../view_models/game_view_model.dart';
import '../../view_models/home_view_model.dart';
import '../../models/game_models.dart';

class GameResultsScreen extends StatefulWidget {
  const GameResultsScreen({super.key});

  @override
  State<GameResultsScreen> createState() => _GameResultsScreenState();
}

class _GameResultsScreenState extends State<GameResultsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final game = context.read<GameViewModel>();
      if (game.status != GameStatus.finished) return;

      try {
        await context
            .read<HomeViewModel>()
            .onMatchFinished(isDaily: game.isDailyGame);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update play history: $error')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameViewModel>(
      builder: (context, game, _) {
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Results & Review'),
            automaticallyImplyLeading: false,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Icon(Icons.emoji_events_outlined,
                size: 58, color: theme.colorScheme.primary),
              const SizedBox(height: 8),
              Text('Game finished!',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium),
              const SizedBox(height: 6),
              Text('Total score: ${game.totalScore} points',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge),
              const SizedBox(height: 22),
              Text('Player scores', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final player in game.players)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${player.turnOrder}')),
                    title: Text(player.displayName),
                    subtitle: Text('${player.correctCount} correct answers'),
                    trailing: Text('${player.score} pts',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      )),
                  ),
                ),
              const SizedBox(height: 22),
              Text('Answer review', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              for (var i = 0; i < game.answers.length; i++)
                _AnswerReviewCard(
                  number: i + 1,
                  answer: game.answers[i],
                  playerName: game.players
                      .where((p) => p.turnOrder == game.answers[i].playerTurnOrder)
                      .map((p) => p.displayName)
                      .firstOrNull,
                ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () {
                  game.resetGame();
                  context.go('/home');
                },
                child: const Text('Back to Home'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnswerReviewCard extends StatelessWidget {
  const _AnswerReviewCard({
    required this.number,
    required this.answer,
    required this.playerName,
  });

  final int number;
  final MatchAnswer answer;
  final String? playerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final correctColor = answer.isCorrect
        ? theme.colorScheme.tertiary
        : theme.colorScheme.error;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$number. ${answer.questionText}',
              style: theme.textTheme.titleMedium),
            if (playerName != null) ...[
              const SizedBox(height: 5),
              Text('Player: $playerName', style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 10),
            Text('Your answer: ${answer.chosenAnswer ?? _outcomeLabel(answer.outcome)}'),
            const SizedBox(height: 4),
            Text('Correct answer: ${answer.correctAnswer}',
              style: TextStyle(color: theme.colorScheme.tertiary,
                fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Time taken: ${(answer.timeTakenMs / 1000).toStringAsFixed(1)} seconds'),
            const SizedBox(height: 6),
            Text(
              answer.isCorrect ? '+${answer.pointsAwarded} points' : 'Incorrect — 0 points',
              style: TextStyle(color: correctColor, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  String _outcomeLabel(String outcome) {
    switch (outcome) {
      case 'timeout': return 'Time expired';
      case 'skipped': return 'Skipped';
      default: return 'Not answered';
    }
  }
}
