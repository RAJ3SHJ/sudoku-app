"""Mines Extreme puzzles for the Incredible Sudoku library.

A puzzle is kept only if it:
  - has exactly one solution (checked by brute force),
  - is solved completely by logic, with no guessing,
  - needs at least 2 Extreme-tier steps and at least 4 steps of Tough or harder,
    so it is hard throughout rather than easy with one bottleneck.

Usage: python3 mine.py OUT.jsonl SECONDS [WORKERS]
Each output line: {"p": puzzle, "s": solution, "score": n, "adv": n, "ext": n}
"""
import json
import multiprocessing as mp
import os
import random
import sys
import time

from solver import TECH, grade
from yield_test import minimal_puzzle

MIN_EXTREME_STEPS = 2
MIN_ADVANCED_STEPS = 4


def worker(seed, deadline, q):
    random.seed(seed)
    while time.time() < deadline:
        p = minimal_puzzle()
        r = grade(p)
        if not (r['solved'] and r['tier'] == 4):
            continue
        adv = sum(k for t, k in r['steps'].items() if TECH[t][0] >= 2)
        ext = sum(k for t, k in r['steps'].items() if TECH[t][0] == 4)
        if adv < MIN_ADVANCED_STEPS or ext < MIN_EXTREME_STEPS:
            continue
        q.put({'p': ''.join(map(str, p)), 's': ''.join(map(str, r['values'])),
               'score': r['score'], 'adv': adv, 'ext': ext})
    q.put(None)


def main(out, seconds, workers):
    deadline = time.time() + seconds
    q = mp.Queue()
    procs = [mp.Process(target=worker, args=(int.from_bytes(os.urandom(4), 'big'), deadline, q))
             for _ in range(workers)]
    for p in procs:
        p.start()
    done = kept = 0
    seen = set()
    with open(out, 'a') as f:
        while done < workers:
            item = q.get()
            if item is None:
                done += 1
                continue
            if item['p'] in seen:
                continue
            seen.add(item['p'])
            f.write(json.dumps(item) + '\n')
            f.flush()
            kept += 1
    for p in procs:
        p.join()
    print(f'kept {kept} puzzles in {seconds:.0f}s with {workers} workers')


if __name__ == '__main__':
    main(sys.argv[1], float(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else os.cpu_count())
