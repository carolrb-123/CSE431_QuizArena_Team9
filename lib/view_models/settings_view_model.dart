import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App settings, saved in SharedPreferences. Every setter saves immediately.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._preferences);

  final SharedPreferences _preferences;

  static const _themeKey = 'theme_mode';
  static const _ttsKey = 'tts_enabled';
  static const _voiceInputKey = 'voice_input_enabled';
  static const _rateKey = 'speech_rate';
  static const _notificationsKey = 'notifications_enabled';
  static const _dailyKey = 'daily_reminder_enabled';
  static const _streakKey = 'streak_alert_enabled';
  static const _hourKey = 'reminder_hour';
  static const _minuteKey = 'reminder_minute';

  ThemeMode themeMode = ThemeMode.system;

  // Voice
  bool ttsEnabled = true; // read questions aloud
  bool voiceInputEnabled = true; // answer / navigate by voice
  double speechRate = 0.5; // 0.2 slow ... 1.0 fast

  // Notifications
  bool notificationsEnabled = true; // master switch
  bool dailyReminderEnabled = true;
  bool streakAlertEnabled = true;
  int reminderHour = 19;
  int reminderMinute = 0;

  void load() {
    final savedMode = _preferences.getString(_themeKey);
    themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == savedMode,
      orElse: () => ThemeMode.system,
    );
    ttsEnabled = _preferences.getBool(_ttsKey) ?? true;
    voiceInputEnabled = _preferences.getBool(_voiceInputKey) ?? true;
    speechRate = (_preferences.getDouble(_rateKey) ?? 0.5).clamp(0.2, 1.0).toDouble();
    notificationsEnabled = _preferences.getBool(_notificationsKey) ?? true;
    dailyReminderEnabled = _preferences.getBool(_dailyKey) ?? true;
    streakAlertEnabled = _preferences.getBool(_streakKey) ?? true;
    reminderHour = (_preferences.getInt(_hourKey) ?? 19).clamp(0, 23).toInt();
    reminderMinute = (_preferences.getInt(_minuteKey) ?? 0).clamp(0, 59).toInt();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _preferences.setString(_themeKey, mode.name);
  }

  Future<void> setTtsEnabled(bool value) async {
    ttsEnabled = value;
    notifyListeners();
    await _preferences.setBool(_ttsKey, value);
  }

  Future<void> setVoiceInputEnabled(bool value) async {
    voiceInputEnabled = value;
    notifyListeners();
    await _preferences.setBool(_voiceInputKey, value);
  }

  /// Live update while the slider moves (no disk write)...
  void previewSpeechRate(double rate) {
    speechRate = rate;
    notifyListeners();
  }

  /// ...and a single save when the user lets go.
  Future<void> commitSpeechRate() => _preferences.setDouble(_rateKey, speechRate);

  Future<void> setNotificationsEnabled(bool value) async {
    notificationsEnabled = value;
    notifyListeners();
    await _preferences.setBool(_notificationsKey, value);
  }

  Future<void> setDailyReminderEnabled(bool value) async {
    dailyReminderEnabled = value;
    notifyListeners();
    await _preferences.setBool(_dailyKey, value);
  }

  Future<void> setStreakAlertEnabled(bool value) async {
    streakAlertEnabled = value;
    notifyListeners();
    await _preferences.setBool(_streakKey, value);
  }

  Future<void> setReminderTime(int hour, int minute) async {
    reminderHour = hour;
    reminderMinute = minute;
    notifyListeners();
    await _preferences.setInt(_hourKey, hour);
    await _preferences.setInt(_minuteKey, minute);
  }
}
