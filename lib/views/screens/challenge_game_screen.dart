
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../models/challenge_models.dart';
import '../../view_models/challenge_view_model.dart';
import '../../view_models/voice_view_model.dart';

class ChallengeGameScreen extends StatelessWidget {
  const ChallengeGameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ChallengeViewModel>(
      builder: (context, challenge, child) {
        final session = challenge.session;

        if (session == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Challenge')),
            body: Center(
              child: FilledButton(
                onPressed: () => context.go('/challenge'),
                child: const Text('Back to Challenges'),
              ),
            ),
          );
        }

        if (challenge.isFinished) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.go('/challenge/results');
            }
          });

          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final question = challenge.currentQuestion;

        if (!challenge.isPlaying || question == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final local = challenge.localParticipant;
        final opponent = challenge.opponentParticipant;

        return PopScope(
          canPop: false,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Challenge Match'),
              centerTitle: true,
              automaticallyImplyLeading: false,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: _TimerDisplay(
                      seconds: challenge.remainingSeconds,
                    ),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: Column(
                children: [
                  // Compact player scores.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ScoreCard(
                            name: 'You',
                            score: local?.score ?? 0,
                            isLocal: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ScoreCard(
                            name: session.opponent.username,
                            score: opponent?.score ?? 0,
                            isLocal: false,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Question ${challenge.currentQuestionIndex + 1}'
                              ' of ${session.questions.length}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            _DifficultyChip(
                              difficulty: question.difficulty,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (challenge.currentQuestionIndex + 1) /
                              session.questions.length,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            question.question,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (!challenge.skipRequested && challenge.remainingSeconds > 0)
                            _ChallengeVoiceControls(
                              key: ValueKey((
                                session.sessionId,
                                challenge.currentQuestionIndex,
                                challenge.hiddenOptionIndexes.length,
                              )),
                              challenge: challenge,
                              question: question,
                            ),
                          const SizedBox(height: 16),

                          // Hidden 50/50 options are removed completely.
                          ...List.generate(
                            question.options.length,
                            (index) => index,
                          )
                              .where(
                                (index) => !challenge.hiddenOptionIndexes
                                    .contains(index),
                              )
                              .map((index) {
                            final option = question.options[index];

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _AnswerOption(
                                label: '${String.fromCharCode(65 + index)}. $option',
                                enabled: !challenge.skipRequested,
                                onTap: () {
                                  challenge.answerQuestion(option);
                                },
                              ),
                            );
                          }),

                          if (challenge.skipRequested) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Question skipped. Waiting for the timer '
                              'to finish...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],

                          const SizedBox(height: 20),

                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: challenge.fiftyFiftyUsed ||
                                          challenge.skipRequested
                                      ? null
                                      : challenge.useFiftyFifty,
                                  icon: const Icon(
                                    Icons.filter_2_rounded,
                                  ),
                                  label: Text(
                                    challenge.fiftyFiftyUsed
                                        ? '50/50 Used'
                                        : '50/50',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: challenge.skipRequested
                                      ? null
                                      : challenge.skipQuestion,
                                  icon: const Icon(
                                    Icons.skip_next_rounded,
                                  ),
                                  label: Text(
                                    challenge.skipRequested
                                        ? 'Waiting...'
                                        : 'Skip',
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),
                          Text(
                            'Correct answer: +1 point · Wrong answer: 0 points',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ChallengeVoiceControls extends StatefulWidget {
  const _ChallengeVoiceControls({
    super.key,
    required this.challenge,
    required this.question,
  });

  final ChallengeViewModel challenge;
  final ChallengeQuestion question;

  @override
  State<_ChallengeVoiceControls> createState() => _ChallengeVoiceControlsState();
}

class _ChallengeVoiceControlsState extends State<_ChallengeVoiceControls> {
  late final VoiceViewModel _voice;
  bool _listening = false;
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    _voice = context.read<VoiceViewModel>();
  }

  @override
  void dispose() {
    if (_listening) unawaited(_voice.cancelListening());
    if (_voice.isSpeaking) unawaited(_voice.stopSpeaking());
    super.dispose();
  }

  Future<void> _read() async {
    final question = widget.question;
    final hidden = widget.challenge.hiddenOptionIndexes;
    if (hidden.isEmpty) {
      await _voice.readQuestion(question.question, question.options);
      return;
    }
    // Preserve the original option letters after using 50/50.
    final text = StringBuffer('Question. ${question.question}. ');
    for (final entry in question.options.asMap().entries) {
      if (hidden.contains(entry.key)) continue;
      text.write('Option ${String.fromCharCode(65 + entry.key)}: ${entry.value}. ');
    }
    await _voice.speak(text.toString());
  }

  Future<void> _listen() async {
    if (_listening) {
      _cancelled = true;
      await _voice.cancelListening();
      return;
    }
    final game = widget.challenge;
    final question = widget.question;
    final position = game.currentQuestionIndex;
    final hiddenCount = game.hiddenOptionIndexes.length;
    _cancelled = false;
    setState(() => _listening = true);
    try {
      final index = await _voice.listenForAnswer(question.options);
      if (!mounted || _cancelled || !game.isPlaying || game.skipRequested ||
          game.remainingSeconds <= 0 || game.currentQuestionIndex != position ||
          game.hiddenOptionIndexes.length != hiddenCount) {
        return;
      }
      if (index != null && index >= 0 && index < question.options.length &&
          !game.hiddenOptionIndexes.contains(index)) {
        game.answerQuestion(question.options[index]);
      } else {
        _showError(_voice.lastError ?? 'Say a visible option letter or its answer.');
      }
    } catch (_) {
      if (mounted && !_cancelled) _showError('Voice input failed. Please try again.');
    } finally {
      if (mounted) setState(() => _listening = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceViewModel>();
    return Column(
      children: [
        Wrap(
          spacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _listening ? null : voice.isSpeaking ? voice.stopSpeaking : _read,
              icon: Icon(voice.isSpeaking ? Icons.stop : Icons.volume_up_outlined),
              label: Text(voice.isSpeaking ? 'Stop reading' : 'Read aloud'),
            ),
            FilledButton.icon(
              onPressed: _listen,
              icon: Icon(_listening ? Icons.mic_off : Icons.mic_none),
              label: Text(_listening ? 'Cancel' : 'Answer by voice'),
            ),
          ],
        ),
        if (voice.isListening)
          Text(voice.transcript.isEmpty
              ? 'Say the option letter or the answer.'
              : 'Heard: ${voice.transcript}'),
      ],
    );
  }
}

class _TimerDisplay extends StatelessWidget {
  const _TimerDisplay({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final isUrgent = seconds <= 3;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: isUrgent
            ? Colors.red.withValues(alpha: 0.12)
            : Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 18,
            color: isUrgent ? Colors.red : null,
          ),
          const SizedBox(width: 5),
          Text(
            '${seconds}s',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isUrgent ? Colors.red : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.name,
    required this.score,
    required this.isLocal,
  });

  final String name;
  final int score;
  final bool isLocal;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      color: isLocal
          ? colors.primaryContainer
          : colors.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$score',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'PTS',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  const _DifficultyChip({required this.difficulty});

  final ChallengeDifficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final label = switch (difficulty) {
      ChallengeDifficulty.easy => 'EASY',
      ChallengeDifficulty.medium => 'MEDIUM',
      ChallengeDifficulty.hard => 'HARD',
    };

    final color = switch (difficulty) {
      ChallengeDifficulty.easy => Colors.green,
      ChallengeDifficulty.medium => Colors.orange,
      ChallengeDifficulty.hard => Colors.red,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: OutlinedButton(
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
  }
}
