"""Soundness test: no technique may ever remove the correct answer.

Builds random minimal puzzles (unique solution), solves them with every
technique, and after each step checks the grid against the true solution.
"""
import collections
import random
import sys
import time

from gen_base import count, fill
from solver import BIT, TECH, grade


def minimal_puzzle(rng_seed):
    random.seed(rng_seed)
    g = [0] * 81
    fill(g)
    sol = g[:]
    order = list(range(81))
    random.shuffle(order)
    for i in order:
        v = g[i]
        g[i] = 0
        if count(g[:]) != 1:
            g[i] = v
    return g, sol


def main(n):
    used = collections.Counter()
    tiers = collections.Counter()
    t0 = time.time()
    for k in range(n):
        puzzle, sol = minimal_puzzle(1000 + k)

        def check(name, b):
            used[name] += 1
            for i in range(81):
                if b.v[i]:
                    assert b.v[i] == sol[i], f'{name} placed a wrong number (puzzle {k})'
                else:
                    assert b.c[i] & BIT[sol[i]], f'{name} removed the correct digit (puzzle {k})'

        r = grade(puzzle, on_step=check)
        tiers[r['tier'] if r['solved'] else 'unsolved'] += 1
        if r['solved']:
            assert r['values'] == sol
    print(f'{n} puzzles in {time.time() - t0:.0f}s, all steps sound')
    print('tiers:', dict(tiers))
    print('techniques used:', {t: used[t] for t in TECH})
    missing = [t for t in TECH if used[t] == 0]
    print('never used:', missing)


if __name__ == '__main__':
    main(int(sys.argv[1]) if len(sys.argv) > 1 else 100)
