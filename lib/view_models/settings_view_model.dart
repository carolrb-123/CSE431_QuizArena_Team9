import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._preferences);

  final SharedPreferences _preferences;
  ThemeMode themeMode = ThemeMode.system;

  void load() {
    final savedMode = _preferences.getString('theme_mode');
    themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == savedMode,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _preferences.setString('theme_mode', mode.name);
  }
}
