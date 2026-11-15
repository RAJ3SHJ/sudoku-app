import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/core/difficulty.dart';
import 'package:sudoku_app/core/game_session.dart';
import 'package:sudoku_app/core/grader.dart';
import 'package:sudoku_app/core/progress.dart';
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
        difficulty: Difficulty.easy,
        levelNumber: 1,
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

  group('Progression', () {
    test('tiers unlock in order: 20, 20, 20, then 40 to Master', () {
      final p = Progress();
      expect(p.isUnlocked(Difficulty.medium), isFalse);
      for (var l = 1; l <= 20; l++) {
        p.recordWin(Difficulty.easy, l, 100);
      }
      expect(p.isUnlocked(Difficulty.medium), isTrue);
      expect(p.isUnlocked(Difficulty.hard), isFalse);

      p.levelsPassed[Difficulty.medium] = 20;
      p.levelsPassed[Difficulty.hard] = 20;
      for (var l = 1; l <= 40; l++) {
        p.recordWin(Difficulty.extreme, l, 300);
      }
      expect(p.isMaster, isTrue);
    });

    test('replaying a passed level does not skip ahead', () {
      final p = Progress()..levelsPassed[Difficulty.easy] = 5;
      p.recordWin(Difficulty.easy, 2, 100);
      expect(p.passed(Difficulty.easy), 5);
    });

    test('best time keeps the fastest', () {
      final p = Progress();
      expect(p.recordWin(Difficulty.easy, null, 200), isTrue);
      expect(p.recordWin(Difficulty.easy, null, 250), isFalse);
      expect(p.recordWin(Difficulty.easy, null, 150), isTrue);
      expect(p.bestTimes[Difficulty.easy], 150);
    });
  });
}
