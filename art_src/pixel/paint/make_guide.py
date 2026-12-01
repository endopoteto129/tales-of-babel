"""各層のマップを、今のゲームと同じ並びで 1マス=32ドット の1枚絵に描き出す（描き直しの下絵）。
使い方: python3 make_guide.py 1   → guide_f1.png（遠景が見える所は透明）と mask_f1.png
"""
import re, sys, os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..")
C = 32
def load_rows(f):
    s = open(os.path.join(ROOT, "data/fieldmaps.gd"), encoding="utf-8").read()
    blk = s.split("\t%d: {" % f)[1]
    theme = re.search(r'"theme": "(\w+)"', blk).group(1)
    m = blk.split('"rows": [')[1].split("\t\t],")[0]
    rows = [r.replace('\\"', '"') for r in re.findall(r'"((?:[^"\\]|\\.)*)"', m)]
    return theme, rows
def main(f):
    theme, rows = load_rows(f)
    H, W = len(rows), len(rows[0])
    ch = lambda x, y: rows[y][x] if 0 <= x < W and 0 <= y < H else " "
    wallish = lambda c: c in "# "
    atlas = Image.open(os.path.join(ROOT, "assets/field_detail/%s.png" % theme)).convert("RGBA")
    has_bd = os.path.exists(os.path.join(ROOT, "assets/field_bg/%s.png" % theme))
    deep = lambda x, y: all(wallish(ch(xx, yy)) for yy in range(max(0, y-1), min(H, y+2)) for xx in range(max(0, x-1), min(W, x+2)))
    bd = [[0]*W for _ in range(H)]
    if has_bd:
        cand = [[0]*W for _ in range(H)]; fr = []
        for y in range(H):
            for x in range(W):
                t = ch(x, y)
                if t == " " or (t == "#" and deep(x, y)):
                    cand[y][x] = 1
                    if theme == "grass" or t == " " or x in (0, W-1) or y in (0, H-1):
                        bd[y][x] = 1; fr.append((x, y))
        while fr:
            x, y = fr.pop()
            for dx, dy in ((0,1),(1,0),(0,-1),(-1,0)):
                nx, ny = x+dx, y+dy
                if 0 <= nx < W and 0 <= ny < H and cand[ny][nx] and not bd[ny][nx]:
                    bd[ny][nx] = 1; fr.append((nx, ny))
    show_bd = lambda x, y: not (0 <= x < W and 0 <= y < H) or bd[y][x] == 1
    out = Image.new("RGBA", (W*C, H*C), (0, 0, 0, 0))
    def put(cx, cy, x, y, h=1):
        out.alpha_composite(atlas.crop((cx*C, cy*C, cx*C+C, cy*C+C*h)), (x*C, y*C))
    def nb(x, y, tiles):
        m = 0
        if ch(x, y-1) in tiles: m |= 1
        if ch(x+1, y) in tiles: m |= 2
        if ch(x, y+1) in tiles: m |= 4
        if ch(x-1, y) in tiles: m |= 8
        return m
    def bridge(x, y, south):
        by = y-1 if south else y
        sides = int(ch(x-1, by) == "=") + int(ch(x+1, by) == "=")*2
        if south: return (sides+4, 14)
        wide = ch(x, y+1) == ":" and ch(x, y) == "=" and ch(x, y+2) == "~"
        return (sides, 14 if wide else 12)
    for y in range(H):
        for x in range(W):
            if wallish(ch(x, y)) and not show_bd(x, y) and show_bd(x, y+1) and has_bd:
                e = int(show_bd(x-1, y)) + int(show_bd(x+1, y))*2
                put(e + ((x+y) % 2)*4, 13, x, y+1)
    for y in range(H):
        for x in range(W):
            if show_bd(x, y): continue
            c = ch(x, y); mark = abs(x*37 + y*19 + x*y*11)
            if c == ":":
                if ch(x, y-1) == "=" and ch(x, y+1) == "~": cell = bridge(x, y, True)
                else:
                    r = nb(x, y, ":"); cell = (r % 8, 1 + (r >> 3) + (mark % 2)*2)
            elif c == "#":
                face = not wallish(ch(x, y+1)); cell = (mark % 4 + (4 if face else 0), 7)
            elif c == "~":
                b = 15 ^ nb(x, y, "~="); cell = (b % 8, 8 + (b >> 3))
            elif c == "=": cell = bridge(x, y, False)
            elif c == ",": cell = (6 + mark % 2, 0)
            else: cell = (mark % 6, 0)
            put(cell[0], cell[1], x, y)
    os.makedirs(os.path.join(HERE, "guides"), exist_ok=True)
    out.save(os.path.join(HERE, "guides", "guide_f%d.png" % f))
    # 歩ける所・ふさがっている所の目安（白=歩ける, 灰=壁/崖, 青=水, 黒=透明のまま）
    m = Image.new("RGB", (W, H))
    for y in range(H):
        for x in range(W):
            c = ch(x, y)
            m.putpixel((x, y), (0,0,0) if show_bd(x, y) else (128,128,128) if c == "#" else (60,110,200) if c == "~" else (255,255,255))
    m.resize((W*C, H*C), Image.NEAREST).save(os.path.join(HERE, "guides", "mask_f%d.png" % f))
    print("F%d" % f, theme, W, H, out.size)
if __name__ == "__main__":
    for a in sys.argv[1:]: main(int(a))
