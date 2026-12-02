"""戦闘背景（640x360、画面では 2px）を、色数を減らしたドット絵にそろえる（上書き）。
使い方: python pixelize_bg.py assets/battle_bg/*.png"""
import sys
from PIL import Image, ImageEnhance
for path in sys.argv[1:]:
    src = Image.open(path).convert("RGB")
    s = ImageEnhance.Color(src).enhance(1.1)
    q = s.quantize(128, method=Image.FASTOCTREE, dither=Image.NONE).convert("RGB")
    q.save(path, optimize=True)
    print(path)
