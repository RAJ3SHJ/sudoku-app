/// Grades a Sudoku the way a person would solve it: by applying logical
/// techniques from simplest to hardest, never guessing.
///
/// A puzzle's tier is the tier of the hardest technique needed. Its score is
/// the sum of the scores of every step taken, so a puzzle needing more and
/// harder steps scores higher. The idea follows HoDoKu and Sudoku of the Day.
///
/// Cells are numbered 0..80 row by row. Values use 0 for an empty cell.
/// Candidates are bitmasks: bit d is set when digit d (1..9) is possible.
library;

/// Every technique the solver knows, in the order it tries them.
enum Technique {
  hiddenSingle('Hidden single', 1, 10),
  nakedSingle('Naked single', 1, 15),
  pointing('Pointing', 2, 40),
  claiming('Claiming', 2, 45),
  nakedPair('Naked pair', 2, 50),
  hiddenPair('Hidden pair', 2, 60),
  nakedTriple('Naked triple', 3, 80),
  hiddenTriple('Hidden triple', 3, 100),
  xWing('X-Wing', 3, 120),
  xyWing('XY-Wing', 3, 140),
  swordfish('Swordfish', 4, 200),
  xyzWing('XYZ-Wing', 4, 220),
  colouring('Simple colouring', 4, 250);

  const Technique(this.label, this.tier, this.score);

  final String label;

  /// 1 = Easy, 2 = Medium, 3 = Hard, 4 = Extremely Hard.
  final int tier;
  final int score;
}

class GradeResult {
  GradeResult({
    required this.solved,
    required this.tier,
    required this.score,
    required this.steps,
    required this.values,
  });

  /// True if the allowed techniques solved the whole grid. A puzzle that is
  /// solved by logic alone always has exactly one solution.
  final bool solved;

  /// Hardest technique tier used (0 if the grid was already full).
  final int tier;
  final int score;
  final Map<Technique, int> steps;

  /// The grid as far as the solver got.
  final List<int> values;
}

typedef StepCallback = void Function(Technique t, List<int> values, List<int> candidates);

class Grader {
  Grader._(List<int> puzzle)
      : v = List<int>.of(puzzle),
        c = List<int>.filled(81, 0) {
    for (var i = 0; i < 81; i++) {
      if (v[i] != 0) continue;
      var m = _all;
      for (final p in _peers[i]) {
        if (v[p] != 0) m &= ~(1 << v[p]);
      }
      c[i] = m;
    }
  }

  /// Solves [puzzle] using only techniques up to [maxTier].
  /// [onStep] is for tests: it sees the grid after every step.
  static GradeResult grade(List<int> puzzle, {int maxTier = 4, StepCallback? onStep}) {
    final g = Grader._(puzzle);
    final techniques = [for (final t in Technique.values) if (t.tier <= maxTier) t];
    var tier = 0, score = 0;
    final steps = <Technique, int>{};

    while (g.v.contains(0)) {
      Technique? used;
      for (final t in techniques) {
        if (g._apply(t)) {
          used = t;
          break;
        }
      }
      if (used == null) {
        return GradeResult(solved: false, tier: tier, score: score, steps: steps, values: g.v);
      }
      if (used.tier > tier) tier = used.tier;
      score += used.score;
      steps[used] = (steps[used] ?? 0) + 1;
      onStep?.call(used, g.v, g.c);
    }
    return GradeResult(solved: true, tier: tier, score: score, steps: steps, values: g.v);
  }

  final List<int> v;
  final List<int> c;

  // ---------------- Static tables ----------------

  static const _all = 0x3FE; // bits 1..9

  static final List<List<int>> _rows =
      List.generate(9, (r) => List.generate(9, (k) => r * 9 + k));
  static final List<List<int>> _cols =
      List.generate(9, (col) => List.generate(9, (k) => k * 9 + col));
  static final List<List<int>> _boxes = List.generate(9, (b) {
    final br = b ~/ 3 * 3, bc = b % 3 * 3;
    return [for (var r = 0; r < 3; r++) for (var k = 0; k < 3; k++) (br + r) * 9 + bc + k];
  });
  static final List<List<int>> _units = [..._rows, ..._cols, ..._boxes];
  static int _rowOf(int i) => i ~/ 9;
  static int _colOf(int i) => i % 9;
  static int _boxOf(int i) => i ~/ 27 * 3 + i % 9 ~/ 3;

