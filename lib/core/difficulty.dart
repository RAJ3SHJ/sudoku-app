/// The four difficulty tiers and their rules.
///
/// A puzzle's tier is set by the hardest solving technique it needs
/// (see grader.dart), not by how many numbers are given.
///
/// [levels] is how many levels must be passed to finish the tier.
/// [minClues]..[maxClues] is a guide for the number of givens: the generator
/// aims for [maxClues] at level 1 and [minClues] at the last level.
/// [scoreLow]..[scoreHigh] is the tier's score band: level 1 picks puzzles
/// near the low end, the last level near the high end. The bands are the
/// 10th to 90th percentile of scores measured on generated puzzles.
enum Difficulty {
  easy('Easy', 20, 36, 40, 410, 450),
  medium('Medium', 20, 30, 35, 575, 825),
  hard('Hard', 20, 26, 30, 675, 1130),
  extreme('Extremely Hard', 40, 22, 26, 900, 1550);

  const Difficulty(
    this.label,
    this.levels,
    this.minClues,
    this.maxClues,
    this.scoreLow,
    this.scoreHigh,
  );

  final String label;
  final int levels;
  final int minClues;
  final int maxClues;
  final int scoreLow;
  final int scoreHigh;

  /// Technique tier, 1 (Easy) to 4 (Extremely Hard).
  int get tier => index + 1;

  /// The tier that must be fully passed before this one unlocks.
  Difficulty? get previous => index == 0 ? null : Difficulty.values[index - 1];

  /// How far through the tier a level is: 0.0 for level 1, 1.0 for the last
  /// level. Free play (no level) sits in the middle.
  double positionOf(int? level) {
    if (level == null) return 0.5;
    return ((level - 1) / (levels - 1)).clamp(0.0, 1.0).toDouble();
  }

  static Difficulty fromName(String name) =>
      Difficulty.values.firstWhere((d) => d.name == name, orElse: () => Difficulty.easy);
}
