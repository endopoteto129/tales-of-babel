# UI の部品（9スライスの枠・ボタン・飾り）をドットで描き、2倍に拡大して assets/ui/ へ書き出す。
# 世界観：バベルの塔に残る古代文明。夜の藍色の石板に、金の象嵌と青い魔導の光。
# 使い方: python3 art_src/ui/make_ui.py
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui")
S = 2  # ドット1つ = 2px（フィールドと同じ密度）

GOLD = (222, 184, 104, 255)
GOLD_HI = (255, 236, 170, 255)
GOLD_DK = (128, 92, 46, 255)
INK = (6, 6, 14, 255)
BLUE = (110, 200, 255, 255)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def save(im, name):
    im = im.resize((im.width * S, im.height * S), Image.NEAREST)
    im.save(os.path.join(OUT, name))


def grad_fill(im, box, top, bot):
    x0, y0, x1, y1 = box
    d = ImageDraw.Draw(im)
    for y in range(y0, y1 + 1):
        t = (y - y0) / max(1, y1 - y0)
        d.line([(x0, y), (x1, y)], fill=lerp(top, bot, t))


def diamond(d, cx, cy, r, col, edge=None):
    for dy in range(-r, r + 1):
        w = r - abs(dy)
        d.line([(cx - w, cy + dy), (cx + w, cy + dy)], fill=col)
    if edge:
        d.point([(cx, cy - r), (cx - r, cy), (cx + r, cy), (cx, cy + r)], fill=edge)


def star(d, cx, cy, r, col, hi=None):
    """四方に光が伸びる星（物語の「星図」のモチーフ）。"""
    d.line([(cx - r, cy), (cx + r, cy)], fill=col)
    d.line([(cx, cy - r), (cx, cy + r)], fill=col)
    if r >= 3:
        d.rectangle([cx - 1, cy - 1, cx + 1, cy + 1], fill=col)
    d.point((cx, cy), fill=hi or GOLD_HI)


def panel(name, w=40, h=40, top=(30, 24, 82, 236), bot=(12, 10, 38, 242), gold=GOLD, corner=True):
    """大きな窓。外枠の金線＋内側の細い線＋四隅の菱形飾り。9スライス余白は 10 ドット。"""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    grad_fill(im, (1, 1, w - 2, h - 2), top, bot)
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    d.rectangle([1, 1, w - 2, h - 2], outline=gold)
    # 金線の上辺だけ明るく（光が上から当たる）
    d.line([(2, 1), (w - 3, 1)], fill=GOLD_HI if gold == GOLD else gold)
    d.rectangle([2, 2, w - 3, h - 3], outline=INK[:3] + (180,))
    d.rectangle([4, 4, w - 5, h - 5], outline=GOLD_DK[:3] + (150,))
    if corner:
        for cx, cy in [(4, 4), (w - 5, 4), (4, h - 5), (w - 5, h - 5)]:
            d.rectangle([cx - 3, cy - 3, cx + 3, cy + 3], fill=INK)
            d.rectangle([cx - 2, cy - 2, cx + 2, cy + 2], fill=(20, 16, 56, 255))
            star(d, cx, cy, 3, gold)
    save(im, name)


