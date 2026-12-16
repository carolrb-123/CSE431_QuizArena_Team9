import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Thin wrapper over flutter_local_notifications (Spark plan: no push server,
/// so everything is local). Each notification carries a route as its payload;
/// tapping it opens that screen.
///
/// Note: this code uses the named-parameter API of flutter_local_notifications 20+.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  bool _ready = false;
  String? _pendingRoute;

  /// Set by main(): opens a route while the app is running.
  void Function(String route)? onRoute;

  // Notification id ranges
  static const dailyBaseId = 100; // 100..113 = next 14 daily reminders
  static const dailyDays = 14;
  static const streakAlertId = 200;

  static const _challengeDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'challenges',
      'Challenges',
      channelDescription: 'Friend challenges and results',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static const _reminderDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Daily challenge and streak reminders',
    ),
  );

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: _onResponse,
      );
      // App was closed and opened by tapping a notification.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _pendingRoute = launch!.notificationResponse?.payload;
      }
      _ready = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  void _onResponse(NotificationResponse response) {
    final route = response.payload;
    if (route == null || route.isEmpty) return;
    if (onRoute != null) {
      onRoute!(route);
    } else {
      _pendingRoute = route;
    }
  }

  /// Route from a notification that launched the app (read once).
  String? takePendingRoute() {
    final route = _pendingRoute;
    _pendingRoute = null;
    return route;
  }

  /// Android 13+ asks the user. Returns true if notifications are allowed.
  Future<bool> requestPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Shows a notification right now (friend challenge, result ready).
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    required String route,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _challengeDetails,
        payload: route,
      );
    } catch (e) {
      debugPrint('Could not show notification: $e');
    }
  }

  /// Schedules a one-off reminder at the device-local time [when].
  /// A UTC TZDateTime of the same instant is used, so no time zone database
  /// lookup is needed and daylight-saving changes cannot shift it.
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required String route,
  }) async {
    if (!_ready || !when.isAfter(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(when, tz.UTC),
        notificationDetails: _reminderDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: route,
      );
    } catch (e) {
      debugPrint('Could not schedule notification: $e');
    }
  }

  Future<void> cancel(int id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  Future<void> cancelDailyReminders() async {
    for (var i = 0; i < dailyDays; i++) {
      await cancel(dailyBaseId + i);
    }
  }
}
