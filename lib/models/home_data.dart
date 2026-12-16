/// Everything the Home screen shows, computed from the player's history.
class HomeData {
  const HomeData({
    required this.category,
    required this.questionCount,
    required this.bonusPoints,
    required this.currentStreak,
    required this.bestStreak,
    required this.last7Days,
    this.categoryId = 9,
    this.completedToday = false,
  });

  final String category;

  /// Open Trivia DB category id, so Game Setup can preselect today's category.
  final int categoryId;
  final int questionCount;
  final int bonusPoints;
  final int currentStreak;
  final int bestStreak;

  /// Oldest -> today. true = the player finished a match that day.
  final List<bool> last7Days;

  /// True once today's daily challenge has been finished.
  final bool completedToday;

  bool get playedToday => last7Days.isNotEmpty && last7Days.last;

  /// Weekday letters matching [last7Days] (the last one is today's weekday).
  static List<String> dayLabels(DateTime today) {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return [
      for (var i = 6; i >= 0; i--)
        letters[DateTime(today.year, today.month, today.day - i).weekday - 1],
    ];
  }
}
