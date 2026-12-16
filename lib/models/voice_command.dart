/// What the voice layer understood from the player's speech.
enum VoiceCommandType {
  answer,
  lifelineFiftyFifty,
  lifelineSkip,
  repeatQuestion,
  stopReading,
  navigate,
  unknown,
}

/// Screens that can be opened by voice.
enum VoiceTarget {
  home,
  leaderboards,
  profile,
  settings,
  packs,
  challenge,
  soloGame,
  passAndPlay,
}

/// State of the microphone / speaker, used by the UI.
enum VoiceStatus { idle, listening, speaking, unavailable }

class VoiceCommand {
  const VoiceCommand({
    required this.type,
    required this.rawText,
    this.answerIndex,
    this.target,
  });

  final VoiceCommandType type;
  final String rawText;

  /// 0-3 for [VoiceCommandType.answer] (A-D).
  final int? answerIndex;

  /// Destination for [VoiceCommandType.navigate].
  final VoiceTarget? target;
}
