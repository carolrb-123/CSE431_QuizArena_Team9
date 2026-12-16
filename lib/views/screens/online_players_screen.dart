
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../models/challenge_models.dart';
import '../../view_models/challenge_view_model.dart';

class OnlinePlayersScreen extends StatefulWidget {
  const OnlinePlayersScreen({super.key});

  @override
  State<OnlinePlayersScreen> createState() => _OnlinePlayersScreenState();
}

class _OnlinePlayersScreenState extends State<OnlinePlayersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ChallengeViewModel>().loadOnlinePlayers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChallengeViewModel>(
      builder: (context, challenge, child) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;

        final availableCount = challenge.availablePlayers.length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Challenge a Player'),
            centerTitle: true,
            actions: [
              IconButton(
                tooltip: 'Refresh players',
                onPressed: challenge.isLoadingPlayers || challenge.isLoadingQuestions
                    ? null
                    : challenge.loadOnlinePlayers,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Heading
                Text(
                  'Find an opponent',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose a player and test your knowledge against them.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 22),

                // Availability summary
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.people_alt_rounded,
                        color: colors.onSecondaryContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$availableCount players available',
                          style: TextStyle(
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Players section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Players',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${challenge.onlinePlayers.length} total',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (challenge.isLoadingPlayers)
                  const LinearProgressIndicator()
                else if (challenge.playerLoadError != null)
                  Text(challenge.playerLoadError!, style: TextStyle(color: colors.error))
                else if (challenge.onlinePlayers.isEmpty)
                  const Text('No opponents available. Refresh when a friend signs in.'),

                ...challenge.onlinePlayers.map(
                  (player) {
                    final selected =
                        challenge.selectedPlayerId == player.id;

                    return _PlayerCard(
                      player: player,
                      selected: selected,
                      onTap: !challenge.isLoadingQuestions && player.isOnline && player.isAvailable
                          ? () => challenge.selectPlayer(player.id)
                          : null,
                    );
                  },
                ),

                // Send invitation
                if (challenge.selectedPlayer != null &&
                    challenge.invitationStatus ==
                        ChallengeInvitationStatus.none) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: challenge.sendChallenge,
                      icon: const Icon(Icons.sports_esports_rounded),
                      label: Text(
                        'Challenge ${challenge.selectedPlayer!.username}',
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ],

                // Pending invitation
                if (challenge.invitationPending) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        if (challenge.errorMessage == null) SizedBox(
                          width: 30,
                          height: 30,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          challenge.isLoadingQuestions
                              ? 'Preparing challenge…'
                              : challenge.errorMessage != null
                                  ? 'Challenge unavailable'
                                  : 'Waiting for response',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          challenge.errorMessage ??
                              (challenge.isLoadingQuestions
                                  ? 'Loading challenge questions…'
                                  : 'Waiting for ${challenge.selectedPlayer?.username} '
                                      'to accept your challenge.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Temporary mock controls
                        const Text(
                          'Demo invitation controls',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: challenge.isLoadingQuestions
                                    ? null
                                    : challenge.simulateAcceptance,
                                child: Text(challenge.errorMessage == null ? 'Accept' : 'Retry'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: challenge.isLoadingQuestions
                                    ? null
                                    : challenge.simulateRejection,
                                child: const Text('Decline'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                // Declined invitation
                if (challenge.invitationDeclined) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.person_off_rounded,
                          color: colors.onErrorContainer,
                          size: 30,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Challenge declined',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onErrorContainer,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Your opponent declined the invitation. '
                          'You can try another player.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onErrorContainer,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: challenge.resetChallenge,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                ],

                // Accepted invitation
                if (challenge.invitationAccepted &&
                    challenge.session != null) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.tertiaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 38,
                          color: colors.onTertiaryContainer,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Challenge accepted!',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${challenge.session!.opponent.username} '
                          'is ready to play!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Match information
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.surface.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              _MatchInfoRow(
                                icon: Icons.quiz_rounded,
                                label: '${challenge.session!.questions.length} questions',
                              ),
                              const SizedBox(height: 9),
                              _MatchInfoRow(
                                icon: Icons.signal_cellular_alt_rounded,
                                label: '${challenge.session!.questions.first.category} · '
                                    '${challenge.session!.questions.first.difficulty.name}',
                              ),
                              const SizedBox(height: 9),
                              const _MatchInfoRow(
                                icon: Icons.timer_rounded,
                                label: '${ChallengeViewModel.secondsPerQuestion} seconds per question',
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              challenge.startChallengeMatch();
                              context.go('/challenge/game');
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Start Challenge'),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.player,
    required this.selected,
    required this.onTap,
  });

  final OnlinePlayer player;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final available = player.isOnline && player.isAvailable;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: selected ? 2 : 0,
      color: selected
          ? colors.primaryContainer
          : colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: selected
              ? colors.primary
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: selected
                    ? colors.primary
                    : colors.secondaryContainer,
                child: Icon(
                  Icons.person_rounded,
                  color: selected
                      ? colors.onPrimary
                      : colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.username,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: selected
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: available
                                ? Colors.green
                                : Colors.grey,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          !player.isOnline
                              ? 'Offline'
                              : player.isAvailable
                                  ? 'Online · Available'
                                  : 'In a match',
                          style: TextStyle(
                            fontSize: 12,
                            color: selected
                                ? colors.onPrimaryContainer
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: colors.primary,
                  size: 24,
                )
              else if (available)
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurfaceVariant,
                )
              else
                Icon(
                  Icons.block_rounded,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchInfoRow extends StatelessWidget {
  const _MatchInfoRow({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ],
    );
  }
}
