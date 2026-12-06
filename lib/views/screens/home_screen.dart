import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/home_data.dart';
import '../../view_models/auth_view_model.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: Replace this sample with challenge and streak data from the backend.
    const data = HomeData(
      category: 'Science & Nature',
      questionCount: 10,
      bonusPoints: 50,
      currentStreak: 4,
    );
    final user = context.watch<AuthViewModel>().user;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Arena'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Welcome, ${user?.displayName ?? 'Player'}',
            style: text.headlineMedium,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DAILY CHALLENGE', style: text.labelLarge),
                  const SizedBox(height: 12),
                  Text(data.category, style: text.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    '${data.questionCount} questions · ${data.bonusPoints} bonus points',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    // TODO: Connect this button to the quiz flow.
                    onPressed: () {},
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.local_fire_department_rounded,
                color: colors.tertiary,
              ),
              title: const Text('Current streak'),
              subtitle: Text('${data.currentStreak} days'),
            ),
          ),
          const SizedBox(height: 24),
          Text('More coming soon', style: text.titleLarge),
          const SizedBox(height: 8),
          // TODO: Add game modes and question packs when those features are ready.
          const Text(
            'Game modes, question packs and leaderboards will appear here.',
          ),
        ],
      ),
    );
  }
}
