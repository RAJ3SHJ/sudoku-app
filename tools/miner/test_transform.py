"""Checks that disguised puzzles stay valid, unique and equally hard."""
import random

from gen_base import count
from solver import grade
from yield_test import minimal_puzzle
from transform import disguise

random.seed(31)
rng = random.Random(5)
found = tier_same = checked = 0
score_diff = []
while found < 25:
    p = minimal_puzzle()
    r = grade(p)
    if not (r['solved'] and r['tier'] == 4):
        continue
    found += 1
    for _ in range(4):
        q, qs = disguise(p, r['values'], rng)
        assert count(q[:]) == 1, 'disguised puzzle lost its unique solution'
        rq = grade(q)
        assert rq['solved'], 'disguised puzzle became unsolvable by logic'
        assert rq['values'] == qs, 'disguised solution mismatch'
        checked += 1
        tier_same += rq['tier'] == r['tier']
        score_diff.append(abs(rq['score'] - r['score']) / r['score'])
score_diff.sort()
print(f'{found} extreme puzzles x 4 disguises = {checked} checks')
print(f'all unique, all solvable by logic, solutions match')
print(f'same tier: {tier_same}/{checked}')
print(f'score change: median {score_diff[len(score_diff) // 2]:.1%}, max {score_diff[-1]:.1%}')
