/// Picks the daily challenge category. It depends only on the calendar date,
/// so every player gets the same category on the same day.
abstract final class DailyChallengePicker {
  /// Category ids and names exposed by the active game repository.
  static const categories = <({int id, String name})>[
    (id: 1, name: 'Science'),
    (id: 2, name: 'History'),
    (id: 3, name: 'General Knowledge'),
  ];

  static ({int id, String name}) forDay(DateTime day) {
    final daysSinceEpoch =
        DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(1970)).inDays;
    return categories[daysSinceEpoch % categories.length];
  }
}
