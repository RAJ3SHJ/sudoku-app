"""Random full grids and a brute-force solution counter (for uniqueness)."""
import random


def cands(g, i):
    r, c = divmod(i, 9)
    used = set()
    for k in range(9):
        used.add(g[r * 9 + k])
        used.add(g[k * 9 + c])
    br, bc = r // 3 * 3, c // 3 * 3
    for rr in range(br, br + 3):
        for cc in range(bc, bc + 3):
            used.add(g[rr * 9 + cc])
    return [v for v in range(1, 10) if v not in used]


def count(g, limit=2):
    """Number of solutions of g, stopping at limit. Modifies g temporarily."""
    best, bc = -1, None
    for i in range(81):
        if g[i] == 0:
            cs = cands(g, i)
            if not cs:
                return 0
            if bc is None or len(cs) < len(bc):
                best, bc = i, cs
            if len(cs) == 1:
                break
    if best == -1:
        return 1
    n = 0
    for v in bc:
        g[best] = v
        n += count(g, limit - n)
        g[best] = 0
        if n >= limit:
            break
    return n


def fill(g):
    """Fills g with a random valid grid."""
    for i in range(81):
        if g[i] == 0:
            cs = cands(g, i)
            random.shuffle(cs)
            for v in cs:
                g[i] = v
                if fill(g):
                    return True
            g[i] = 0
            return False
    return True
