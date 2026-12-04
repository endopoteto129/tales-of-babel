"""generated 1536x1024 -> game format. post.py <name> <src> <dst> <mode>
mode: px2_112 / px2_96 (640x360 quantized, x2 nearest to 1280x720), bb (640x360, 128 colors), full (1280x720)"""
import sys, site
sys.path.insert(0, site.getusersitepackages())
from PIL import Image, ImageEnhance
name, src, dst, mode = sys.argv[1:5]
Y0 = int(sys.argv[5]) if len(sys.argv) > 5 else None
im = Image.open(src).convert('RGB')
w, h = im.size
ch = round(w * 9 / 16)
y0 = (h - ch) // 2 if Y0 is None else Y0
im = im.crop((0, y0, w, y0 + ch))
if mode.startswith('px2'):
    n = int(mode.split('_')[1])
    s = im.resize((640, 360), Image.LANCZOS)
    q = s.quantize(n, method=Image.FASTOCTREE, dither=Image.NONE).convert('RGB')
    q.resize((1280, 720), Image.NEAREST).save(dst, optimize=True)
elif mode == 'bb':
    s = ImageEnhance.Color(im.resize((640, 360), Image.LANCZOS)).enhance(1.1)
    s.quantize(128, method=Image.FASTOCTREE, dither=Image.NONE).convert('RGB').save(dst, optimize=True)
else:
    im.resize((1280, 720), Image.LANCZOS).save(dst, optimize=True)
print(name, '->', dst)
