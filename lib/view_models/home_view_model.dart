import 'package:flutter/foundation.dart';

import '../data/repositories/home_repository.dart';
import '../models/home_data.dart';
import '../core/utils/daily_challenge_picker.dart';
import 'notification_view_model.dart';

/// State for the Home screen: daily challenge + streak from real play history.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._repo, this._notifications);

  final HomeRepository _repo;
  final NotificationViewModel _notifications;

  HomeData? _data;
  bool _loading = false;
  String? _error;
  String _playerId = 'guest';

  HomeData? get data => _data;
  bool get isLoading => _loading;
  String? get error => _error;

  Future<void> load(String playerId) async {
    _playerId = playerId;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repo.load(playerId);
      _data = data;
      await _notifications.updateFromHome(
        streak: data.currentStreak,
        playedToday: data.playedToday,
        dailyCompleted: data.completedToday,
      );
    } catch (_) {
      _error = 'Could not load your daily challenge. Pull down to retry.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// CALL THIS when a match finishes (Person 3, on the Results screen):
  ///   context.read<HomeViewModel>().onMatchFinished(isDaily: setup.isDaily);
  /// It saves the play day, then refreshes streak, daily status and reminders.
  Future<void> onMatchFinished({bool isDaily = false, String? playerId}) async {
    final id = playerId ?? _playerId;
    await _repo.recordMatch(id, isDaily: isDaily);
    await load(id);
  }

  /// Text read aloud by the "read aloud" button on the daily challenge card.
  static String challengeSpeech(HomeData d) {
    if (d.completedToday) return 'Daily challenge complete. Come back tomorrow.';
    if (d.category == null) return 'Connect to load today’s challenge.';
    return 'Today’s challenge is ${d.category!.name}. '
        '${DailyChallengePicker.questionCount} questions, '
        '${DailyChallengePicker.difficulty.name} difficulty.';
  }
}
