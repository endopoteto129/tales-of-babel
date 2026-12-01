"""当たり判定の確認画像：絵の上に、通れないマスを赤、門を青で重ねる。
使い方: python3 check_grid.py picture.png grid.txt out.png"""
import sys
from PIL import Image, ImageDraw
pic, grid, out = sys.argv[1:4]
im = Image.open(pic).convert("RGBA")
rows = open(grid).read().split("\n")
ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
d = ImageDraw.Draw(ov)
for y, r in enumerate(rows):
    for x, c in enumerate(r):
        box = (x * 32, y * 32, x * 32 + 31, y * 32 + 31)
        if c in "#o":
            d.rectangle(box, fill=(255, 0, 0, 90))
        elif c == "+":
            d.rectangle(box, fill=(0, 0, 255, 110))
        elif c == "~":
            d.rectangle(box, fill=(0, 120, 255, 60))
        elif c != " ":
            d.rectangle(box, outline=(255, 255, 255, 50))
im.alpha_composite(ov)
im.convert("RGB").save(out)
print(out)
