# 第三〜六層の町。PCで描いた全景 (art_src/town/fN_town.png) と歩ける範囲のマスク、施設の座標 (fN_town_poi.json) から作る。
# 町は各層の rooms["town"] になり、層に着いたらまず町に立つ。上の門 (D) からフィールドへ出る。
# 1マス = 絵の32ドット（48x32マス）。
#   N 住人（宿屋の主人・物知り）  M 店（shop: "equip" / "item"）  S 見どころ（spot: concert / hangout / lore）  C 宝箱（プレゼント）
import os, json, collections
from PIL import Image
import town_text as TT

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "town")
T = "towner"
CELL = 32


def _grid(fl):
    mask = Image.open(os.path.join(SRC, "f%d_town_mask.png" % fl)).convert("L")
    w, h = mask.size[0] // CELL, mask.size[1] // CELL
    px = mask.load()
    g = []
    for y in range(h):
        row = []
        for x in range(w):
            n = 0
            for yy in range(y * CELL + 2, y * CELL + CELL, 4):
                for xx in range(x * CELL + 2, x * CELL + CELL, 4):
                    if px[xx, yy] > 127:
                        n += 1
            row.append("." if n >= 26 else "#")   # 64点のうち4割以上が歩ける
        g.append(row)
    return g


def _tile(p):
    return (int(p[0]) // CELL, int(p[1]) // CELL)


START = [None]


def _blocks_path(g, x, y):
    # そこに物を置くと、歩ける場所が分断されるか
    if START[0] is None:
        return False
    before = len(_reach(g, START[0]))
    g[y][x] = "#"
    after = len(_reach(g, START[0]))
    g[y][x] = "."
    return after < before - 1


def _nearest_free(g, p, taken, solid=True):
    # 施設の座標から一番近い歩けるマス（ほかの物と重ならず、道をふさがない）
    sx, sy = _tile(p)
    h, w = len(g), len(g[0])
    seen = {(sx, sy)}
    q = collections.deque([(sx, sy)])
    while q:
        x, y = q.popleft()
        if 0 <= x < w and 0 <= y < h and g[y][x] == "." and (x, y) not in taken and not (solid and _blocks_path(g, x, y)):
            return (x, y)
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            n = (x + dx, y + dy)
            if n not in seen and 0 <= n[0] < w and 0 <= n[1] < h:
                seen.add(n)
                q.append(n)
    raise RuntimeError("no free tile near %s" % (p,))


def _reach(g, start):
    h, w = len(g), len(g[0])
    seen = {start}
    q = collections.deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and g[ny][nx] in ".PD":
                seen.add((nx, ny))
                q.append((nx, ny))
    return seen


def _keep_main_area(g, start):
    # スタートからつながっていない小さな切れ端は壁にする
    r = _reach(g, start)
    for y in range(len(g)):
        for x in range(len(g[0])):
            if g[y][x] == "." and (x, y) not in r:
                g[y][x] = "#"


def town(fl):
    poi = json.load(open(os.path.join(SRC, "f%d_town_poi.json" % fl), encoding="utf-8"))
    g = _grid(fl)
    START[0] = None
    ax, ay = _nearest_free(g, poi["arrive"], set())
    # 着いた階段のマスと、その上下も歩けるようにしておく
    g[ay][ax] = "P"
    _keep_main_area(g, (ax, ay))
    START[0] = (ax, ay)
    objects = {}
    taken = {(ax, ay)}

    def put(p, ch, props, avoid_path=True):
        x, y = _nearest_free(g, p, taken)
        g[y][x] = ch
        taken.add((x, y))
        objects["%d,%d" % (x, y)] = props
        return (x, y)

    # 門（フィールドへ）：門の座標にいちばん近い歩けるマス
    gx, gy = _nearest_free(g, poi["gate"], taken, False)
    g[gy][gx] = "D"
    taken.add((gx, gy))
    objects["%d,%d" % (gx, gy)] = {"exit": "field"}
    txt = TT.TOWNS[fl]
    # 宿屋と武器・防具屋は、建物の入口の扉から中へ入る
    for key, rid in (("inn", "inn"), ("weapon_armor", "armory")):
        dx, dy = _nearest_free(g, poi[key], taken, False)
        g[dy][dx] = "D"
        taken.add((dx, dy))
        objects["%d,%d" % (dx, dy)] = {"door": rid}
    put(poi["item"], "M", {"shop": "item", "reach": 2, "label": "道具"})
    put(poi["stage_audience"], "S", {"spot": "concert", "label": "ナインの歌"})
    benches = poi.get("benches", [])
    for i, hang in enumerate(txt["hangouts"]):
        p = benches[i % len(benches)] if benches else poi["plaza"]
        put(p, "S", {"spot": "hangout", "id": hang, "label": "ひと休み"})
    put(poi["stall"], "N", {"cid": T, "quiz": fl, "reach": 2, "label": "物知り", "sprite": "towner"})
    lore_p = poi.get("shrine") or poi.get("telescope") or poi.get("well") or poi["plaza"]
    put(lore_p, "S", {"spot": "lore", "id": "lore%d" % fl, "label": "調べる"})
    for i, p in enumerate(poi.get("nooks", [])[:len(txt["presents"])]):
        put(p, "C", {"present": txt["presents"][i]})
    # 全部たどり着けるか（物は通れないので、物の隣のマスまで行ければよい）
    r = _reach(g, (ax, ay))
    bad = []
    for k in objects:
        x, y = map(int, k.split(","))
        if g[y][x] == "D":
            if (x, y) not in r:
                bad.append("gate")
            continue
        if not any((x + dx, y + dy) in r for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0))):
            bad.append(k)
    # 物で道がふさがれていないか（物がない場合に歩けるマスが、全部まだ歩けるか）
    free = _reach([["." if c in "NMSC" else c for c in row] for row in g], (ax, ay))
    cut = [t for t in free if g[t[1]][t[0]] == "." and t not in r]
    if cut:
        bad.append("cut %d tiles" % len(cut))
    if bad:
        print("F%d town unreachable:" % fl, bad)
    rows = ["".join(r) for r in g]
    return {"name": txt["name"], "kind": "town", "rows": rows, "objects": objects}


