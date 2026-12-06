class HomeData {
  const HomeData({
    required this.category,
    required this.questionCount,
    required this.bonusPoints,
    required this.currentStreak,
    required this.bestStreak,
    required this.last7Days,
  });

  final String category;
  final int questionCount;
  final int bonusPoints;
  final int currentStreak;
  final int bestStreak;
  final List<bool> last7Days;
}
