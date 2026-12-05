import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/core/grader.dart';
import 'package:sudoku_app/core/puzzle_library.dart';
import 'package:sudoku_app/core/sudoku_generator.dart';

void main() {
  final library = PuzzleLibrary.parse(File(PuzzleLibrary.assetPath).readAsStringSync());

  test('the library loads, sorted from least to most hard', () {
    expect(library.length, greaterThanOrEqualTo(999));
    for (var i = 1; i < library.length; i++) {
      expect(library.puzzles[i].score, greaterThanOrEqualTo(library.puzzles[i - 1].score));
    }
  });

  test('every puzzle agrees with its solution', () {
    for (final p in library.puzzles) {
      for (var i = 0; i < 81; i++) {
        if (p.puzzle[i] != 0) expect(p.puzzle[i], p.solution[i]);
        expect(p.solution[i], inInclusiveRange(1, 9));
      }
    }
  });

  test('library puzzles are beyond the old Extremely Hard techniques', () {
    for (final p in library.puzzles.take(40)) {
      expect(SudokuGenerator.countSolutions(List<int>.from(p.puzzle), 2), 1);
      expect(Grader.grade(p.puzzle).solved, isFalse);
    }
  });

  test('picks stay near the player and never repeat until the library runs out', () {
    final rng = Random(3);
    final played = <int>{};
    for (var solved = 0; solved < 200; solved++) {
      final p = library.pick(solved, played, rng);
      expect(played.contains(p.index), isFalse);
      played.add(p.index);
    }
    final p = library.pick(500, played, rng);
    expect((p.index - 500).abs(), lessThanOrEqualTo(PuzzleLibrary.window));
  });

  test('a disguised library puzzle stays unique and consistent', () {
    final rng = Random(8);
    for (final base in library.puzzles.take(10)) {
      final d = PuzzleLibrary.disguised(base, rng);
      expect(SudokuGenerator.countSolutions(List<int>.from(d.puzzle), 2), 1);
      for (var i = 0; i < 81; i++) {
        if (d.puzzle[i] != 0) expect(d.puzzle[i], d.solution[i]);
      }
    }
  });
}
