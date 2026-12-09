"""Pull every rows grid out of data/fieldmaps.gd: field maps (key 'rows' at top level of a floor) and rooms."""
import re, json, sys
src = open(sys.argv[1], encoding='utf-8').read()
out = {}
# find all "rows": [ ... ] occurrences with the nearest preceding key context
for m in re.finditer(r'"rows":\s*\[', src):
    i = m.end(); depth = 1; j = i
    while depth:
        c = src[j]
        if c == '[': depth += 1
        elif c == ']': depth -= 1
        j += 1
    body = src[m.end() - 1:j]
    rows = [json.loads(q) for q in re.findall(r'"(?:[^"\\]|\\.)*"', body)]
    ctx = src[max(0, m.start() - 400):m.start()]
    rm = re.findall(r'"(\w+)":\s*\{"name"', ctx)
    fl = re.findall(r'^\t(\d+):\s*\{', src[:m.start()], re.M)
    key = f"f{fl[-1] if fl else '?'}_{rm[-1] if rm else 'field'}"
    if key in out: key += '_2'
    out[key] = {'rows': rows, 'start': m.start(), 'w': len(rows[0]), 'h': len(rows)}
json.dump(out, open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
for k, v in out.items(): print(k, v['w'], v['h'])
