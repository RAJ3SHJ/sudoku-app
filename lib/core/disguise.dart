import 'dart:math';

/// Disguises a puzzle without changing its logic.
///
/// Relabelling digits, swapping bands and stacks, swapping rows inside a
/// band or columns inside a stack, and transposing all turn a valid Sudoku
/// into another valid Sudoku that needs exactly the same solving steps.
/// So each puzzle in the Extreme library can be shown as a practically
/// endless number of different-looking games, all equally hard.
///
/// Mirrors tools/miner/transform.py.
class Disguise {
  Disguise._(this.rows, this.cols, this.relabel, this.transpose);

  factory Disguise.random(Random rng) {
    List<int> perm3() => [0, 1, 2]..shuffle(rng);
    final bands = perm3(), stacks = perm3();
    final rows = [for (final b in bands) for (final r in perm3()) b * 3 + r];
    final cols = [for (final s in stacks) for (final c in perm3()) s * 3 + c];
    final digits = [for (var d = 1; d <= 9; d++) d]..shuffle(rng);
    return Disguise._(rows, cols, [0, ...digits], rng.nextBool());
  }

  final List<int> rows;
  final List<int> cols;

  /// relabel[d] is the new digit for d; relabel[0] stays 0 (empty).
  final List<int> relabel;
  final bool transpose;

  List<int> apply(List<int> grid) {
    final out = List<int>.filled(81, 0);
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        var sr = rows[r], sc = cols[c];
        if (transpose) {
          final t = sr;
          sr = sc;
          sc = t;
        }
        out[r * 9 + c] = relabel[grid[sr * 9 + sc]];
      }
    }
    return out;
  }
}
