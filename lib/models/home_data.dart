class HomeData {
  const HomeData({
    required this.category,
    required this.questionCount,
    required this.bonusPoints,
    required this.currentStreak,
  });

  final String category;
  final int questionCount;
  final int bonusPoints;
  final int currentStreak;
}
