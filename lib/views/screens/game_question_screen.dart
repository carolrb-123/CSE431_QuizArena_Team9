import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../view_models/game_view_model.dart';
import '../../models/game_models.dart';

class GameQuestionScreen extends StatelessWidget {
  const GameQuestionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameViewModel>(
      builder: (context, game, _) {
        final question = game.currentQuestion;

        if (game.status != GameStatus.playing || question == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go('/game-results');
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final theme = Theme.of(context);
        final player = game.currentPlayer;

        return Scaffold(
          appBar: AppBar(
            title: Text('Question ${game.currentQuestionIndex + 1}/${game.questions.length}'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 19),
                      const SizedBox(width: 5),
                      Text('${game.secondsRemaining}s',
                        style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              LinearProgressIndicator(
                value: (game.currentQuestionIndex + 1) / game.questions.length,
                minHeight: 7,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(height: 18),
              if (player != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(player.displayName),
                    subtitle: Text(game.mode == GameMode.passAndPlay
                        ? 'Player ${player.turnOrder} — your turn'
                        : 'Solo game'),
                    trailing: Text('${player.score} pts',
                      style: theme.textTheme.titleMedium),
                  ),
                ),
              const SizedBox(height: 18),
              Text(question.questionText,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              for (var i = 0; i < question.options.length; i++)
                if (!game.hiddenOptionIndexes.contains(i))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => game.answerQuestion(question.options[i]),
                      child: Text(question.options[i],
                        style: theme.textTheme.titleMedium),
                    ),
                  ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: game.fiftyFiftyUsed ? null : game.useFiftyFifty,
                      icon: const Icon(Icons.filter_2),
                      label: const Text('50/50'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: game.skipUsed ? null : game.skipQuestion,
                      icon: const Icon(Icons.skip_next),
                      label: const Text('Skip'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Correct answer: +${GameViewModel.pointsPerCorrectAnswer} points',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall),
            ],
          ),
        );
      },
    );
  }
}
