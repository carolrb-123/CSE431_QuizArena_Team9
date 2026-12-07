import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../view_models/auth_view_model.dart';
import '../../view_models/settings_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.user;
    final settings = context.watch<SettingsViewModel>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            color: colors.primaryContainer,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                child: Text(
                  (user?.displayName?.isNotEmpty ?? false)
                      ? user!.displayName![0].toUpperCase()
                      : '?',
                ),
              ),
              title: Text(
                user?.displayName ?? (auth.isGuest ? 'Guest' : 'Player'),
              ),
              subtitle: Text(user?.email ?? (auth.isGuest ? 'Guest mode' : '')),
            ),
          ),
          const SizedBox(height: 24),
          Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (modes) {
              settings.setThemeMode(modes.first);
            },
          ),
          const SizedBox(height: 24),
          Text('Coming later', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          // TODO: Add voice controls when voice features are implemented.
          const ListTile(
            leading: Icon(Icons.mic_none_rounded),
            title: Text('Voice settings'),
            subtitle: Text('Not available yet'),
          ),
          // TODO: Connect notification preferences to notification support.
          const ListTile(
            leading: Icon(Icons.notifications_none_rounded),
            title: Text('Notifications'),
            subtitle: Text('Not available yet'),
          ),
          const SizedBox(height: 24),
          if (auth.error != null) ...[
            Text(auth.error!, style: TextStyle(color: colors.error)),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: auth.isBusy
                ? null
                : () async {
                    await auth.signOut();
                  },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
