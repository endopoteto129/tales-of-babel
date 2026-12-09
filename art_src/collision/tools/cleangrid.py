"""cleangrid.py <painting> <W> <H> <out.png> : painting at grid size with thin grid + labels every 2 cells."""
import sys, site
sys.path.insert(0, site.getusersitepackages())
from PIL import Image, ImageDraw
W, H = int(sys.argv[2]), int(sys.argv[3])
im = Image.open(sys.argv[1]).convert('RGB').resize((W * 32, H * 32), Image.LANCZOS); d = ImageDraw.Draw(im)
for x in range(0, W * 32, 32): d.line([(x, 0), (x, H * 32)], fill=(255, 255, 0) if (x // 32) % 2 == 0 else (90, 90, 0), width=1)
for y in range(0, H * 32, 32): d.line([(0, y), (W * 32, y)], fill=(0, 255, 255) if (y // 32) % 2 == 0 else (0, 90, 90), width=1)
for x in range(0, W, 2):
    for y in range(0, H, 2): d.text((x * 32 + 2, y * 32 + 1), f'{x},{y}', fill=(255, 255, 255))
im.save(sys.argv[4])