def button(name, fill_top, fill_bot, line, gem=None, glow=None):
    """ボタン。選ばれているときは両端に菱形の宝石、上辺に光。9スライス余白は左右 8・上下 4 ドット。"""
    w, h = 32, 14
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    grad_fill(im, (1, 1, w - 2, h - 2), fill_top, fill_bot)
    # 角を1ドット落として、少し丸みを出す
    d.line([(1, 0), (w - 2, 0)], fill=INK)
    d.line([(1, h - 1), (w - 2, h - 1)], fill=INK)
    d.line([(0, 1), (0, h - 2)], fill=INK)
    d.line([(w - 1, 1), (w - 1, h - 2)], fill=INK)
    d.line([(2, 1), (w - 3, 1)], fill=line)
    d.line([(2, h - 2), (w - 3, h - 2)], fill=line)
    d.line([(1, 2), (1, h - 3)], fill=line)
    d.line([(w - 2, 2), (w - 2, h - 3)], fill=line)
    if glow:
        d.line([(3, 2), (w - 4, 2)], fill=glow)
    if gem:
        for cx in (4, w - 5):
            star(d, cx, h // 2, 2, gem)
    save(im, name)


def ribbon():
    """画面の見出しの帯。左から右へ薄れていく藍の帯に、金の線と左端の菱形。"""
    w, h = 160, 18
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in range(w):
        a = int(220 * (1.0 - max(0.0, (x - 40) / (w - 40)) ** 1.2))
        d.line([(x, 2), (x, h - 3)], fill=(22, 18, 60, a))
        ga = int(255 * (1.0 - max(0.0, (x - 20) / (w - 20))))
        d.point((x, h - 2), fill=GOLD[:3] + (ga,))
        d.point((x, 1), fill=GOLD_DK[:3] + (ga // 2,))
    diamond(d, 4, h // 2, 3, INK)
    diamond(d, 4, h // 2, 2, GOLD, GOLD_HI)
    save(im, "ribbon.png")


def divider():
    w, h = 120, 5
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in range(w):
        t = abs(x - w / 2) / (w / 2)
        a = int(255 * max(0.0, 1.0 - t) ** 0.7)
        d.point((x, 2), fill=GOLD[:3] + (a,))
    diamond(d, w // 2, 2, 2, GOLD, GOLD_HI)
    save(im, "divider.png")


def cursor():
    """選択カーソル（右向きの金の矢じり）。"""
    w, h = 9, 9
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pts = [(0, 0), (8, 4), (0, 8), (2, 4)]
    d.polygon(pts, fill=INK)
    d.polygon([(1, 1), (6, 4), (1, 7), (3, 4)], fill=GOLD)
    d.line([(1, 1), (6, 4)], fill=GOLD_HI)
    save(im, "cursor.png")


def gem(name, col):
    im = Image.new("RGBA", (7, 7), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    diamond(d, 3, 3, 3, INK)
    diamond(d, 3, 3, 2, col, (255, 255, 255, 255))
    save(im, name)


def bar_frame():
    """HP・TP などのゲージの枠。9スライス余白 3 ドット。中は透明。"""
    w, h = 16, 7
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    d.rectangle([1, 1, w - 2, h - 2], outline=GOLD_DK)
    d.line([(2, 1), (w - 3, 1)], fill=GOLD)
    d.rectangle([2, 2, w - 3, h - 3], fill=(0, 0, 0, 150))
    save(im, "bar_frame.png")


def slider():
    # 溝
    im = Image.new("RGBA", (12, 6), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 11, 5], fill=INK)
    d.rectangle([1, 1, 10, 4], fill=(30, 32, 58, 255))
    d.line([(1, 4), (10, 4)], fill=GOLD_DK)
    save(im, "slider_track.png")
    im = Image.new("RGBA", (12, 6), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 11, 5], fill=INK)
    d.rectangle([1, 1, 10, 4], fill=(150, 120, 60, 255))
    d.line([(1, 1), (10, 1)], fill=GOLD_HI)
    save(im, "slider_fill.png")
    for nm, c in [("slider_grab.png", GOLD), ("slider_grab_hi.png", GOLD_HI)]:
        im = Image.new("RGBA", (11, 11), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        diamond(d, 5, 5, 5, INK)
        diamond(d, 5, 5, 4, c, (255, 255, 255, 255))
        d.point((5, 5), fill=BLUE)
        save(im, nm)


def scroll():
    im = Image.new("RGBA", (6, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 5, 11], fill=(4, 4, 12, 140))
    d.line([(2, 1), (2, 10)], fill=GOLD_DK[:3] + (120,))
    save(im, "scroll_track.png")
    im = Image.new("RGBA", (6, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([1, 0, 4, 11], fill=INK)
    d.rectangle([2, 1, 3, 10], fill=GOLD)
    save(im, "scroll_grab.png")


def toast():
    """お知らせ（称号獲得など）の札。左に宝石、中は横に薄れる。"""
    w, h = 40, 14
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in range(w):
        d.line([(x, 1), (x, h - 2)], fill=(22, 18, 60, 232))
    d.line([(0, 0), (w - 1, 0)], fill=GOLD)
    d.line([(0, h - 1), (w - 1, h - 1)], fill=GOLD_DK)
    d.line([(0, 0), (0, h - 1)], fill=GOLD)
    d.line([(w - 1, 0), (w - 1, h - 1)], fill=GOLD_DK)
    diamond(d, 5, h // 2, 3, INK)
    diamond(d, 5, h // 2, 2, GOLD, GOLD_HI)
    save(im, "toast.png")


def tab(name, on):
    w, h = 24, 12
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if on:
        grad_fill(im, (0, 0, w - 1, h - 1), (60, 52, 40, 250), (24, 22, 36, 250))
        d.line([(0, h - 1), (w - 1, h - 1)], fill=GOLD)
        d.line([(0, 0), (w - 1, 0)], fill=GOLD_HI)
        diamond(d, 3, h // 2, 2, GOLD, GOLD_HI)
    else:
        grad_fill(im, (0, 0, w - 1, h - 1), (18, 20, 40, 200), (10, 10, 24, 200))
        d.line([(0, h - 1), (w - 1, h - 1)], fill=GOLD_DK[:3] + (160,))
    save(im, name)


def menu_sel():
    """タイトルなどの文字だけのメニューで、選ばれている行の後ろに敷く光の帯。"""
    w, h = 120, 14
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in range(w):
        t = abs(x - (w - 1) / 2) / (w / 2)
        a = max(0.0, 1.0 - t ** 1.6)
        d.line([(x, 2), (x, h - 3)], fill=(34, 26, 80, int(210 * a)))
        d.point((x, 1), fill=GOLD[:3] + (int(255 * a),))
        d.point((x, h - 2), fill=GOLD[:3] + (int(200 * a),))
    for cx in (14, w - 15):
        star(d, cx, h // 2, 3, GOLD)
    save(im, "menu_sel.png")


def nameplate():
    """会話の名前札。左端に菱形、右端は斜めに切り落とす。9スライス左 10・右 8・上下 5。"""
    w, h = 40, 14
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for y in range(h):
        cut = w - 1 - max(0, y - (h - 8))  # 右下を斜めに
        d.line([(0, y), (cut, y)], fill=INK)
    for y in range(1, h - 1):
        cut = w - 2 - max(0, y - (h - 8))
        t = y / (h - 1)
        d.line([(1, y), (cut, y)], fill=lerp((62, 30, 34, 250), (26, 14, 24, 250), t))
    d.line([(1, 1), (w - 2, 1)], fill=GOLD_HI)
    d.line([(1, h - 2), (w - 8, h - 2)], fill=GOLD)
    d.line([(1, 1), (1, h - 2)], fill=GOLD)
    for y in range(h - 8, h - 1):
        d.point((w - 2 - (y - (h - 8)), y), fill=GOLD)
    d.line([(w - 2, 1), (w - 2, h - 8)], fill=GOLD)
    diamond(d, 5, h // 2, 3, INK)
    diamond(d, 5, h // 2, 2, GOLD, GOLD_HI)
    save(im, "nameplate.png")


def next_mark():
    """「次へ」の印（下向きの金の三角）。"""
    im = Image.new("RGBA", (9, 7), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 0), (8, 0), (4, 6)], fill=INK)
    d.polygon([(1, 1), (7, 1), (4, 5)], fill=GOLD)
    d.line([(1, 1), (7, 1)], fill=GOLD_HI)
    save(im, "next.png")


def plate():
    """ボスの名札など、左右対称の札。両端を斜めに切り、星を置く。9スライス左右 12・上下 6。"""
    w, h = 48, 16
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def row_span(y, inset):
        k = abs(y - (h - 1) / 2) - (h / 2 - 5)
        k = max(0, int(k + 0.5))
        return inset + k, w - 1 - inset - k
    for y in range(h):
        a, b = row_span(y, 0)
        d.line([(a, y), (b, y)], fill=INK)
    for y in range(1, h - 1):
        a, b = row_span(y, 1)
        t = (y - 1) / (h - 3)
        d.line([(a, y), (b, y)], fill=GOLD if y in (1, h - 2) else lerp((40, 32, 96, 245), (16, 12, 44, 245), t))
        d.point((a, y), fill=GOLD)
        d.point((b, y), fill=GOLD)
    d.line([(6, 2), (w - 7, 2)], fill=GOLD_HI[:3] + (90,))
    for cx in (6, w - 7):
        star(d, cx, h // 2, 3, GOLD)
    save(im, "plate.png")


if __name__ == "__main__":
    plate()
    nameplate()
    next_mark()
    menu_sel()
    os.makedirs(OUT, exist_ok=True)
    panel("panel.png")
    panel("panel_light.png", top=(36, 30, 26, 240), bot=(16, 13, 16, 244))
    panel("panel_red.png", top=(56, 16, 22, 240), bot=(20, 6, 12, 244), gold=(230, 110, 90, 255))
    panel("panel_small.png", w=24, h=24, corner=False)
    panel("panel_card.png", w=40, h=40, top=(36, 30, 90, 230), bot=(16, 12, 46, 236))
    panel("panel_card_on.png", w=40, h=40, top=(58, 46, 96, 236), bot=(24, 18, 52, 240), gold=GOLD_HI)
    panel("panel_card_low.png", w=40, h=40, top=(70, 20, 40, 236), bot=(26, 8, 22, 240), gold=(240, 110, 96, 255))
    button("btn.png", (32, 28, 80, 235), (16, 14, 42, 235), GOLD_DK)
    button("btn_focus.png", (86, 70, 96, 250), (34, 26, 60, 250), GOLD, gem=GOLD, glow=GOLD_HI)
    button("btn_pressed.png", (120, 96, 50, 255), (60, 46, 30, 255), GOLD_HI, gem=GOLD_HI)
    button("btn_disabled.png", (22, 22, 30, 200), (14, 14, 20, 200), (60, 60, 70, 255))
    ribbon()
    divider()
    cursor()
    gem("gem_gold.png", GOLD)
    gem("gem_blue.png", BLUE)
    bar_frame()
    slider()
    scroll()
    toast()
    tab("tab.png", False)
    tab("tab_on.png", True)
    print("ok")
