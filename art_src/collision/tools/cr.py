"""cr.py <base_rows.txt> <rules.txt> <out_rows.txt> : cell rules, inclusive coords.
add x0 y0 x1 y1 -> '#' becomes '.' ; sub x0 y0 x1 y1 -> '.' becomes '#'. Other chars untouched."""
import sys
rows = [list(r) for r in open(sys.argv[1], encoding='utf-8').read().split('\n')]
for ln in open(sys.argv[2], encoding='utf-8'):
    p = ln.split('#', 1)[0].split() if not ln.lstrip().startswith('#') else []
    if not p: continue
    op = p[0]; x0, y0, x1, y1 = map(int, p[1:5])
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            c = rows[y][x]
            if op == 'add' and c == '#': rows[y][x] = '.'
            if op == 'sub' and c == '.': rows[y][x] = '#'
open(sys.argv[3], 'w', encoding='utf-8').write('\n'.join(''.join(r) for r in rows))
