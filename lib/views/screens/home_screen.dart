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

    Widget modeCard(
        String title,
        String subtitle,
        IconData icon,
        Color background,
        Color foreground, {
          VoidCallback? onTap,
        }) {
      return Card(
        color: background,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap ?? () {},
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 30, color: foreground),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.titleMedium?.copyWith(color: foreground),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(color: foreground),
                    ),
                  ],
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
          Text(
            'Welcome, ${user?.displayName ?? (auth.isGuest ? 'Guest' : 'Player')}',
            style: text.headlineMedium,
          ),
          const SizedBox(height: 20),
          Card(
            color: colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.today_rounded, color: colors.primary),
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
                    '${data.questionCount} questions · ${data.bonusPoints} bonus points',
                    style: TextStyle(color: colors.onPrimaryContainer),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play daily challenge'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
          Text('Choose a game mode', style: text.titleLarge),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.15,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              modeCard(
                'Solo',
                'Beat the clock',
                Icons.person_rounded,
                colors.primaryContainer,
                colors.onPrimaryContainer,
              ),
              modeCard(
                'Pass & play',
                'Share one device',
                Icons.groups_rounded,
                colors.secondaryContainer,
                colors.onSecondaryContainer,
              ),
              modeCard(
                'Challenge',
                'Play with a friend',
                Icons.bolt_rounded,
                colors.tertiaryContainer,
                colors.onTertiaryContainer,
              ),
              modeCard(
                'Question packs',
                'Pick a topic',
                Icons.extension_rounded,
                colors.surfaceContainerHigh,
                colors.onSurface,
                onTap: () => context.push('/packs'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}