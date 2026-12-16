import '../models/voice_command.dart';

/// Turns recognised speech into a [VoiceCommand]. Pure Dart, unit-tested.
///
/// Pass [options] (the answer texts) on the Question screen so spoken answer
/// text ("Paris") is matched as well as letters ("option B").
abstract final class VoiceCommandParser {
  static const _letters = <String, int>{
    'a': 0, 'ay': 0, 'eh': 0, 'one': 0, '1': 0,
    'b': 1, 'be': 1, 'bee': 1, 'two': 1, '2': 1,
    'c': 2, 'see': 2, 'sea': 2, 'three': 2, '3': 2,
    'd': 3, 'dee': 3, 'four': 3, '4': 3,
  };

  static const _fillers = <String>{
    'option', 'answer', 'letter', 'choice', 'number', 'is', 'the', 'its',
    'it', 'i', 'choose', 'pick', 'select', 'my', 'go', 'with', 'final',
    'please',
  };

  static VoiceCommand parse(String raw, {List<String> options = const []}) {
    final text = _normalize(raw);
    VoiceCommand make(VoiceCommandType t, {int? index, VoiceTarget? target}) =>
        VoiceCommand(type: t, rawText: raw, answerIndex: index, target: target);

    if (text.isEmpty) return make(VoiceCommandType.unknown);

    // Lifelines and playback controls
    if (_hasAny(text, ['fifty fifty', '50 50', '5050'])) {
      return make(VoiceCommandType.lifelineFiftyFifty);
    }
    if (_hasAny(text, ['skip'])) return make(VoiceCommandType.lifelineSkip);
    if (_hasAny(text, ['repeat', 'again', 'read it', 'read the question'])) {
      return make(VoiceCommandType.repeatQuestion);
    }
    if (_hasAny(text, ['stop', 'quiet', 'silence', 'cancel'])) {
      return make(VoiceCommandType.stopReading);
    }

    // Answers: by letter, then by answer text
    final letter = _letters[_stripFillers(text)];
    if (letter != null) return make(VoiceCommandType.answer, index: letter);
    final byText = _matchOption(text, options);
    if (byText != null) return make(VoiceCommandType.answer, index: byText);

    // Navigation
    final target = _matchTarget(text);
    if (target != null) return make(VoiceCommandType.navigate, target: target);

    return make(VoiceCommandType.unknown);
  }

  static String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _stripFillers(String text) =>
      text.split(' ').where((w) => !_fillers.contains(w)).join(' ');

  static bool _hasAny(String text, List<String> phrases) =>
      phrases.any((p) => RegExp('\\b$p\\b').hasMatch(text));

  static int? _matchOption(String text, List<String> options) {
    final query = _stripFillers(text);
    if (query.isEmpty || options.isEmpty) return null;
    int? best;
    var bestScore = 0.0;
    for (var i = 0; i < options.length; i++) {
      final option = _normalize(options[i]);
      if (option.isEmpty) continue;
      final score = _similarity(query, option);
      if (score > bestScore) {
        bestScore = score;
        best = i;
      }
    }
    return bestScore >= 0.6 ? best : null;
  }

  /// 1.0 exact, 0.9 one contains the other, otherwise word overlap (Jaccard).
  static double _similarity(String a, String b) {
    if (a == b) return 1;
    if (a.length >= 3 && b.contains(a)) return 0.9;
    if (b.length >= 3 && a.contains(b)) return 0.9;
    final ta = a.split(' ').toSet();
    final tb = b.split(' ').toSet();
    final union = ta.union(tb).length;
    return union == 0 ? 0 : ta.intersection(tb).length / union;
  }

  static VoiceTarget? _matchTarget(String t) {
    if (_hasAny(t, ['settings', 'setting', 'preferences'])) {
      return VoiceTarget.settings;
    }
    if (_hasAny(t, ['leaderboard', 'leaderboards', 'ranking', 'rankings', 'ranks'])) {
      return VoiceTarget.leaderboards;
    }
    if (_hasAny(t, ['profile', 'account'])) return VoiceTarget.profile;
    if (_hasAny(t, ['pack', 'packs'])) return VoiceTarget.packs;
    if (_hasAny(t, ['home', 'menu', 'daily'])) return VoiceTarget.home;
    if (_hasAny(t, ['pass'])) return VoiceTarget.passAndPlay;
    if (_hasAny(t, ['challenge', 'challenges', 'friend', 'friends'])) {
      return VoiceTarget.challenge;
    }
    if (_hasAny(t, ['play', 'solo', 'start', 'game'])) return VoiceTarget.soloGame;
    return null;
  }
}
