"""一枚絵の床を、キャラのドットと同じ細かさの「本物のドット絵」にそろえる。
画面では絵の1ピクセル = 2px で描かれ、歩くキャラも 2px ドット（fit_k=2）なので、
ここでは解像度はそのまま、色を 128 色に減らしてぼかし（AA）を消し、アルファを 0/255 にする。
使い方: python pixelize.py assets/field_paint/f3.png [...]   （上書き）"""
import sys
from PIL import Image, ImageEnhance

for path in sys.argv[1:]:
    src = Image.open(path).convert("RGBA")
    a = src.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    rgb = ImageEnhance.Color(src.convert("RGB")).enhance(1.12)
    q = rgb.quantize(128, method=Image.FASTOCTREE, dither=Image.NONE).convert("RGB")
    q.putalpha(a)
    q.save(path, optimize=True)
    print(path, q.size)
