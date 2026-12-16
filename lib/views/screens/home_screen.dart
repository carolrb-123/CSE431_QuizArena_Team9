import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/home_data.dart';
import '../../core/utils/daily_challenge_picker.dart';
import '../../view_models/auth_view_model.dart';
import '../../view_models/home_view_model.dart';
import '../../view_models/pack_view_model.dart';
import '../../view_models/notification_view_model.dart';
import '../widgets/voice_mic_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
      final packs = context.read<PackViewModel>();
      if (packs.sharedPacks.isEmpty) packs.fetchSharedPacks();
      // App was opened by tapping a notification: go to its screen.
      final route = context.read<NotificationViewModel>().takePendingRoute();
      if (route != null) context.push(route);
    });
  }

  // One place that decides the player id (Firebase uid, or 'guest').
  String get _playerId => context.read<AuthViewModel>().user?.uid ?? 'guest';

  Future<void> _load() => context.read<HomeViewModel>().load(_playerId);

  /// Opens a screen, then refreshes Home when the player comes back.
  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeViewModel>();
    final auth = context.watch<AuthViewModel>();
    final user = auth.user;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final data = home.data;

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
                Transform.translate(
                  offset: const Offset(0, -4),
                  child: Icon(icon, size: 23, color: foreground),
                ),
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

    Widget dailyCard(HomeData d) => Card(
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
                    const Spacer(),
                    VoiceReadButton(text: HomeViewModel.challengeSpeech(d)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  d.category?.name ?? 'Category unavailable',
                  style: text.headlineSmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  d.category == null
                      ? 'Connect to load today’s category.'
                      : '${DailyChallengePicker.questionCount} questions · '
                          '${DailyChallengePicker.difficulty.name} difficulty',
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: d.completedToday
                      ? null
                      : d.category == null ? _load : () => _open('/game-setup/solo?daily=true'),
                  icon: Icon(d.completedToday
                      ? Icons.check_circle_rounded
                      : Icons.play_arrow_rounded),
                  label: Text(d.completedToday
                      ? 'Completed today'
                      : d.category == null ? 'Retry' : 'Play daily challenge'),
                ),
              ],
            ),
          ),
        );

    Widget streakCard(HomeData d) {
      final labels = HomeData.dayLabels(DateTime.now());
      return Card(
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
                          '${d.currentStreak}-day streak',
                          style: text.titleLarge?.copyWith(
                            color: colors.onTertiaryContainer,
                          ),
                        ),
                        Text(
                          'Best: ${d.bestStreak} days',
                          style: TextStyle(color: colors.onTertiaryContainer),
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
                  for (var i = 0; i < d.last7Days.length; i++)
                    Column(
                      children: [
                        Text(
                          labels[i],
                          style: TextStyle(color: colors.onTertiaryContainer),
                        ),
                        const SizedBox(height: 6),
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: d.last7Days[i]
                              ? colors.tertiary
                              : colors.surface,
                          child: d.last7Days[i]
                              ? Icon(Icons.check_rounded,
                                  size: 18, color: colors.onTertiary)
                              : null,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    Widget body;
    if (data == null) {
      body = Center(
        child: home.error != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(home.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
            : const CircularProgressIndicator(),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Welcome, ${user?.displayName ?? (auth.isGuest ? 'Guest' : 'Player')}',
              style: text.headlineMedium,
            ),
            const SizedBox(height: 20),
            dailyCard(data),
            const SizedBox(height: 16),
            streakCard(data),
            const SizedBox(height: 24),
            Text('Choose a game mode', style: text.titleLarge),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 125,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemBuilder: (context, index) {
                switch (index) {
                  case 0:
                    return modeCard(
                      'Solo',
                      'Beat the clock',
                      Icons.person_rounded,
                      colors.primaryContainer,
                      colors.onPrimaryContainer,
                      onTap: () => _open('/game-setup/solo'),
                    );
                  case 1:
                    return modeCard(
                      'Pass & play',
                      'Share one device',
                      Icons.groups_rounded,
                      colors.secondaryContainer,
                      colors.onSecondaryContainer,
                      onTap: () => _open('/game-setup/pass-and-play'),
                    );
                  case 2:
                    return modeCard(
                      'Challenge',
                      'Play with a friend',
                      Icons.bolt_rounded,
                      colors.tertiaryContainer,
                      colors.onTertiaryContainer,
                      onTap: () => _open('/challenge'),
                    );
                  default:
                    return modeCard(
                      'Question packs',
                      'Pick a topic',
                      Icons.extension_rounded,
                      colors.surfaceContainerHigh,
                      colors.onSurface,
                      onTap: () => _open('/packs'),
                    );
                }
              },
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Arena'),
        actions: [
          const VoiceMicButton(),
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
      body: body,
    );
  }
}