# ---------------- 建物の中（PCで描いた 1536x1024 を半分の 768x512 = 24x16マスに）
ROOMS_SRC = os.path.join(SRC, "rooms")
PAINT_OUT = os.path.join(HERE, "..", "..", "assets", "field_paint")
RCELL = 64   # 元の絵での1マス


def interior(fl, kind):
    mask = Image.open(os.path.join(ROOMS_SRC, "f%d_%s_mask.png" % (fl, kind))).convert("L")
    px = mask.load()
    w, h = mask.size[0] // RCELL, mask.size[1] // RCELL
    g = []
    for y in range(h):
        row = []
        for x in range(w):
            n = 0
            for yy in range(y * RCELL + 4, y * RCELL + RCELL, 8):
                for xx in range(x * RCELL + 4, x * RCELL + RCELL, 8):
                    if px[xx, yy] > 127:
                        n += 1
            row.append("." if n >= 32 else "#")   # 64点のうち半分以上が歩ける
        g.append(row)
    # 出口：下の真ん中（元の絵の x 672〜864）で、いちばん下の歩けるマス
    cols = [x for x in range(w) if 672 <= x * RCELL + RCELL // 2 <= 864]
    by = max(y for y in range(h) for x in cols if g[y][x] == ".")
    door = [(x, by) for x in cols if g[by][x] == "."]
    for (x, y) in door:
        g[y][x] = "D"
    _keep_main_area(g, door[0])
    objects = {}
    for (x, y) in door:
        objects["%d,%d" % (x, y)] = {"exit": "town"}
    txt = TT.TOWNS[fl]
    START[0] = door[0]
    taken = set(door)
    if kind == "inn":
        p = TT.ROOM_SPOTS[fl]["inn"]
        x, y = _nearest_free_r(g, p, taken)
        g[y][x] = "N"
        objects["%d,%d" % (x, y)] = {"cid": T, "inn": True, "reach": 2, "label": "泊まる", "lines": txt["inn"]}
        name = txt["inn_name"]
    else:
        p = TT.ROOM_SPOTS[fl]["armory"]
        x, y = _nearest_free_r(g, p, taken)
        g[y][x] = "M"
        objects["%d,%d" % (x, y)] = {"shop": "equip", "reach": 2.2, "label": "武器・防具を買う"}
        name = txt["armory_name"]
    START[0] = None
    r = _reach(g, door[0])
    x, y = map(int, list(objects.keys())[-1].split(","))
    if not any((x + dx, y + dy) in r for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0))):
        print("F%d %s: keeper unreachable" % (fl, kind))
    # 絵を半分にして assets へ
    out = os.path.join(PAINT_OUT, "f%d_%s.png" % (fl, kind))
    src = os.path.join(ROOMS_SRC, "f%d_%s.png" % (fl, kind))
    if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(src):
        Image.open(src).convert("RGB").resize((w * 32, h * 32), Image.LANCZOS).save(out)
    return {"name": name, "kind": "house", "rows": ["".join(r) for r in g], "objects": objects}


def _nearest_free_r(g, p, taken):
    return _nearest_free(g, (p[0] // 2, p[1] // 2), taken)   # 元の絵の座標 → 1マス32ドットの座標


def rooms(fl):
    return {"town": get(fl), "inn": interior(fl, "inn"), "armory": interior(fl, "armory")}


TOWNS = {fl: None for fl in (3, 4, 5, 6)}


def get(fl):
    if TOWNS[fl] is None:
        TOWNS[fl] = town(fl)
    return TOWNS[fl]


if __name__ == "__main__":
    for fl in (3, 4, 5, 6):
        t = get(fl)
        print("=" * 8, fl, t["name"])
        for i, r in enumerate(t["rows"]):
            print("%2d %s" % (i, r))


def add_return_door(m):
    # フィールドの開始位置のそばに、町へ戻る扉を置く（南を優先）
    px, py = [(x, y) for y in range(m.h) for x in range(m.w) if m.g[y][x] == "P"][0]
    for dx, dy in ((0, 1), (-1, 0), (1, 0), (0, -1), (-1, 1), (1, 1)):
        x, y = px + dx, py + dy
        if m.g[y][x] in ".,:\"":
            m.put(x, y, "D", door="town")
            return (x, y)
    raise RuntimeError("no room for the town door near P")
