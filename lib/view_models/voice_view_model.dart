import 'package:flutter/foundation.dart';

import '../models/voice_command.dart';
import '../services/voice_command_parser.dart';
import '../services/voice_service.dart';
import 'settings_view_model.dart';

/// The one voice API the whole app uses (provided at the root).
///
///   final voice = context.read<VoiceViewModel>();
///   await voice.readQuestion(text, options);               // read aloud
///   final cmd = await voice.listenForCommand(options: o);  // answer by voice
///   final i = await voice.listenForAnswer(o);              // shortcut: 0-3 or null
///   voice.stopSpeaking();                                  // call in dispose()
///
/// Or drop a `VoiceMicButton` into an AppBar (see voice_mic_button.dart).
class VoiceViewModel extends ChangeNotifier {
  VoiceViewModel(this._service, this._settings);

  final VoiceService _service;
  final SettingsViewModel _settings;

  VoiceStatus _status = VoiceStatus.idle;
  String _transcript = '';
  String? _lastError;
  bool _available = false;
  Future<bool>? _initializing;

  VoiceStatus get status => _status;
  String get transcript => _transcript;
  bool get isListening => _status == VoiceStatus.listening;
  bool get isSpeaking => _status == VoiceStatus.speaking;

  /// Why the last [listenForCommand] returned null (for a snackbar), or null.
  String? get lastError => _lastError;

  Future<void> init() async {
    await _ensureAvailable();
  }

  Future<bool> _ensureAvailable() async {
    if (_available) return true;
    final initialization = _initializing ??= _service.init();
    try {
      _available = await initialization;
    } finally {
      if (!_available) _initializing = null;
    }
    _status = _available ? VoiceStatus.idle : VoiceStatus.unavailable;
    notifyListeners();
    return _available;
  }

  /// Reads [text] aloud. Auto-reading respects the "Read aloud" setting;
  /// pass [force] for a button the user pressed on purpose.
  Future<void> speak(String text, {bool force = false}) async {
    if (!force && !_settings.ttsEnabled) return;
    await _service.setSpeechRate(_settings.speechRate);
    _setStatus(VoiceStatus.speaking);
    await _service.speak(text);
    if (_status == VoiceStatus.speaking) _setStatus(VoiceStatus.idle);
  }

  /// "Question. <text>. Option A: ... Option B: ..." (for the Question screen).
  Future<void> readQuestion(String question, List<String> options) {
    const letters = ['A', 'B', 'C', 'D'];
    final buffer = StringBuffer('Question. $question. ');
    for (var i = 0; i < options.length && i < letters.length; i++) {
      buffer.write('Option ${letters[i]}: ${options[i]}. ');
    }
    return speak(buffer.toString());
  }

  Future<void> stopSpeaking() async {
    await _service.stopSpeaking();
    if (_status == VoiceStatus.speaking) _setStatus(VoiceStatus.idle);
  }

  /// Listens once and parses the result. Returns null if nothing usable was
  /// heard; check [lastError] to explain why.
  Future<VoiceCommand?> listenForCommand({
    List<String> options = const [],
  }) async {
    _lastError = null;
    if (!_settings.voiceInputEnabled) {
      _lastError = 'Voice input is turned off in Settings.';
      notifyListeners();
      return null;
    }
    if (!await _ensureAvailable()) {
      _lastError =
          'Voice input is unavailable. Check microphone permission and speech recognition settings.';
      notifyListeners();
      return null;
    }
    await _service.stopSpeaking();
    _transcript = '';
    _setStatus(VoiceStatus.listening);
    final text = await _service.listenOnce(onPartial: (t) {
      _transcript = t;
      notifyListeners();
    });
    _setStatus(VoiceStatus.idle);
    if (text == null || text.trim().isEmpty) return null;
    return VoiceCommandParser.parse(text, options: options);
  }

  /// Shortcut for the Question screen: returns the chosen option (0-3), or
  /// null if the player said something that is not an answer.
  Future<int?> listenForAnswer(List<String> options) async {
    final cmd = await listenForCommand(options: options);
    return cmd?.type == VoiceCommandType.answer ? cmd!.answerIndex : null;
  }

  Future<void> cancelListening() async {
    await _service.cancelListening();
    _setStatus(VoiceStatus.idle);
  }

  void _setStatus(VoiceStatus s) {
    _status = s;
    notifyListeners();
  }
}
