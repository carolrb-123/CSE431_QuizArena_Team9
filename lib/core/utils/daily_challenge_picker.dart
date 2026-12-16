/// Picks the daily challenge category. It depends only on the calendar date,
/// so every player gets the same category on the same day.
abstract final class DailyChallengePicker {
  /// Open Trivia DB category ids and names.
  static const categories = <({int id, String name})>[
    (id: 9, name: 'General Knowledge'),
    (id: 17, name: 'Science & Nature'),
    (id: 23, name: 'History'),
    (id: 22, name: 'Geography'),
    (id: 21, name: 'Sports'),
    (id: 11, name: 'Film'),
    (id: 12, name: 'Music'),
    (id: 15, name: 'Video Games'),
    (id: 18, name: 'Computers'),
    (id: 27, name: 'Animals'),
  ];

  static ({int id, String name}) forDay(DateTime day) {
    final daysSinceEpoch =
        DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(1970)).inDays;
    return categories[daysSinceEpoch % categories.length];
  }
}
