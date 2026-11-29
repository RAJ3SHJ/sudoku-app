"""Measures how many random minimal puzzles qualify as Extreme, how long
each takes, and what they look like, so we know whether mining a library
of Incredible Sudoku puzzles is practical."""
import collections
import random
import sys
import time

from gen_base import count, fill
from solver import TECH, grade

ADVANCED = {n for n, (t, _) in TECH.items() if t >= 2}


def minimal_puzzle():
    g = [0] * 81
    fill(g)
    order = list(range(81))
    random.shuffle(order)
    for i in order:
        v = g[i]
        g[i] = 0
        if count(g[:]) != 1:
            g[i] = v
    return g


def main(seconds, seed):
    random.seed(seed)
    t0 = time.time()
    n = 0
    tiers = collections.Counter()
    extreme = []
    gen_t = grade_t = 0.0
    while time.time() - t0 < seconds:
        a = time.time()
        p = minimal_puzzle()
        b = time.time()
        r = grade(p)
        c = time.time()
        gen_t += b - a
        grade_t += c - b
        n += 1
        tiers[r['tier'] if r['solved'] else 'unsolved'] += 1
        if r['solved'] and r['tier'] == 4:
            adv = sum(k for t, k in r['steps'].items() if t in ADVANCED)
            ext = sum(k for t, k in r['steps'].items() if TECH[t][0] == 4)
            extreme.append((r['score'], adv, ext, 81 - p.count(0)))
    el = time.time() - t0
    print(f'{n} puzzles in {el:.0f}s ({n / el * 3600:.0f}/hour); '
          f'gen {gen_t / n:.3f}s, grade {grade_t / n:.3f}s each')
    print('tiers:', {TIER_NAME(k): v for k, v in sorted(tiers.items(), key=str)})
    print(f'extreme: {len(extreme)} ({len(extreme) / n:.0%}) -> '
          f'{len(extreme) / el * 3600:.0f} per hour on one core')
    if extreme:
        for label, idx in (('score', 0), ('advanced steps', 1), ('extreme steps', 2), ('clues', 3)):
            xs = sorted(e[idx] for e in extreme)
            q = lambda p: xs[int(p * (len(xs) - 1))]
            print(f'  {label}: min {xs[0]} p25 {q(.25)} median {q(.5)} p75 {q(.75)} max {xs[-1]}')
        bottleneck = sum(1 for e in extreme if e[1] == 1)
        print(f'  single-bottleneck (only 1 advanced step): {bottleneck}')


def TIER_NAME(k):
    return {1: 'Basic', 2: 'Tough', 3: 'Diabolical', 4: 'Extreme'}.get(k, k)


if __name__ == '__main__':
    main(float(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 7)
