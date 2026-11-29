"""Disguises a puzzle without changing its logic.

Relabelling digits, swapping bands/stacks, swapping rows within a band or
columns within a stack, and transposing all map valid grids to valid grids
and every solving step to an equivalent step, so a disguised puzzle needs
exactly the same techniques. The app uses the same rules (Dart port).
"""
import random


def random_transform(rng):
    def perm3():
        p = [0, 1, 2]
        rng.shuffle(p)
        return p

    bands, stacks = perm3(), perm3()
    rows = [b * 3 + r for b in bands for r in perm3()]
    cols = [s * 3 + c for s in stacks for c in perm3()]
    digits = list(range(1, 10))
    rng.shuffle(digits)
    relabel = [0] + digits
    return rows, cols, relabel, rng.random() < 0.5


def apply(grid, t):
    rows, cols, relabel, transpose = t
    out = [0] * 81
    for r in range(9):
        for c in range(9):
            sr, sc = rows[r], cols[c]
            if transpose:
                sr, sc = sc, sr
            out[r * 9 + c] = relabel[grid[sr * 9 + sc]]
    return out


def disguise(puzzle, solution, rng=random):
    t = random_transform(rng)
    return apply(puzzle, t), apply(solution, t)
