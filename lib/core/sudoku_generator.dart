import 'dart:math';

import 'package:flutter/foundation.dart';

import 'difficulty.dart';
import 'grader.dart';

/// A generated puzzle. Cells are stored row by row (index = row * 9 + col).
/// 0 means an empty cell in [puzzle].
class GeneratedPuzzle {
  GeneratedPuzzle(this.puzzle, this.solution, {this.tier = 0, this.score = 0});

  final List<int> puzzle;
  final List<int> solution;

  /// Technique tier the puzzle needs (1..4) and its grader score.
  final int tier;
  final int score;

  int get clueCount => puzzle.where((v) => v != 0).length;

  /// Short, stable ID for this puzzle, used to make sure a player never gets
  /// the same puzzle twice.
  String get fingerprint => fingerprintOf(puzzle);

  /// Two independent 31-bit hashes of the 81 cells, as hex. Every step stays
  /// below 2^53, so phones and web browsers compute the same value.
  static String fingerprintOf(List<int> cells) {
    var a = 17, b = 23;
    for (final v in cells) {
      a = (a * 31 + v + 1) & 0x7fffffff;
      b = (b * 131 + v + 7) & 0x7fffffff;
    }
    return '${a.toRadixString(16)}${b.toRadixString(16).padLeft(8, '0')}';
  }
}

/// Generates a puzzle for [difficulty] that is not in [usedFingerprints].
/// [level] sets where in the tier's score band it lands (null = free play).
///
/// Runs on a background isolate so the UI never freezes.
Future<GeneratedPuzzle> generatePuzzle(
  Difficulty difficulty,
  Set<String> usedFingerprints, {
  int? level,
}) async {
  final result = await compute(_generateInIsolate, <String, Object>{
    'difficulty': difficulty.name,
    'position': difficulty.positionOf(level),
    'used': usedFingerprints.toList(),
    'seed': DateTime.now().microsecondsSinceEpoch,
  });
  return GeneratedPuzzle(
    List<int>.from(result['puzzle'] as List),
    List<int>.from(result['solution'] as List),
    tier: result['tier'] as int,
    score: result['score'] as int,
  );
}

Map<String, Object> _generateInIsolate(Map<String, Object> args) {
  final gen = SudokuGenerator(Random(args['seed'] as int));
  final p = gen.generate(
    Difficulty.fromName(args['difficulty'] as String),
    position: args['position'] as double,
    usedFingerprints: Set<String>.from(args['used'] as List),
  );
  return {'puzzle': p.puzzle, 'solution': p.solution, 'tier': p.tier, 'score': p.score};
}

/// Pure Dart Sudoku generator.
///
/// Every puzzle it returns can be solved by logic alone (so it has exactly
/// one solution) and needs a technique from exactly its difficulty's tier:
/// a Hard puzzle is never secretly Easy, and never needs guessing.
class SudokuGenerator {
  SudokuGenerator([Random? random]) : _rng = random ?? Random();

  final Random _rng;

  /// [position] runs from 0.0 (first level) to 1.0 (last level). Later levels
  /// get fewer givens and a score nearer the top of the tier's band.
  GeneratedPuzzle generate(
    Difficulty difficulty, {
    double position = 0.5,
    Set<String> usedFingerprints = const {},
    Duration budget = const Duration(milliseconds: 2500),
  }) {
    final tier = difficulty.tier;
    final targetClues =
        (difficulty.maxClues - position * (difficulty.maxClues - difficulty.minClues)).round();
    final targetScore =
        difficulty.scoreLow + position * (difficulty.scoreHigh - difficulty.scoreLow);

    // Easy scores barely vary, so the clue count does the work there.
    // Higher tiers collect a few candidates and keep the closest score.
    final wanted = tier == 1 ? 1 : 3;
    final watch = Stopwatch()..start();
    final found = <GeneratedPuzzle>[];

    while (found.length < wanted) {
      final p = _attempt(tier, targetClues);
      if (p != null && !usedFingerprints.contains(p.fingerprint)) found.add(p);
      if (found.isNotEmpty && watch.elapsed > budget) break;
    }

    found.sort((a, b) =>
        (a.score - targetScore).abs().compareTo((b.score - targetScore).abs()));
    return found.first;
  }

  /// Builds a full random grid, then removes numbers one at a time. A removal
  /// is kept only if the puzzle can still be solved with techniques up to
  /// [tier]. Stops once the puzzle needs a [tier] technique and is at or
  /// below [targetClues]. Returns null if it never reached [tier].
  GeneratedPuzzle? _attempt(int tier, int targetClues) {
    final grid = List<int>.filled(81, 0);
    _fill(grid);
    final solution = List<int>.from(grid);

    final order = List<int>.generate(81, (i) => i)..shuffle(_rng);
    var clues = 81;
    var reached = 0;
    for (final i in order) {
      if (clues <= targetClues && reached == tier) break;
      final saved = grid[i];
      grid[i] = 0;
      final r = Grader.grade(grid, maxTier: tier);
      if (r.solved) {
        clues--;
        reached = r.tier;
      } else {
        grid[i] = saved;
      }
    }
    if (reached != tier) return null;

    final r = Grader.grade(grid, maxTier: tier);
    return GeneratedPuzzle(grid, solution, tier: r.tier, score: r.score);
  }

  bool _fill(List<int> g) {
    for (var i = 0; i < 81; i++) {
      if (g[i] != 0) continue;
      final options = candidates(g, i)..shuffle(_rng);
      for (final v in options) {
        g[i] = v;
        if (_fill(g)) return true;
      }
      g[i] = 0;
      return false;
    }
    return true;
  }

  /// Numbers that can legally go in cell [i] of grid [g].
  static List<int> candidates(List<int> g, int i) {
    final r = i ~/ 9, c = i % 9;
    final used = List<bool>.filled(10, false);
    for (var k = 0; k < 9; k++) {
      used[g[r * 9 + k]] = true;
      used[g[k * 9 + c]] = true;
    }
    final br = r ~/ 3 * 3, bc = c ~/ 3 * 3;
    for (var rr = br; rr < br + 3; rr++) {
      for (var cc = bc; cc < bc + 3; cc++) {
        used[g[rr * 9 + cc]] = true;
      }
    }
    return [for (var v = 1; v <= 9; v++) if (!used[v]) v];
  }

  /// Counts solutions of [g] by brute force, stopping at [limit].
  /// Used by tests to double-check uniqueness.
  static int countSolutions(List<int> g, int limit) {
    var bestCell = -1;
    List<int>? bestOptions;
    for (var i = 0; i < 81; i++) {
      if (g[i] != 0) continue;
      final options = candidates(g, i);
      if (options.isEmpty) return 0;
      if (bestOptions == null || options.length < bestOptions.length) {
        bestCell = i;
        bestOptions = options;
        if (options.length == 1) break;
      }
    }
    if (bestCell == -1) return 1;

    var found = 0;
    for (final v in bestOptions!) {
      g[bestCell] = v;
      found += countSolutions(g, limit - found);
      g[bestCell] = 0;
      if (found >= limit) break;
    }
    return found;
  }
}
