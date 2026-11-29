# Extreme puzzle miner

Finds puzzles for Incredible Sudoku's Extreme library. Runs on a computer, not
the phone: truly extreme puzzles are rare, so they are found in advance.

## How a puzzle qualifies

1. Exactly one solution (brute-force check).
2. Solved completely by logic with the techniques in `solver.py`, never by guessing.
3. Needs at least 2 Extreme steps and at least 4 steps of Tough or harder,
   so it is hard throughout instead of easy with one bottleneck.

Technique tiers follow SudokuWiki's scale:

| Tier | Techniques |
| --- | --- |
| Basic | singles, pointing, claiming, naked and hidden pairs, triples, quads |
| Tough | X-Wing, XY-Wing, simple colouring, Swordfish, X-chains, XY-chains |
| Diabolical | XYZ-Wing, unique rectangles (types 1 and 2), Jellyfish |
| Extreme | finned X-Wing, finned Swordfish, alternating inference chains |

## Disguise

`transform.py` relabels digits, swaps bands, stacks, rows and columns, and may
transpose. The logic, and so the difficulty, does not change, so each library
puzzle can be shown as a practically endless number of different-looking games.

## Commands

```bash
python3 test_sound.py 400      # no technique ever removes a correct answer
python3 test_transform.py      # disguises stay unique and equally hard
python3 yield_test.py 240      # how many Extreme puzzles per hour
python3 mine.py library.jsonl 3600 4   # mine for an hour on 4 cores
```

## Measured (Nov 2026, one core, Python)

- 13% of random minimal puzzles are Extreme; about 1,700 per hour.
- 400 puzzles, every step checked against the true solution: no errors.
- 100 disguised puzzles: all unique, solvable by logic, same tier.
