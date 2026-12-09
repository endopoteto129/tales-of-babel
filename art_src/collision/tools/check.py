"""check.py grids.json <key> <rows.txt> : reachability from P (and the field exit), objects reachable, diff vs current."""
import sys, json
from collections import deque
g = json.load(open(sys.argv[1], encoding='utf-8')); key = sys.argv[2]
old = g[key]['rows']; new = open(sys.argv[3], encoding='utf-8').read().split('\n')
W, H = len(new[0]), len(new)
assert len(new) == len(old) and all(len(a) == len(b) for a, b in zip(new, old)), 'size'
assert all((a == b) or (a in '#.' and b in '#.') for r0, r1 in zip(old, new) for a, b in zip(r0, r1)), 'special chars moved'
SOLID = '#To~ WHKZ'
def walk(c, gate): return c not in SOLID and c not in 'CMNF?BS' and (gate or c != '+')
for gate in (False, True):
    start = [(x, y) for y in range(H) for x in range(W) if new[y][x] == 'P']
    seen = set(start); q = deque(start)
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in seen and walk(new[ny][nx], gate):
                seen.add((nx, ny)); q.append((nx, ny))
    bad = [f'{new[y][x]}@{x},{y}' for y in range(H) for x in range(W) if new[y][x] not in '#.,:"^=+ ' and not any((x + dx, y + dy) in seen for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)))]
    iso = sum(1 for y in range(H) for x in range(W) if walk(new[y][x], gate) and (x, y) not in seen)
    print(key, 'gate open' if gate else 'gate closed', '| unreachable objects:', bad, '| isolated floor cells:', iso)
ch = sum(a != b for r0, r1 in zip(old, new) for a, b in zip(r0, r1))
print('cells changed vs current:', ch)
