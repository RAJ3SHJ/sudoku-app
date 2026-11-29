"""Human-style Sudoku solver and grader for the Incredible Sudoku puzzle miner.

Grades a puzzle by applying logical techniques from simplest to hardest,
never guessing. Tiers follow SudokuWiki's widely used scale:

  1 Basic      singles, pointing/claiming, naked and hidden pairs/triples/quads
  2 Tough      X-Wing, Swordfish, XY-Wing, simple colouring, X-chains, XY-chains
  3 Diabolical Jellyfish, XYZ-Wing, unique rectangles (types 1 and 2)
  4 Extreme    finned X-Wing and Swordfish, alternating inference chains (AIC)

Cells are 0..80 row by row; candidates are bitmasks with bits 1..9.
"""
import itertools
from collections import deque

ROWS = [[r * 9 + c for c in range(9)] for r in range(9)]
COLS = [[r * 9 + c for r in range(9)] for c in range(9)]
BOXES = [[(br + r) * 9 + bc + c for r in range(3) for c in range(3)]
         for br in (0, 3, 6) for bc in (0, 3, 6)]
UNITS = ROWS + COLS + BOXES
ROW_OF = [i // 9 for i in range(81)]
COL_OF = [i % 9 for i in range(81)]
BOX_OF = [(i // 27) * 3 + (i % 9) // 3 for i in range(81)]
PEERS = []
for _i in range(81):
    _s = set(ROWS[ROW_OF[_i]]) | set(COLS[COL_OF[_i]]) | set(BOXES[BOX_OF[_i]])
    _s.discard(_i)
    PEERS.append(sorted(_s))
PEERSET = [set(p) for p in PEERS]
UNITS_OF = [(ROW_OF[i], 9 + COL_OF[i], 18 + BOX_OF[i]) for i in range(81)]
BIT = [1 << d for d in range(10)]
POP = [bin(m).count('1') for m in range(1024)]
DIGITS = [[d for d in range(1, 10) if m & (1 << d)] for m in range(1024)]

# name -> (tier, score). Order of ORDER below is the order tried.
TECH = {
    'hidden_single': (1, 10), 'naked_single': (1, 15),
    'pointing': (1, 40), 'claiming': (1, 45),
    'naked_pair': (1, 50), 'hidden_pair': (1, 60),
    'naked_triple': (1, 80), 'hidden_triple': (1, 100),
    'naked_quad': (1, 120), 'hidden_quad': (1, 140),
    'x_wing': (2, 150), 'xy_wing': (2, 160), 'simple_colouring': (2, 180),
    'swordfish': (2, 200), 'x_chain': (2, 220), 'xy_chain': (2, 240),
    'xyz_wing': (3, 300), 'unique_rect_1': (3, 320), 'unique_rect_2': (3, 340),
    'jellyfish': (3, 360),
    'finned_x_wing': (4, 450), 'finned_swordfish': (4, 500), 'aic': (4, 600),
}
TIER_NAMES = {0: 'none', 1: 'Basic', 2: 'Tough', 3: 'Diabolical', 4: 'Extreme'}


class Board:
    def __init__(self, values):
        self.v = list(values)
        self.c = [0] * 81
        for i in range(81):
            if self.v[i] == 0:
                m = 0x3FE
                for p in PEERS[i]:
                    if self.v[p]:
                        m &= ~BIT[self.v[p]]
                self.c[i] = m

    def place(self, i, d):
        self.v[i] = d
        self.c[i] = 0
        b = ~BIT[d]
        for p in PEERS[i]:
            self.c[p] &= b

    def elim(self, cells, mask):
        changed = False
        for i in cells:
            if self.c[i] & mask:
                self.c[i] &= ~mask
                changed = True
        return changed

    def where(self, unit, d):
        b = BIT[d]
        return [i for i in unit if self.c[i] & b]


# ---------------------------------------------------------------- Basic

def hidden_single(g):
    for u in UNITS:
        for d in range(1, 10):
            w = g.where(u, d)
            if len(w) == 1:
                g.place(w[0], d)
                return True
    return False


def naked_single(g):
    for i in range(81):
        if g.v[i] == 0 and POP[g.c[i]] == 1:
            g.place(i, DIGITS[g.c[i]][0])
            return True
    return False


def pointing(g):
    for bi, b in enumerate(BOXES):
        for d in range(1, 10):
            w = g.where(b, d)
            if len(w) < 2:
                continue
            if len({ROW_OF[i] for i in w}) == 1:
                if g.elim([i for i in ROWS[ROW_OF[w[0]]] if BOX_OF[i] != bi], BIT[d]):
                    return True
            if len({COL_OF[i] for i in w}) == 1:
                if g.elim([i for i in COLS[COL_OF[w[0]]] if BOX_OF[i] != bi], BIT[d]):
                    return True
    return False


def claiming(g):
    for k in range(9):
        for d in range(1, 10):
            for line, same in ((ROWS[k], ROW_OF), (COLS[k], COL_OF)):
                w = g.where(line, d)
                if len(w) >= 2 and len({BOX_OF[i] for i in w}) == 1:
                    rest = [i for i in BOXES[BOX_OF[w[0]]] if same[i] != k]
                    if g.elim(rest, BIT[d]):
                        return True
    return False


def naked_subset(n):
    def tech(g):
        for u in UNITS:
            cells = [i for i in u if g.v[i] == 0 and 2 <= POP[g.c[i]] <= n]
            for combo in itertools.combinations(cells, n):
                m = 0
                for i in combo:
                    m |= g.c[i]
                if POP[m] == n:
                    if g.elim([i for i in u if g.v[i] == 0 and i not in combo], m):
                        return True
        return False
    return tech


def hidden_subset(n):
    def tech(g):
        for u in UNITS:
            pos = {}
            for d in range(1, 10):
                w = g.where(u, d)
                if 1 <= len(w) <= n:
                    pos[d] = w
            for combo in itertools.combinations(sorted(pos), n):
                cells = set()
                for d in combo:
                    cells.update(pos[d])
                if len(cells) == n:
                    keep = 0
                    for d in combo:
                        keep |= BIT[d]
                    changed = False
                    for i in cells:
                        if g.c[i] & ~keep:
                            g.c[i] &= keep
                            changed = True
                    if changed:
                        return True
        return False
    return tech


# ---------------------------------------------------------------- Fish

def _lines(g, d, by_row):
    """[(line index, set of cross positions)] for digit d."""
    base = ROWS if by_row else COLS
    cross = COL_OF if by_row else ROW_OF
    out = []
    for k, u in enumerate(base):
        w = {cross[i] for i in u if g.c[i] & BIT[d]}
        if w:
            out.append((k, w))
    return out


def fish(n):
    def tech(g):
        for d in range(1, 10):
            for by_row in (True, False):
                lines = [(k, w) for k, w in _lines(g, d, by_row) if 2 <= len(w) <= n]
                cover_units = COLS if by_row else ROWS
                own = ROW_OF if by_row else COL_OF
                for combo in itertools.combinations(lines, n):
                    covers = set().union(*(w for _, w in combo))
                    if len(covers) != n:
                        continue
                    bases = {k for k, _ in combo}
                    targets = [i for x in covers for i in cover_units[x] if own[i] not in bases]
                    if g.elim(targets, BIT[d]):
                        return True
        return False
    return tech


def finned_fish(n):
    """A fish whose base lines have extra 'fin' candidates, all in one box.
    Either the fish holds or a fin is true; cells seeing every fin and lying
    in a cover line can lose the digit either way."""
    def tech(g):
        for d in range(1, 10):
            for by_row in (True, False):
                base_units = ROWS if by_row else COLS
                cover_units = COLS if by_row else ROWS
                cross = COL_OF if by_row else ROW_OF
                own = ROW_OF if by_row else COL_OF
                lines = [(k, w) for k, w in _lines(g, d, by_row) if 2 <= len(w) <= n + 2]
                for combo in itertools.combinations(lines, n):
                    bases = {k for k, _ in combo}
                    allx = set().union(*(w for _, w in combo))
                    if len(allx) <= n:
                        continue  # plain fish, handled elsewhere
                    for covers in itertools.combinations(sorted(allx), n):
                        cs = set(covers)
                        fins = [i for k in bases for i in base_units[k]
                                if g.c[i] & BIT[d] and cross[i] not in cs]
                        if not fins or len({BOX_OF[f] for f in fins}) != 1:
                            continue
                        # every base line must still touch the cover set
                        if any(not (w & cs) for _, w in combo):
                            continue
                        targets = [i for x in cs for i in cover_units[x]
                                   if own[i] not in bases and g.c[i] & BIT[d]
                                   and all(f in PEERSET[i] for f in fins)]
                        if g.elim(targets, BIT[d]):
                            return True
        return False
    return tech


# ---------------------------------------------------------------- Wings

def xy_wing(g):
    for p in range(81):
        if g.v[p] or POP[g.c[p]] != 2:
            continue
        a, b = DIGITS[g.c[p]]
        wings = [i for i in PEERS[p] if g.v[i] == 0 and POP[g.c[i]] == 2]
        for w1 in wings:
            m1 = g.c[w1]
            if not (m1 & BIT[a]) or (m1 & BIT[b]):
                continue
            z = m1 & ~BIT[a]
            for w2 in wings:
                if w2 != w1 and g.c[w2] == (BIT[b] | z):
                    if g.elim([i for i in PEERSET[w1] & PEERSET[w2] if i != p], z):
                        return True
    return False


def xyz_wing(g):
    for p in range(81):
        if g.v[p] or POP[g.c[p]] != 3:
            continue
        pm = g.c[p]
        wings = [i for i in PEERS[p] if g.v[i] == 0 and POP[g.c[i]] == 2
                 and (g.c[i] & ~pm) == 0]
        for w1, w2 in itertools.combinations(wings, 2):
            if g.c[w1] == g.c[w2]:
                continue
            z = g.c[w1] & g.c[w2]
            if POP[z] == 1 and g.elim(list(PEERSET[p] & PEERSET[w1] & PEERSET[w2]), z):
                return True
    return False


def simple_colouring(g):
    for d in range(1, 10):
        adj = {}
        for u in UNITS:
            w = g.where(u, d)
            if len(w) == 2:
                a, b = w
                adj.setdefault(a, set()).add(b)
                adj.setdefault(b, set()).add(a)
        seen = set()
        for start in adj:
            if start in seen:
                continue
            comp = {start: 0}
            stack = [start]
            while stack:
                x = stack.pop()
                for y in adj[x]:
                    if y not in comp:
                        comp[y] = 1 - comp[x]
                        stack.append(y)
            seen.update(comp)
            if len(comp) < 4:
                continue
            groups = [[i for i in comp if comp[i] == k] for k in (0, 1)]
            for grp in groups:
                if any(b in PEERSET[a] for a, b in itertools.combinations(grp, 2)):
                    if g.elim(grp, BIT[d]):
                        return True
            targets = [i for i in range(81) if g.c[i] & BIT[d] and i not in comp
                       and any(x in PEERSET[i] for x in groups[0])
                       and any(x in PEERSET[i] for x in groups[1])]
            if g.elim(targets, BIT[d]):
                return True
    return False


# ---------------------------------------------------------------- Unique rectangles
# Valid only for puzzles with exactly one solution, which the miner checks.

def _rectangles(g):
    for r1, r2 in itertools.combinations(range(9), 2):
        for c1, c2 in itertools.combinations(range(9), 2):
            cells = [r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2]
            if len({BOX_OF[i] for i in cells}) != 2:
                continue
            if any(g.v[i] for i in cells):
                continue
            yield cells


def unique_rect_1(g):
    for cells in _rectangles(g):
        bival = [i for i in cells if POP[g.c[i]] == 2]
        if len(bival) != 3 or len({g.c[i] for i in bival}) != 1:
            continue
        ab = g.c[bival[0]]
        (other,) = [i for i in cells if i not in bival]
        if g.c[other] & ab == ab and POP[g.c[other]] > 2:
            g.c[other] &= ~ab
            return True
    return False


def unique_rect_2(g):
    for cells in _rectangles(g):
        bival = [i for i in cells if POP[g.c[i]] == 2]
        if len(bival) != 2 or g.c[bival[0]] != g.c[bival[1]]:
            continue
        ab = g.c[bival[0]]
        others = [i for i in cells if i not in bival]
        # the two bivalue cells must share a row or column (a "floor")
        if not (ROW_OF[bival[0]] == ROW_OF[bival[1]] or COL_OF[bival[0]] == COL_OF[bival[1]]):
            continue
        if g.c[others[0]] != g.c[others[1]]:
            continue
        extra = g.c[others[0]] & ~ab
        if g.c[others[0]] & ab != ab or POP[extra] != 1:
            continue
        targets = [i for i in PEERSET[others[0]] & PEERSET[others[1]]]
        if g.elim(targets, extra):
            return True
    return False


# ---------------------------------------------------------------- Chains
# Nodes are candidates (cell, digit). A strong link means "if one is false,
# the other is true"; a weak link means "they cannot both be true".
# Starting from "A is false" and alternating strong and weak links, every
# node reached as "true" is a node Z with "A or Z". Any candidate that sees
# both A and Z can be removed.

def _strong_links(g, mode):
    links = {}

    def add(a, b):
        links.setdefault(a, set()).add(b)
        links.setdefault(b, set()).add(a)

    if mode in ('x', 'aic'):
        for u in UNITS:
            for d in range(1, 10):
                w = g.where(u, d)
                if len(w) == 2:
                    add((w[0], d), (w[1], d))
    if mode in ('xy', 'aic'):
        for i in range(81):
            if g.v[i] == 0 and POP[g.c[i]] == 2:
                a, b = DIGITS[g.c[i]]
                add((i, a), (i, b))
    return links


def _sees(n1, n2):
    """Weak link: two different candidates that can't both be true."""
    (i, a), (j, b) = n1, n2
    if n1 == n2:
        return False
    if i == j:
        return True
    return a == b and j in PEERSET[i]


def _weak_neighbours(g, node, mode):
    i, d = node
    out = []
    if mode in ('x', 'xy', 'aic'):  # same digit, other cells in the same units
        for j in PEERS[i]:
            if g.c[j] & BIT[d]:
                out.append((j, d))
    if mode == 'aic':  # other digits in the same cell
        for e in DIGITS[g.c[i]]:
            if e != d:
                out.append((i, e))
    return out


def chain(mode, max_links=14):
    def tech(g):
        strong = _strong_links(g, mode)
        if not strong:
            return False
        cands = [(i, d) for i in range(81) for d in DIGITS[g.c[i]]]
        for a in strong:
            # BFS over (node, is_true); start: a is false.
            dist = {(a, False): 0}
            q = deque([(a, False)])
            ends = []
            while q:
                node, is_true = q.popleft()
                k = dist[(node, is_true)]
                if k >= max_links:
                    continue
                nxt = (strong.get(node, ()) if not is_true
                       else _weak_neighbours(g, node, mode))
                for m in nxt:
                    if mode == 'xy' and is_true and m[0] == node[0]:
                        continue
                    st = (m, not is_true)
                    if st not in dist:
                        dist[st] = k + 1
                        q.append(st)
                        if not is_true and m != a:
                            ends.append(m)
            see_a = [t for t in cands if _sees(t, a)]
            if not see_a:
                continue
            for z in ends:  # nearest first, so the shortest chain wins
                # XY-chains must start and end on the same digit.
                if mode == 'xy' and z[1] != a[1]:
                    continue
                for t in see_a:
                    if t != z and _sees(t, z) and g.c[t[0]] & BIT[t[1]]:
                        g.c[t[0]] &= ~BIT[t[1]]
                        return True
        return False
    return tech


ORDER = [
    ('hidden_single', hidden_single), ('naked_single', naked_single),
    ('pointing', pointing), ('claiming', claiming),
    ('naked_pair', naked_subset(2)), ('hidden_pair', hidden_subset(2)),
    ('naked_triple', naked_subset(3)), ('hidden_triple', hidden_subset(3)),
    ('naked_quad', naked_subset(4)), ('hidden_quad', hidden_subset(4)),
    ('x_wing', fish(2)), ('xy_wing', xy_wing), ('simple_colouring', simple_colouring),
    ('swordfish', fish(3)), ('x_chain', chain('x')), ('xy_chain', chain('xy')),
    ('xyz_wing', xyz_wing), ('unique_rect_1', unique_rect_1),
    ('unique_rect_2', unique_rect_2), ('jellyfish', fish(4)),
    ('finned_x_wing', finned_fish(2)), ('finned_swordfish', finned_fish(3)),
    ('aic', chain('aic')),
]
assert [n for n, _ in ORDER] == list(TECH)


def grade(values, max_tier=4, on_step=None):
    """Solve by logic. Returns dict(solved, tier, score, steps, values)."""
    g = Board(values)
    tier, score, steps = 0, 0, {}
    techs = [(n, f) for n, f in ORDER if TECH[n][0] <= max_tier]
    while 0 in g.v:
        for n, f in techs:
            if f(g):
                t, s = TECH[n]
                tier = max(tier, t)
                score += s
                steps[n] = steps.get(n, 0) + 1
                if on_step:
                    on_step(n, g)
                break
        else:
            return dict(solved=False, tier=tier, score=score, steps=steps, values=g.v)
    return dict(solved=True, tier=tier, score=score, steps=steps, values=g.v)
