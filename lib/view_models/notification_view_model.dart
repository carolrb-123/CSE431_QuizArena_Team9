import 'package:flutter/foundation.dart';

import '../services/notification_service.dart';
import 'settings_view_model.dart';

/// Decides WHEN to notify, based on Settings and the player's streak.
///
/// Four notification types (project spec):
///  1. friend sends a challenge   -> notifyChallengeReceived()  (Person 5 calls it)
///  2. challenge result is ready  -> notifyChallengeResult()    (Person 5 calls it)
///  3. daily challenge reminder   -> scheduled by this class (next 14 days)
///  4. streak about to end        -> scheduled by this class (tonight, if not played)
///
/// Reminders are re-planned every time Home loads and whenever settings change.
class NotificationViewModel extends ChangeNotifier {
  NotificationViewModel(this._service, this._settings) {
    _settings.addListener(_onSettingsChanged);
  }

  final NotificationService _service;
  final SettingsViewModel _settings;

  // Latest facts from Home (set by HomeViewModel).
  bool _hasHomeData = false;
  int _streak = 0;
  bool _playedToday = false;
  bool _dailyDone = false;

  String? _lastPlan; // avoids re-scheduling when nothing relevant changed

  static const streakAlertHour = 21;

  Future<void> init() async {
    await _service.init();
    if (_settings.notificationsEnabled) await _service.requestPermission();
    _lastPlan = null;
    await _plan();
  }

  /// Wire taps to the app router: `vm.attachRouter((r) => router.push(r))`.
  void attachRouter(void Function(String route) open) => _service.onRoute = open;

  /// Route of the notification that launched the app (Home opens it once).
  String? takePendingRoute() => _service.takePendingRoute();

  Future<bool> requestPermission() => _service.requestPermission();

  /// Called by HomeViewModel after each load.
  Future<void> updateFromHome({
    required int streak,
    required bool playedToday,
    required bool dailyCompleted,
  }) {
    _hasHomeData = true;
    _streak = streak;
    _playedToday = playedToday;
    _dailyDone = dailyCompleted;
    return _plan();
  }

  // ---- Event notifications (called by the challenge feature) ----

  Future<void> notifyChallengeReceived({
    required String fromName,
    required String challengeId,
  }) async {
    if (!_settings.notificationsEnabled) return;
    await _service.showNow(
      id: _idFor('received', challengeId),
      title: 'New challenge from $fromName',
      body: 'Open Quiz Arena to beat their score.',
      route: _challengeRoute(challengeId),
    );
  }

  Future<void> notifyChallengeResult({
    required String opponentName,
    required String challengeId,
  }) async {
    if (!_settings.notificationsEnabled) return;
    await _service.showNow(
      id: _idFor('result', challengeId),
      title: 'Your challenge result is ready',
      body: 'See how you did against $opponentName.',
      route: _challengeRoute(challengeId),
    );
  }

  // ---- Planning ----

  void _onSettingsChanged() => _plan();

  // Plans run one after another, so a quick series of setting changes can
  // never interleave "cancel" and "schedule" calls.
  Future<void> _queue = Future<void>.value();

  Future<void> _plan() {
    final next = _queue.then((_) => _runPlan());
    _queue = next.catchError((_) {});
    return next;
  }

  Future<void> _runPlan() async {
    final s = _settings;
    final signature = [
      s.notificationsEnabled,
      s.dailyReminderEnabled,
      s.streakAlertEnabled,
      s.reminderHour,
      s.reminderMinute,
      _hasHomeData,
      _streak,
      _playedToday,
      _dailyDone,
    ].join('|');
    if (signature == _lastPlan) return;
    _lastPlan = signature;

    // Start from a clean slate, then schedule what is currently wanted.
    await _service.cancelDailyReminders();
    await _service.cancel(NotificationService.streakAlertId);
    if (!s.notificationsEnabled) return;

    final now = DateTime.now();

    if (s.dailyReminderEnabled) {
      for (var i = 0; i < NotificationService.dailyDays; i++) {
        if (i == 0 && _dailyDone) continue; // already played today's challenge
        await _service.schedule(
          id: NotificationService.dailyBaseId + i,
          title: 'Your daily challenge is ready',
          body: 'Take a few minutes to keep your streak going.',
          when: DateTime(now.year, now.month, now.day + i, s.reminderHour, s.reminderMinute),
          route: '/home',
        );
      }
    }

    if (s.streakAlertEnabled && _hasHomeData && _streak > 0 && !_playedToday) {
      await _service.schedule(
        id: NotificationService.streakAlertId,
        title: 'Your $_streak-day streak ends tonight',
        body: 'Play one quiz before midnight to keep it.',
        when: DateTime(now.year, now.month, now.day, streakAlertHour),
        route: '/home',
      );
    }
  }

  String _challengeRoute(String id) =>
      Uri(path: '/challenge', queryParameters: {'id': id}).toString();

  /// Stable 31-bit id per (kind, challenge), clear of the reminder id ranges.
  int _idFor(String kind, String key) =>
      1000 + ('$kind:$key'.hashCode & 0x3fffffff) % 1000000000;

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
