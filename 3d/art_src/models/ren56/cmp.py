from PIL import Image
import sys
r=Image.open('/tmp/ref/ren_01.png').convert('RGB'); W=Image.new('RGB',(2470,1010),'#e6e4e8'); x=0
for y,cx,h,o in [(0,376,225,0),(90,779,120,0),(180,1180,225,7)]:
    W.paste(r.crop((cx-h,42,cx+h,1010)),(x,42)); W.paste(Image.open(f'/tmp/b{y}.png').convert('RGB').crop((350-h-o,0,350+h+o,1010)),(x+2*h,0)); x+=4*h+(100 if h>200 else 90)
W.save('/tmp/b.jpg',quality=90)