  static final List<bool> _isPeer = () {
    final m = List<bool>.filled(81 * 81, false);
    for (var a = 0; a < 81; a++) {
      for (var b = 0; b < 81; b++) {
        if (a != b && (_rowOf(a) == _rowOf(b) || _colOf(a) == _colOf(b) || _boxOf(a) == _boxOf(b))) {
          m[a * 81 + b] = true;
        }
      }
    }
    return m;
  }();
  static bool _sees(int a, int b) => _isPeer[a * 81 + b];
  static final List<List<int>> _peers =
      List.generate(81, (a) => [for (var b = 0; b < 81; b++) if (_sees(a, b)) b]);

  static final List<int> _pop = List.generate(1024, (m) {
    var n = 0, x = m;
    while (x != 0) {
      n += x & 1;
      x >>= 1;
    }
    return n;
  });
  static final List<List<int>> _digits =
      List.generate(1024, (m) => [for (var d = 1; d <= 9; d++) if (m & (1 << d) != 0) d]);

  /// Calls [f] with each set of [n] indices from 0..[len)-1, stopping as
  /// soon as [f] returns true. Returns whether it stopped early.
  static bool _combos(int len, int n, bool Function(List<int> idx) f) {
    final idx = List<int>.filled(n, 0);
    bool go(int depth, int start) {
      if (depth == n) return f(idx);
      for (var k = start; k <= len - (n - depth); k++) {
        idx[depth] = k;
        if (go(depth + 1, k + 1)) return true;
      }
      return false;
    }

    return n <= len && go(0, 0);
  }

  // ---------------- Board helpers ----------------

  void _place(int i, int d) {
    v[i] = d;
    c[i] = 0;
    final keep = ~(1 << d);
    for (final p in _peers[i]) {
      c[p] &= keep;
    }
  }

  /// Removes [mask] from every cell in [cells]. Returns true if anything changed.
  bool _elim(Iterable<int> cells, int mask) {
    var changed = false;
    for (final i in cells) {
      if (c[i] & mask != 0) {
        c[i] &= ~mask;
        changed = true;
      }
    }
    return changed;
  }

  List<int> _where(List<int> unit, int d) => [for (final i in unit) if (c[i] & (1 << d) != 0) i];

  bool _apply(Technique t) => switch (t) {
        Technique.hiddenSingle => _hiddenSingle(),
        Technique.nakedSingle => _nakedSingle(),
        Technique.pointing => _pointing(),
        Technique.claiming => _claiming(),
        Technique.nakedPair => _nakedSubset(2),
        Technique.hiddenPair => _hiddenSubset(2),
        Technique.nakedTriple => _nakedSubset(3),
        Technique.hiddenTriple => _hiddenSubset(3),
        Technique.xWing => _fish(2),
        Technique.xyWing => _xyWing(),
        Technique.swordfish => _fish(3),
        Technique.xyzWing => _xyzWing(),
        Technique.colouring => _colouring(),
      };

  // ---------------- Tier 1 ----------------

  /// The only cell in a row, column or box where a digit can go.
  bool _hiddenSingle() {
    for (final u in _units) {
      for (var d = 1; d <= 9; d++) {
        final w = _where(u, d);
        if (w.length == 1) {
          _place(w.first, d);
          return true;
        }
      }
    }
    return false;
  }

  /// A cell with only one possible digit.
  bool _nakedSingle() {
    for (var i = 0; i < 81; i++) {
      if (v[i] == 0 && _pop[c[i]] == 1) {
        _place(i, _digits[c[i]].first);
        return true;
      }
    }
    return false;
  }

  // ---------------- Tier 2 ----------------

