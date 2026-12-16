import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/voice_command.dart';
import '../../view_models/voice_view_model.dart';

/// Routes opened by voice. Adjust to match your router.
abstract final class VoiceRoutes {
  static const home = '/home';
  static const leaderboards = '/leaderboards';
  static const profile = '/profile';
  static const settings = '/settings';
  static const packs = '/packs';
  static const challenge = '/challenge';
  static const solo = '/game-setup/solo';
  static const passAndPlay = '/game-setup/pass-and-play';

  static String of(VoiceTarget t) => switch (t) {
        VoiceTarget.home => home,
        VoiceTarget.leaderboards => leaderboards,
        VoiceTarget.profile => profile,
        VoiceTarget.settings => settings,
        VoiceTarget.packs => packs,
        VoiceTarget.challenge => challenge,
        VoiceTarget.soloGame => solo,
        VoiceTarget.passAndPlay => passAndPlay,
      };
}

/// Drop-in microphone button for any AppBar.
///
/// - Main screens:  `actions: [const VoiceMicButton()]`  (says "open settings")
/// - Question screen: `VoiceMicButton(options: answers, onCommand: (cmd) { ... })`
class VoiceMicButton extends StatelessWidget {
  const VoiceMicButton({super.key, this.options = const [], this.onCommand});

  /// Answer texts, so spoken answers ("Paris") can be matched.
  final List<String> options;

  /// Handles the command. If null, navigation commands open their screen.
  final ValueChanged<VoiceCommand>? onCommand;

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceViewModel>();
    return IconButton(
      tooltip: voice.isListening ? 'Stop listening' : 'Voice command',
      icon: Icon(voice.isListening ? Icons.graphic_eq_rounded : Icons.mic_none_rounded),
      onPressed: voice.isListening ? voice.cancelListening : () => _listen(context),
    );
  }

  Future<void> _listen(BuildContext context) async {
    // Take everything needed from context before the first await.
    final voice = context.read<VoiceViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final router = GoRouter.of(context);

    var sheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const _ListeningSheet(),
    ).whenComplete(() {
      sheetOpen = false; // user dismissed it: stop the microphone too
      if (voice.isListening) voice.cancelListening();
    });

    final cmd = await voice.listenForCommand(options: options);
    if (sheetOpen && navigator.mounted) navigator.pop();

    if (cmd == null || cmd.type == VoiceCommandType.unknown) {
      messenger.showSnackBar(SnackBar(
        content: Text(voice.lastError ?? 'Did not catch that. Try "open settings".'),
      ));
      return;
    }
    if (onCommand != null) {
      onCommand!(cmd);
    } else if (cmd.type == VoiceCommandType.navigate && cmd.target != null) {
      final route = VoiceRoutes.of(cmd.target!);
      cmd.target == VoiceTarget.home ? router.go(route) : router.push(route);
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text('Heard "${cmd.rawText}". Try "open leaderboard".')),
      );
    }
  }
}

/// Speaker button: reads [text] aloud, tap again to stop.
class VoiceReadButton extends StatelessWidget {
  const VoiceReadButton({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceViewModel>();
    return IconButton(
      tooltip: voice.isSpeaking ? 'Stop reading' : 'Read aloud',
      icon: Icon(voice.isSpeaking ? Icons.stop_circle_outlined : Icons.volume_up_rounded),
      onPressed: voice.isSpeaking
          ? voice.stopSpeaking
          : () => voice.speak(text, force: true),
    );
  }
}

class _ListeningSheet extends StatelessWidget {
  const _ListeningSheet();

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceViewModel>();
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: colors.primaryContainer,
              child: Icon(Icons.mic_rounded, size: 32, color: colors.onPrimaryContainer),
            ),
            const SizedBox(height: 16),
            Text(
              voice.transcript.isEmpty ? 'Listening...' : voice.transcript,
              style: text.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Try "open settings" or "show leaderboard"',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
