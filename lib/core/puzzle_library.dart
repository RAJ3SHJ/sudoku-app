import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import 'disguise.dart';

/// One verified Extreme puzzle from the built-in library.
class LibraryPuzzle {
  LibraryPuzzle(this.index, this.puzzle, this.solution, this.score);

  /// Position in the library (0 = least hard, last = hardest).
  final int index;
  final List<int> puzzle;
  final List<int> solution;
  final int score;
}

/// The built-in library of Extreme puzzles (assets/puzzles/extreme.txt).
///
/// Every puzzle was mined in advance by tools/miner and verified to have one
/// solution, to be solvable by logic alone and to need Extreme techniques.
/// Lines are "puzzle solution score", sorted from least to most hard.
class PuzzleLibrary {
  PuzzleLibrary(this.puzzles);

  static const assetPath = 'assets/puzzles/extreme.txt';

  /// How far either side of the player's position to pick from.
  static const window = 40;

  final List<LibraryPuzzle> puzzles;

  int get length => puzzles.length;

  static Future<PuzzleLibrary> load() async => parse(await rootBundle.loadString(assetPath));

  static PuzzleLibrary parse(String text) {
    List<int> cells(String s) => [for (final ch in s.codeUnits) ch - 48];
    final out = <LibraryPuzzle>[];
    for (final line in text.split('\n')) {
      final parts = line.trim().split(' ');
      if (parts.length < 3 || parts[0].length != 81 || parts[1].length != 81) continue;
      out.add(LibraryPuzzle(out.length, cells(parts[0]), cells(parts[1]), int.parse(parts[2])));
    }
    return PuzzleLibrary(out);
  }

  /// Picks the next puzzle for a player who has solved [solved] puzzles and
  /// has already been given the library puzzles in [played].
  ///
  /// Players move gently up the library as they solve more, choosing at
  /// random near their position. Once every puzzle has been played, the
  /// library starts over: each puzzle is disguised, so it never looks the same.
  LibraryPuzzle pick(int solved, Set<int> played, Random rng) {
    final unplayed = [for (var i = 0; i < length; i++) if (!played.contains(i)) i];
    if (unplayed.isEmpty) {
      return puzzles[rng.nextInt(length)];
    }
    final centre = min(solved, length - 1);
    final near = unplayed.where((i) => (i - centre).abs() <= window).toList();
    final pool = near.isNotEmpty ? near : unplayed;
    return puzzles[pool[rng.nextInt(pool.length)]];
  }

  /// Returns [p] in a random disguise: same logic, different look.
  static ({List<int> puzzle, List<int> solution}) disguised(LibraryPuzzle p, Random rng) {
    final d = Disguise.random(rng);
    return (puzzle: d.apply(p.puzzle), solution: d.apply(p.solution));
  }
}
