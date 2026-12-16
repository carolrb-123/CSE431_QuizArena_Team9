import 'dart:math' as math;

/// Result of [StreakCalculator.compute].
typedef StreakResult = ({int current, int best, List<bool> last7Days});

/// Pure streak logic (unit-tested). Days are compared as calendar dates, in
/// UTC form, so daylight-saving changes can never break a streak.
abstract final class StreakCalculator {
  /// Calendar date (year/month/day of the device's local time) as a UTC value.
  static DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  static DateTime _shift(DateTime d, int days) =>
      DateTime.utc(d.year, d.month, d.day + days);

  /// [playedDays]: every day with at least one finished match.
  /// - current: consecutive days ending today (or yesterday, because a streak
  ///   stays alive until the end of today).
  /// - best: the longest run ever.
  /// - last7Days: oldest -> today.
  static StreakResult compute(Iterable<DateTime> playedDays, DateTime now) {
    final days = playedDays.map(dateOnly).toSet();
    final today = dateOnly(now);

    var cursor = days.contains(today) ? today : _shift(today, -1);
    var current = 0;
    while (days.contains(cursor)) {
      current++;
      cursor = _shift(cursor, -1);
    }

    final sorted = days.toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final d in sorted) {
      run = (previous != null && _shift(previous, 1) == d) ? run + 1 : 1;
      best = math.max(best, run);
      previous = d;
    }

    return (
      current: current,
      best: best,
      last7Days: [
        for (var i = 6; i >= 0; i--) days.contains(_shift(today, -i)),
      ],
    );
  }
}
