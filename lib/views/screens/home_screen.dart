
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/home_data.dart';
import '../../view_models/auth_view_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const data = HomeData(
      category: 'Science & Nature',
      questionCount: 10,
      bonusPoints: 50,
      currentStreak: 4,
      bestStreak: 9,
      last7Days: [true, true, false, true, false, true, true],
    );

    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final auth = context.watch<AuthViewModel>();
    final user = auth.user;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // Game mode card with improved spacing and title wrapping.
    Widget modeCard(
      String title,
      String subtitle,
      IconData icon,
      Color background,
      Color foreground, {
      VoidCallback? onTap,
    }) {
      final isQuestionPacks = title == 'Question packs';

      return Card(
        margin: EdgeInsets.zero,
        color: background,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap ?? () {},
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Keep the original icon size, but move it slightly upward.
                Transform.translate(
                  offset: const Offset(0, -4),
                  child: Icon(
                    icon,
                    size: 23,
                    color: foreground,
                  ),
                ),

                // Reduced spacing between the icon and title.
                const SizedBox(height: 3),

                Text(
                  title,
                  style: text.titleMedium?.copyWith(
                    color: foreground,
                    fontSize: 14,
                    height: 1.1,
                  ),
                  maxLines: isQuestionPacks ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 2),

                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(
                    color: foreground,
                    fontSize: 11,
                    height: 1.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Arena'),
        actions: [
          IconButton(
            tooltip: 'Leaderboards',
            onPressed: () => context.push('/leaderboards'),
            icon: const Icon(Icons.leaderboard_outlined),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Welcome message
          Text(
            'Welcome, ${user?.displayName ?? (auth.isGuest ? 'Guest' : 'Player')}',
            style: text.headlineMedium,
          ),

          const SizedBox(height: 20),

          // Daily challenge card
          Card(
            color: colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.today_rounded,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'DAILY CHALLENGE',
                        style: text.labelLarge?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    data.category,
                    style: text.headlineSmall?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '${data.questionCount} questions · '
                    '${data.bonusPoints} bonus points',
                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                    ),
                  ),

                  const SizedBox(height: 16),

                  FilledButton.icon(
                    // Daily challenge is outside the current gameplay scope.
                    onPressed: () {},
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play daily challenge'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Streak card
          Card(
            color: colors.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 34,
                        color: colors.onTertiaryContainer,
                      ),
                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${data.currentStreak}-day streak',
                              style: text.titleLarge?.copyWith(
                                color: colors.onTertiaryContainer,
                              ),
                            ),
                            Text(
                              'Best: ${data.bestStreak} days',
                              style: TextStyle(
                                color: colors.onTertiaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < data.last7Days.length; i++)
                        Column(
                          children: [
                            Text(
                              weekdays[i],
                              style: TextStyle(
                                color: colors.onTertiaryContainer,
                              ),
                            ),
                            const SizedBox(height: 6),
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: data.last7Days[i]
                                  ? colors.tertiary
                                  : colors.surface,
                              child: data.last7Days[i]
                                  ? Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: colors.onTertiary,
                              )
                                  : null,
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Game mode heading
          Text(
            'Choose a game mode',
            style: text.titleLarge,
          ),

          const SizedBox(height: 12),

          // Game mode cards
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: 125,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              switch (index) {
                case 0:
                  // Solo mode
                  return modeCard(
                    'Solo',
                    'Beat the clock',
                    Icons.person_rounded,
                    colors.primaryContainer,
                    colors.onPrimaryContainer,
                    onTap: () {
                      context.push('/game-setup/solo');
                    },
                  );

                case 1:
                  // Pass and Play mode
                  return modeCard(
                    'Pass & play',
                    'Share one device',
                    Icons.groups_rounded,
                    colors.secondaryContainer,
                    colors.onSecondaryContainer,
                    onTap: () {
                      context.push('/game-setup/pass-and-play');
                    },
                  );

                case 2:
                  // Challenge mode
                  return modeCard(
                    'Challenge',
                    'Play with a friend',
                    Icons.bolt_rounded,
                    colors.tertiaryContainer,
                    colors.onTertiaryContainer,
                    onTap: () {
                      context.push('/challenge');
                    },
                  );

                default:
                  // Question packs
                  return modeCard(
                    'Question packs',
                    'Pick a topic',
                    Icons.extension_rounded,
                    colors.surfaceContainerHigh,
                    colors.onSurface,
                    onTap: () => context.push('/packs'),
                  );
              }
            },
          ),
        ],
      ),
    );
  }
}