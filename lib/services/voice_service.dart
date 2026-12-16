import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Wraps text-to-speech and speech recognition behind one small API.
/// Everything is try/catch-wrapped: emulators often lack a speech engine and
/// the app must keep working without voice.
class VoiceService {
  VoiceService({FlutterTts? tts, SpeechToText? stt})
      : _tts = tts ?? FlutterTts(),
        _stt = stt ?? SpeechToText();

  final FlutterTts _tts;
  final SpeechToText _stt;

  bool _sttReady = false;
  String _lastWords = '';
  Completer<String?>? _listening;

  /// Prepares TTS and STT. Returns true if speech recognition is available.
  Future<bool> init() async {
  try {
    await _tts.setLanguage('en-US');
    await _tts.setPitch(1.0);
    await _tts.awaitSpeakCompletion(true);
  } catch (e) {
    print('TTS initialization failed: $e');
  }

  try {
    _sttReady = await _stt.initialize(
      debugLogging: true,
      onStatus: (status) {
        print('STT status: $status');

        if (status == 'done' || status == 'notListening') {
          _finish();
        }
      },
      onError: (error) {
        print('STT error: ${error.errorMsg}');
        _finish();
      },
    );

    print('STT available: $_sttReady');
  } catch (e, stack) {
    print('STT initialization exception: $e');
    print(stack);
    _sttReady = false;
  }

  return _sttReady;
}

  Future<void> setSpeechRate(double rate) async {
    try {
      await _tts.setSpeechRate(rate);
    } catch (_) {}
  }

  /// Reads [text] aloud. Completes when finished or interrupted.
  Future<void> speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Listens once; returns the recognised phrase (null if nothing was heard).
  /// [onPartial] receives live text for the UI.
  Future<String?> listenOnce({void Function(String text)? onPartial}) async {
    if (!_sttReady) return null;
    await cancelListening();
    _lastWords = '';
    final completer = Completer<String?>();
    _listening = completer;
    try {
      await _stt.listen(
        onResult: (result) {
          _lastWords = result.recognizedWords;
          onPartial?.call(_lastWords);
          if (result.finalResult) _finish();
        },
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 2),
      );
    } catch (_) {
      _finish();
    }
    return completer.future.timeout(
      const Duration(seconds: 14),
      onTimeout: () {
        _stt.stop();
        return _lastWords.isEmpty ? null : _lastWords;
      },
    );
  }

  Future<void> cancelListening() async {
    try {
      await _stt.cancel();
    } catch (_) {}
    _finish();
  }

  void _finish() {
    final c = _listening;
    if (c != null && !c.isCompleted) {
      c.complete(_lastWords.trim().isEmpty ? null : _lastWords);
    }
    _listening = null;
  }
}