  /// A digit confined to one row or column inside a box: remove it from the
  /// rest of that row or column.
  bool _pointing() {
    for (var b = 0; b < 9; b++) {
      for (var d = 1; d <= 9; d++) {
        final w = _where(_boxes[b], d);
        if (w.length < 2) continue;
        final r = _rowOf(w.first);
        if (w.every((i) => _rowOf(i) == r) &&
            _elim(_rows[r].where((i) => _boxOf(i) != b), 1 << d)) {
          return true;
        }
        final col = _colOf(w.first);
        if (w.every((i) => _colOf(i) == col) &&
            _elim(_cols[col].where((i) => _boxOf(i) != b), 1 << d)) {
          return true;
        }
      }
    }
    return false;
  }

  /// A digit confined to one box inside a row or column: remove it from the
  /// rest of that box.
  bool _claiming() {
    for (var k = 0; k < 9; k++) {
      for (var d = 1; d <= 9; d++) {
        final wr = _where(_rows[k], d);
        if (wr.length >= 2) {
          final b = _boxOf(wr.first);
          if (wr.every((i) => _boxOf(i) == b) &&
              _elim(_boxes[b].where((i) => _rowOf(i) != k), 1 << d)) {
            return true;
          }
        }
        final wc = _where(_cols[k], d);
        if (wc.length >= 2) {
          final b = _boxOf(wc.first);
          if (wc.every((i) => _boxOf(i) == b) &&
              _elim(_boxes[b].where((i) => _colOf(i) != k), 1 << d)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// n cells in a unit that together hold exactly n digits: those digits can
  /// be removed from the unit's other cells.
  bool _nakedSubset(int n) {
    for (final u in _units) {
      final cells = [for (final i in u) if (v[i] == 0 && _pop[c[i]] >= 2 && _pop[c[i]] <= n) i];
      final hit = _combos(cells.length, n, (idx) {
        var m = 0;
        for (final k in idx) {
          m |= c[cells[k]];
        }
        if (_pop[m] != n) return false;
        final chosen = {for (final k in idx) cells[k]};
        return _elim(u.where((i) => v[i] == 0 && !chosen.contains(i)), m);
      });
      if (hit) return true;
    }
    return false;
  }

  /// n digits that fit in only the same n cells of a unit: those cells can
  /// hold nothing else.
  bool _hiddenSubset(int n) {
    for (final u in _units) {
      final digits = <int>[];
      final positions = <List<int>>[];
      for (var d = 1; d <= 9; d++) {
        final w = _where(u, d);
        if (w.isNotEmpty && w.length <= n) {
          digits.add(d);
          positions.add(w);
        }
      }
      final hit = _combos(digits.length, n, (idx) {
        final cells = <int>{};
        var keep = 0;
        for (final k in idx) {
          cells.addAll(positions[k]);
          keep |= 1 << digits[k];
        }
        if (cells.length != n) return false;
        var changed = false;
        for (final i in cells) {
          if (c[i] & ~keep != 0) {
            c[i] &= keep;
            changed = true;
          }
        }
        return changed;
      });
      if (hit) return true;
    }
    return false;
  }

  // ---------------- Tier 3 and 4: fish ----------------

  /// X-Wing (n = 2) and Swordfish (n = 3): a digit limited to the same n
  /// columns across n rows (or rows across columns).
  bool _fish(int n) {
    for (var d = 1; d <= 9; d++) {
      for (final byRow in [true, false]) {
        final lines = <int>[];
        final masks = <int>[];
        for (var k = 0; k < 9; k++) {
          final unit = byRow ? _rows[k] : _cols[k];
          var m = 0;
          for (final i in unit) {
            if (c[i] & (1 << d) != 0) m |= 1 << (byRow ? _colOf(i) : _rowOf(i));
          }
          final count = _pop[m];
          if (count >= 2 && count <= n) {
            lines.add(k);
            masks.add(m);
          }
        }
        final hit = _combos(lines.length, n, (idx) {
          var cover = 0;
          final base = <int>{};
          for (final k in idx) {
            cover |= masks[k];
            base.add(lines[k]);
          }
          if (_pop[cover] != n) return false;
          final targets = <int>[];
          for (var x = 0; x < 9; x++) {
            if (cover & (1 << x) == 0) continue;
            for (final i in (byRow ? _cols[x] : _rows[x])) {
              if (!base.contains(byRow ? _rowOf(i) : _colOf(i))) targets.add(i);
            }
          }
          return _elim(targets, 1 << d);
        });
        if (hit) return true;
      }
    }
    return false;
  }

  // ---------------- Wings ----------------

  /// Pivot {a,b} sees wings {a,z} and {b,z}: z is removed from cells that see
  /// both wings.
  bool _xyWing() {
    for (var p = 0; p < 81; p++) {
      if (v[p] != 0 || _pop[c[p]] != 2) continue;
      final ab = _digits[c[p]];
      final a = 1 << ab[0], b = 1 << ab[1];
      final wings = [for (final i in _peers[p]) if (v[i] == 0 && _pop[c[i]] == 2) i];
      for (final w1 in wings) {
        for (final pair in [(a, b), (b, a)]) {
          final (x, y) = pair;
          if (c[w1] & x == 0 || c[w1] & y != 0) continue;
          final z = c[w1] & ~x;
          for (final w2 in wings) {
            if (w2 == w1 || c[w2] != (y | z)) continue;
            final targets = [
              for (var i = 0; i < 81; i++)
                if (i != p && _sees(i, w1) && _sees(i, w2)) i
            ];
            if (_elim(targets, z)) return true;
          }
        }
      }
    }
    return false;
  }

  /// Pivot {x,y,z} sees wings {x,z} and {y,z}: z is removed from cells that
  /// see the pivot and both wings.
  bool _xyzWing() {
    for (var p = 0; p < 81; p++) {
      if (v[p] != 0 || _pop[c[p]] != 3) continue;
      final pm = c[p];
      final wings = [
        for (final i in _peers[p])
          if (v[i] == 0 && _pop[c[i]] == 2 && c[i] & ~pm == 0) i
      ];
      final hit = _combos(wings.length, 2, (idx) {
        final w1 = wings[idx[0]], w2 = wings[idx[1]];
        if (c[w1] == c[w2]) return false;
        final z = c[w1] & c[w2];
        if (_pop[z] != 1) return false;
        final targets = [
          for (var i = 0; i < 81; i++)
            if (_sees(i, p) && _sees(i, w1) && _sees(i, w2)) i
        ];
        return _elim(targets, z);
      });
      if (hit) return true;
    }
    return false;
  }

  // ---------------- Colouring ----------------

  /// Links cells where a digit has exactly two places in a unit and colours
  /// them in two alternating colours. One colour must be true.
  /// - Wrap: two cells of the same colour see each other, so that colour is
  ///   false everywhere.
  /// - Trap: a cell outside the chain that sees both colours can't hold it.
  bool _colouring() {
    for (var d = 1; d <= 9; d++) {
      final bit = 1 << d;
      final adj = <int, List<int>>{};
      for (final u in _units) {
        final w = _where(u, d);
        if (w.length == 2) {
          adj.putIfAbsent(w[0], () => []).add(w[1]);
          adj.putIfAbsent(w[1], () => []).add(w[0]);
        }
      }
      final seen = <int>{};
      for (final start in adj.keys) {
        if (seen.contains(start)) continue;
        final colour = <int, int>{start: 0};
        final stack = [start];
        while (stack.isNotEmpty) {
          final x = stack.removeLast();
          for (final y in adj[x]!) {
            if (!colour.containsKey(y)) {
              colour[y] = 1 - colour[x]!;
              stack.add(y);
            }
          }
        }
        seen.addAll(colour.keys);
        // Two- and three-cell chains are covered by simpler techniques.
        if (colour.length < 4) continue;

        final groups = [
          [for (final e in colour.entries) if (e.value == 0) e.key],
          [for (final e in colour.entries) if (e.value == 1) e.key],
        ];
        for (final g in groups) {
          final clash = _combos(g.length, 2, (idx) => _sees(g[idx[0]], g[idx[1]]));
          if (clash && _elim(g, bit)) return true;
        }
        final targets = [
          for (var i = 0; i < 81; i++)
            if (c[i] & bit != 0 &&
                !colour.containsKey(i) &&
                groups[0].any((x) => _sees(i, x)) &&
                groups[1].any((x) => _sees(i, x)))
              i
        ];
        if (_elim(targets, bit)) return true;
      }
    }
    return false;
  }
}
