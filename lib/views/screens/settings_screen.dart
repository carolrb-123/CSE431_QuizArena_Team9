import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../view_models/auth_view_model.dart';
import '../../view_models/notification_view_model.dart';
import '../../view_models/settings_view_model.dart';
import '../../view_models/voice_view_model.dart';
import '../widgets/voice_mic_button.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.user;
    final settings = context.watch<SettingsViewModel>();
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final reminderTime = TimeOfDay(
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: const [VoiceMicButton()],
      ),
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
          Text('Appearance', style: text.titleLarge),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (modes) => settings.setThemeMode(modes.first),
          ),

          // ---- Voice ----
          const SizedBox(height: 24),
          Text('Voice', style: text.titleLarge),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Read questions aloud'),
            value: settings.ttsEnabled,
            onChanged: settings.setTtsEnabled,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Voice commands and answers'),
            value: settings.voiceInputEnabled,
            onChanged: settings.setVoiceInputEnabled,
          ),
          Text('Speech speed', style: text.bodyMedium),
          Slider(
            value: settings.speechRate,
            min: 0.2,
            max: 1.0,
            divisions: 8,
            onChanged: settings.previewSpeechRate,
            onChangeEnd: (_) => settings.commitSpeechRate(),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => context
                  .read<VoiceViewModel>()
                  .speak('Ready for a quiz?', force: true),
              icon: const Icon(Icons.volume_up_rounded),
              label: const Text('Try it'),
            ),
          ),

          // ---- Notifications ----
          const SizedBox(height: 24),
          Text('Notifications', style: text.titleLarge),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable notifications'),
            subtitle: const Text('Challenges, results and reminders'),
            value: settings.notificationsEnabled,
            onChanged: (value) async {
              final messenger = ScaffoldMessenger.of(context);
              final notifications = context.read<NotificationViewModel>();
              await settings.setNotificationsEnabled(value);
              if (!value) return;
              final allowed = await notifications.requestPermission();
              if (!allowed) {
                messenger.showSnackBar(const SnackBar(
                  content: Text('Allow notifications for Quiz Arena in system settings.'),
                ));
              }
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Daily challenge reminder'),
            value: settings.dailyReminderEnabled,
            onChanged:
                settings.notificationsEnabled ? settings.setDailyReminderEnabled : null,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: settings.notificationsEnabled && settings.dailyReminderEnabled,
            leading: const Icon(Icons.schedule_rounded),
            title: const Text('Reminder time'),
            trailing: Text(reminderTime.format(context)),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: reminderTime,
              );
              if (picked != null) {
                await settings.setReminderTime(picked.hour, picked.minute);
              }
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Streak alert'),
            subtitle: const Text('Warns you in the evening if your streak is about to end'),
            value: settings.streakAlertEnabled,
            onChanged:
                settings.notificationsEnabled ? settings.setStreakAlertEnabled : null,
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
