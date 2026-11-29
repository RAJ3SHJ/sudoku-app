import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/core/difficulty.dart';
import 'package:sudoku_app/core/disguise.dart';
import 'package:sudoku_app/core/grader.dart';
import 'package:sudoku_app/core/sudoku_generator.dart';

bool isValidSolution(List<int> g) {
  for (var k = 0; k < 9; k++) {
    final row = <int>{}, col = <int>{}, box = <int>{};
    for (var j = 0; j < 9; j++) {
      row.add(g[k * 9 + j]);
      col.add(g[j * 9 + k]);
      box.add(g[(k ~/ 3 * 3 + j ~/ 3) * 9 + k % 3 * 3 + j % 3]);
    }
    if (row.length != 9 || col.length != 9 || box.length != 9 || row.contains(0)) {
      return false;
    }
  }
  return true;
}

void main() {
  test('a disguised puzzle stays valid, unique and equally hard', () {
    final rng = Random(9);
    final p = SudokuGenerator(Random(4)).generate(Difficulty.hard);
    final before = Grader.grade(p.puzzle);

    for (var k = 0; k < 20; k++) {
      final d = Disguise.random(rng);
      final puzzle = d.apply(p.puzzle);
      final solution = d.apply(p.solution);

      expect(isValidSolution(solution), isTrue);
      expect(puzzle.where((v) => v != 0).length, p.clueCount);
      for (var i = 0; i < 81; i++) {
        if (puzzle[i] != 0) expect(puzzle[i], solution[i]);
      }
      expect(SudokuGenerator.countSolutions(List<int>.from(puzzle), 2), 1);

      final after = Grader.grade(puzzle);
      expect(after.solved, isTrue);
      expect(after.tier, before.tier);
      expect(after.values, solution);
    }
  });

  test('disguises produce different-looking puzzles', () {
    final rng = Random(1);
    final p = SudokuGenerator(Random(2)).generate(Difficulty.easy);
    final looks = {
      for (var k = 0; k < 50; k++) Disguise.random(rng).apply(p.puzzle).join(),
    };
    expect(looks.length, greaterThan(45));
  });
}
