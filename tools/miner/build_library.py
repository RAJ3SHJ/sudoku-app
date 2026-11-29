"""Turns mined puzzles (JSON lines) into the app's library file.

Output: one puzzle per line, "puzzle solution score", sorted from easiest
to hardest Extreme puzzle so progression can climb through it.

Usage: python3 build_library.py library.jsonl [more.jsonl ...] OUT.txt
"""
import json
import sys

from gen_base import count
from solver import grade


def main(inputs, out):
    seen, rows = set(), []
    for path in inputs:
        for line in open(path):
            x = json.loads(line)
            if x['p'] in seen:
                continue
            seen.add(x['p'])
            rows.append(x)

    # Re-verify every puzzle before it ships.
    for x in rows:
        p = [int(ch) for ch in x['p']]
        assert count(p[:]) == 1, 'not unique'
        r = grade(p)
        assert r['solved'] and r['tier'] == 4, 'not Extreme'
        assert ''.join(map(str, r['values'])) == x['s'], 'solution mismatch'

    rows.sort(key=lambda x: x['score'])
    with open(out, 'w') as f:
        for x in rows:
            f.write(f"{x['p']} {x['s']} {x['score']}\n")
    print(f'wrote {len(rows)} puzzles to {out}')


if __name__ == '__main__':
    main(sys.argv[1:-1], sys.argv[-1])
