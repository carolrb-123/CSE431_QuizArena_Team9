
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/game_models.dart';
import '../../view_models/game_view_model.dart';
import '../../view_models/voice_view_model.dart';

class GameQuestionScreen extends StatefulWidget {
  const GameQuestionScreen({super.key});

  @override
  State<GameQuestionScreen> createState() => _GameQuestionScreenState();
}

class _GameQuestionScreenState extends State<GameQuestionScreen> {
  GameViewModel? _game;
  VoiceViewModel? _voice;

  int? _observedQuestionIndex;
  bool _isProcessingVoice = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final game = context.read<GameViewModel>();
    final voice = context.read<VoiceViewModel>();

    if (_game != game) {
      _game?.removeListener(_onGameChanged);

      _game = game;
      _observedQuestionIndex = game.currentQuestionIndex;

      game.addListener(_onGameChanged);
    }

    _voice = voice;
  }

  void _onGameChanged() {
    final game = _game;
    final voice = _voice;

    if (game == null || voice == null) return;

    final questionChanged =
        _observedQuestionIndex != game.currentQuestionIndex;

    if (questionChanged) {
      _observedQuestionIndex = game.currentQuestionIndex;
      _stopVoice();
    }

    if (game.status != GameStatus.playing ||
        game.secondsRemaining <= 0) {
      _stopVoice();
    }
  }

  Future<void> _stopVoice() async {
    final voice = _voice;

    if (voice == null) return;

    await voice.cancelListening();
    await voice.stopSpeaking();
  }

  Future<void> _readQuestion(
    VoiceViewModel voice,
    GameQuestion question,
  ) async {
    await voice.readQuestion(
      question.questionText,
      question.options,
    );
  }

  Future<void> _listenForAnswer(
    GameViewModel game,
    VoiceViewModel voice,
    GameQuestion question,
  ) async {
    if (game.status != GameStatus.playing ||
        game.secondsRemaining <= 0 ||
        voice.isListening ||
        _isProcessingVoice) {
      return;
    }

    final questionIndex = game.currentQuestionIndex;
    final options = List<String>.from(question.options);

    setState(() {
      _isProcessingVoice = true;
    });

    try {
      final answerIndex = await voice.listenForAnswer(options);

      // Never submit a result belonging to an old question.
      if (!mounted ||
          game.status != GameStatus.playing ||
          game.currentQuestionIndex != questionIndex ||
          game.secondsRemaining <= 0) {
        return;
      }

      if (answerIndex != null &&
          answerIndex >= 0 &&
          answerIndex < options.length) {
        game.answerQuestion(options[answerIndex]);
      } else {
        final error = voice.lastError;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error ??
                  (voice.transcript.trim().isEmpty
                      ? 'I didn\'t catch that. Please try again.'
                      : 'I couldn\'t identify a clear answer. Please try again.'),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Voice input failed: $error'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingVoice = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _game?.removeListener(_onGameChanged);

    final voice = _voice;

    if (voice != null) {
      unawaited(voice.cancelListening());
      unawaited(voice.stopSpeaking());
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<GameViewModel, VoiceViewModel>(
      builder: (context, game, voice, _) {
        final question = game.currentQuestion;

        if (game.status != GameStatus.playing || question == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.go('/game-results');
            }
          });

          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final theme = Theme.of(context);
        final player = game.currentPlayer;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Question ${game.currentQuestionIndex + 1}/${game.questions.length}',
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 19),
                      const SizedBox(width: 5),
                      Text(
                        '${game.secondsRemaining}s',
                        style: theme.textTheme.titleMedium,
                      ),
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
                value: (game.currentQuestionIndex + 1) /
                    game.questions.length,
                minHeight: 7,
                borderRadius: BorderRadius.circular(10),
              ),

              const SizedBox(height: 18),

              if (player != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(player.displayName),
                    subtitle: Text(
                      game.mode == GameMode.passAndPlay
                          ? 'Player ${player.turnOrder} — your turn'
                          : 'Solo game',
                    ),
                    trailing: Text(
                      '${player.score} pts',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),

              const SizedBox(height: 18),

              Text(
                question.questionText,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 16),

              // Voice controls
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _readQuestion(voice, question),
                      icon: const Icon(Icons.volume_up_outlined),
                      label: const Text('Read aloud'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isProcessingVoice
                          ? () => voice.cancelListening()
                          : () => _listenForAnswer(
                                game,
                                voice,
                                question,
                              ),
                      icon: Icon(
                        voice.isListening
                            ? Icons.mic
                            : Icons.mic_none,
                      ),
                      label: Text(
                        voice.isListening ? 'Listening...' : 'Answer by voice',
                      ),
                    ),
                  ),
                ],
              ),

              if (voice.isListening) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.graphic_eq,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        voice.transcript.isEmpty
                            ? 'Listening... Say A, B, C, D, or the answer.'
                            : 'Heard: ${voice.transcript}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 20),

              for (var i = 0; i < question.options.length; i++)
                if (!game.hiddenOptionIndexes.contains(i))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 17,
                        ),
                        side: BorderSide(
                          color: theme.colorScheme.outlineVariant,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        game.answerQuestion(question.options[i]);
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            child: Text(
                              String.fromCharCode(65 + i),
                              style: theme.textTheme.labelMedium,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              question.options[i],
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: game.fiftyFiftyUsed
                          ? null
                          : game.useFiftyFifty,
                      icon: const Icon(Icons.filter_2),
                      label: const Text('50/50'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: game.skipUsed
                          ? null
                          : game.skipQuestion,
                      icon: const Icon(Icons.skip_next),
                      label: const Text('Skip'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                'Correct answer: +${GameViewModel.pointsPerCorrectAnswer} points',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}
