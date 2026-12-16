
import '../models/voice_command.dart';

abstract final class VoiceCommandParser {
  static const _letters = <String, int>{
    'a': 0, 'ay': 0, 'eh': 0, 'one': 0, '1': 0,
    'b': 1, 'be': 1, 'bee': 1, 'two': 1, '2': 1,
    'c': 2, 'see': 2, 'sea': 2, 'three': 2, '3': 2,
    'd': 3, 'dee': 3, 'four': 3, '4': 3,
  };

  static const _fillers = <String>{
    'option', 'answer', 'letter', 'choice', 'number',
    'is', 'the', 'its', 'it', 'i', 'choose', 'pick',
    'select', 'my', 'go', 'with', 'final', 'please',
  };

  static VoiceCommand parse(
    String raw, {
    List<String> options = const [],
  }) {
    final text = _normalize(raw);

    VoiceCommand make(
      VoiceCommandType type, {
      int? index,
      VoiceTarget? target,
    }) {
      return VoiceCommand(
        type: type,
        rawText: raw,
        answerIndex: index,
        target: target,
      );
    }

    if (text.isEmpty) {
      return make(VoiceCommandType.unknown);
    }

    if (_hasAny(text, ['fifty fifty', '50 50', '5050'])) {
      return make(VoiceCommandType.lifelineFiftyFifty);
    }

    if (_hasAny(text, ['skip'])) {
      return make(VoiceCommandType.lifelineSkip);
    }

    if (_hasAny(text, ['repeat', 'again', 'read it', 'read the question'])) {
      return make(VoiceCommandType.repeatQuestion);
    }

    if (_hasAny(text, ['stop', 'quiet', 'silence', 'cancel'])) {
      return make(VoiceCommandType.stopReading);
    }

    // First check whether the complete spoken phrase exactly matches
    // one of the available answer options.
    final optionIndex = _matchOption(text, options);

    if (optionIndex != null) {
      return make(VoiceCommandType.answer, index: optionIndex);
    }

    // Then check letter-based answers such as "B" or "Option B".
    final letter = _letters[_stripFillers(text)];

    if (letter != null && letter < options.length) {
      return make(VoiceCommandType.answer, index: letter);
    }

    final target = _matchTarget(text);

    if (target != null) {
      return make(VoiceCommandType.navigate, target: target);
    }

    return make(VoiceCommandType.unknown);
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _stripFillers(String text) {
    return text
        .split(' ')
        .where((word) => !_fillers.contains(word))
        .join(' ');
  }

  static bool _hasAny(String text, List<String> phrases) {
    return phrases.any(
      (phrase) => RegExp('\\b${RegExp.escape(phrase)}\\b').hasMatch(text),
    );
  }

  /// Only accepts an exact, unique option-text match.
  /// Similarity guessing is intentionally disabled for game answers.
  static int? _matchOption(String text, List<String> options) {
    if (options.isEmpty) return null;

    final query = _stripFillers(text);

    if (query.isEmpty) return null;

    final matches = <int>[];

    for (var i = 0; i < options.length; i++) {
      final option = _normalize(options[i]);

      if (option.isNotEmpty && option == query) {
        matches.add(i);
      }
    }

    return matches.length == 1 ? matches.first : null;
  }

  static VoiceTarget? _matchTarget(String text) {
    if (_hasAny(text, ['settings', 'setting', 'preferences'])) {
      return VoiceTarget.settings;
    }

    if (_hasAny(text, [
      'leaderboard',
      'leaderboards',
      'ranking',
      'rankings',
      'ranks',
    ])) {
      return VoiceTarget.leaderboards;
    }

    if (_hasAny(text, ['profile', 'account'])) {
      return VoiceTarget.profile;
    }

    if (_hasAny(text, ['pack', 'packs'])) {
      return VoiceTarget.packs;
    }

    if (_hasAny(text, ['home', 'menu', 'daily'])) {
      return VoiceTarget.home;
    }

    if (_hasAny(text, ['pass'])) {
      return VoiceTarget.passAndPlay;
    }

    if (_hasAny(text, ['challenge', 'challenges', 'friend', 'friends'])) {
      return VoiceTarget.challenge;
    }

    if (_hasAny(text, ['play', 'solo', 'start', 'game'])) {
      return VoiceTarget.soloGame;
    }

    return null;
  }
}
