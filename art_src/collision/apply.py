"""python art_src/collision/apply.py   (run from the tales_of_babel root)

Writes art_src/collision/rows/<key>.txt into data/fieldmaps.gd, replacing the matching "rows" array.
Key = f<floor>_<room> (town / inn / armory ...) or f<floor>_field (the floor's own map).
Only '#'/'.' cells differ from before, except f1_field where the boss B moved from 6,3 to 5,5
(B has no "objects" entry, so nothing else needs changing).
"""
import re, os, glob, json

P = 'data/fieldmaps.gd'
src = open(P, encoding='utf-8').read()


def spans(src):
    out = {}
    for m in re.finditer(r'"rows":\s*\[', src):
        j = m.end(); d = 1
        while d:
            d += {'[': 1, ']': -1}.get(src[j], 0); j += 1
        ctx = src[max(0, m.start() - 400):m.start()]
        rm = re.findall(r'"(\w+)":\s*\{"name"', ctx)
        fl = re.findall(r'^\t(\d+):\s*\{', src[:m.start()], re.M)
        out[f"f{fl[-1]}_{rm[-1] if rm else 'field'}"] = (m.end(), j - 1)
    return out


for f in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'rows', '*.txt'))):
    key = os.path.basename(f)[:-4]
    rows = open(f, encoding='utf-8').read().split('\n')
    a, b = spans(src)[key]
    body = src[a:b]
    old = [json.loads(q) for q in re.findall(r'"[^"]*"', body)]
    assert len(old) == len(rows) and all(len(x) == len(y) for x, y in zip(old, rows)), key
    if '\n' in body:   # one row per line (field maps)
        ind = re.search(r'\n([ \t]*)"', body).group(1)
        tail = re.search(r'\n([ \t]*)$', body).group(1)
        new = '\n' + ''.join(f'{ind}"{r}",\n' for r in rows) + tail
    else:              # all on one line (rooms)
        new = ', '.join(f'"{r}"' for r in rows)
    src = src[:a] + new + src[b:]
    print(key, 'cells changed', sum(c1 != c2 for r1, r2 in zip(old, rows) for c1, c2 in zip(r1, r2)))

open(P, 'w', encoding='utf-8', newline='\n').write(src)
