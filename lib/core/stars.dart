/// Stars are earned by the number of Extreme puzzles solved.
///
/// There are no levels: every puzzle is Extreme. Stars mark how many a
/// player has conquered.
class Stars {
  /// Puzzles solved needed for each star, in order.
  static const thresholds = [50, 200, 500, 1000, 2000];

  static int get max => thresholds.length;

  /// Stars earned with [solved] puzzles solved (0..max).
  static int earned(int solved) => thresholds.where((t) => solved >= t).length;

  /// Puzzles needed for the next star, or null once every star is earned.
  static int? nextAt(int solved) {
    for (final t in thresholds) {
      if (solved < t) return t;
    }
    return null;
  }

  /// Name shown with each star count.
  static String title(int stars) => const [
        'Challenger',
        'Expert',
        'Master',
        'Grandmaster',
        'Legend',
        'Incredible',
      ][stars.clamp(0, max)];
}
