import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/core/difficulty.dart';
import 'package:sudoku_app/core/game_session.dart';
import 'package:sudoku_app/core/grader.dart';
import 'package:sudoku_app/core/progress.dart';
import 'package:sudoku_app/core/stars.dart';
import 'package:sudoku_app/core/sudoku_generator.dart';

void main() {
  group('Generator', () {
    for (final d in Difficulty.values) {
      test('${d.label} puzzles need exactly the ${d.label} techniques', () {
        final gen = SudokuGenerator(Random(d.index + 7));
        for (final position in [0.0, 1.0]) {
          final p = gen.generate(d, position: position);

          // One solution, and the givens agree with it.
          expect(SudokuGenerator.countSolutions(List<int>.from(p.puzzle), 2), 1);
          for (var i = 0; i < 81; i++) {
            if (p.puzzle[i] != 0) expect(p.puzzle[i], p.solution[i]);
          }

          // Solvable by logic with this tier's techniques...
          final r = Grader.grade(p.puzzle, maxTier: d.tier);
          expect(r.solved, isTrue);
          expect(r.tier, d.tier);
          expect(r.values, p.solution);

          // ...but not with the tier below.
          if (d.tier > 1) {
            expect(Grader.grade(p.puzzle, maxTier: d.tier - 1).solved, isFalse);
          }
        }
      });
    }

    test('no technique ever removes the correct answer', () {
      final gen = SudokuGenerator(Random(42));
      final used = <Technique>{};
      for (final d in Difficulty.values) {
        for (var k = 0; k < 4; k++) {
          final p = gen.generate(d, budget: Duration.zero);
          Grader.grade(p.puzzle, onStep: (t, values, cands) {
            used.add(t);
            for (var i = 0; i < 81; i++) {
              if (values[i] != 0) {
                expect(values[i], p.solution[i], reason: '${t.label} placed a wrong number');
              } else {
                expect(cands[i] & (1 << p.solution[i]), isNot(0),
                    reason: '${t.label} removed the correct digit');
              }
            }
          });
        }
      }
      expect(used, contains(Technique.hiddenSingle));
    });

    test('later levels get fewer givens', () {
      final gen = SudokuGenerator(Random(5));
      final first = gen.generate(Difficulty.easy, position: 0);
      final last = gen.generate(Difficulty.easy, position: 1);
      expect(first.clueCount, greaterThan(last.clueCount));
    });

    test('level position runs from 0 to 1, free play in the middle', () {
      expect(Difficulty.medium.positionOf(1), 0.0);
      expect(Difficulty.medium.positionOf(20), 1.0);
      expect(Difficulty.extreme.positionOf(40), 1.0);
      expect(Difficulty.hard.positionOf(null), 0.5);
    });

    test('never returns a puzzle already played', () {
      final first = SudokuGenerator(Random(1)).generate(Difficulty.easy);
      final second = SudokuGenerator(Random(1))
          .generate(Difficulty.easy, usedFingerprints: {first.fingerprint});
      expect(second.fingerprint, isNot(first.fingerprint));
    });
  });

  group('Game rules', () {
    late GameSession s;
    setUp(() {
      final p = SudokuGenerator(Random(3)).generate(Difficulty.easy, position: 0);
      s = GameSession(
        puzzleNumber: 1,
        puzzle: p.puzzle,
        solution: p.solution,
      );
    });

    int firstEmpty() => s.values.indexOf(0);

    test('a wrong number ends the game', () {
      final cell = firstEmpty();
      final wrong = s.solution[cell] % 9 + 1;
      expect(s.enterNumber(cell, wrong), EntryResult.wrong);
      expect(s.status, GameStatus.lost);
    });

    test('one undo takes back a correct number', () {
      final cell = firstEmpty();
      s.enterNumber(cell, s.solution[cell]);
      expect(s.undo(), isTrue);
      expect(s.values[cell], 0);
      final again = firstEmpty();
      s.enterNumber(again, s.solution[again]);
      expect(s.undo(), isFalse, reason: 'only one undo per puzzle');
    });

    test('two hints, each fills one correct cell', () {
      expect(s.useHint(null), isNotNull);
      expect(s.useHint(null), isNotNull);
      expect(s.useHint(null), isNull);
      expect(s.hintsLeft, 0);
    });

    test('filling every cell wins', () {
      EntryResult? last;
      for (var i = 0; i < 81; i++) {
        if (s.values[i] == 0) last = s.enterNumber(i, s.solution[i]);
      }
      expect(last, EntryResult.completed);
      expect(s.status, GameStatus.won);
    });

    test('save and restore keeps the game', () {
      final cell = firstEmpty();
      s.toggleNote(cell, 5);
      s.elapsedSeconds = 42;
      final copy = GameSession.fromJson(Map<String, dynamic>.from(s.toJson()));
      expect(copy.hasNote(cell, 5), isTrue);
      expect(copy.elapsedSeconds, 42);
    });
  });

  group('Stars and progress', () {
    test('stars come at 50, 200, 500, 1000 and 2000 solved', () {
      expect(Stars.earned(0), 0);
      expect(Stars.earned(49), 0);
      expect(Stars.earned(50), 1);
      expect(Stars.earned(199), 1);
      expect(Stars.earned(200), 2);
      expect(Stars.earned(500), 3);
      expect(Stars.earned(1000), 4);
      expect(Stars.earned(2000), 5);
      expect(Stars.earned(5000), 5);
      expect(Stars.nextAt(10), 50);
      expect(Stars.nextAt(50), 200);
      expect(Stars.nextAt(2000), isNull);
    });

    test('wins count toward stars, losses do not', () {
      final p = Progress();
      for (var k = 0; k < 49; k++) {
        p.recordWin(300);
      }
      p.recordLoss();
      expect(p.stars, 0);
      p.recordWin(300);
      expect(p.solved, 50);
      expect(p.stars, 1);
      expect(p.played, 51);
    });

    test('best time keeps the fastest', () {
      final p = Progress();
      expect(p.recordWin(900), isTrue);
      expect(p.recordWin(1000), isFalse);
      expect(p.recordWin(600), isTrue);
      expect(p.bestTime, 600);
    });

    test('merging two phones keeps the higher counts and the faster time', () {
      final a = Progress(solved: 60, bestTime: 700, libraryPlayed: {1, 2});
      final b = Progress(solved: 40, lost: 9, bestTime: 500, libraryPlayed: {3});
      a.mergeFrom(b);
      expect(a.solved, 60);
      expect(a.lost, 9);
      expect(a.bestTime, 500);
      expect(a.libraryPlayed, {1, 2, 3});
    });

    test('progress survives saving and loading', () {
      final p = Progress(solved: 7, lost: 2, bestTime: 812, starsCelebrated: 0)
        ..libraryPlayed.add(5)
        ..playedPuzzles.add('abc');
      final q = Progress.fromJson(Map<String, dynamic>.from(p.toJson()));
      expect(q.solved, 7);
      expect(q.lost, 2);
      expect(q.bestTime, 812);
      expect(q.libraryPlayed, {5});
      expect(q.playedPuzzles, {'abc'});
    });
  });
}
