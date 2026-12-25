import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE,HERE+'/../ren56',HERE+'/../sona56',HERE+'/../beast56']
import render as R, char
from PIL import Image
R.reset(); ps=char.parts(); print('tris',sum(len(p.f) for p in ps)); light=(-0.45,-0.65,0.61); M={k:R.toon(k,v,light) for k,v in char.specs().items()}; ink=R.ink('#0d0a12')
for p in ps: R.add(p,M,1.0,ink)
ref=Image.open('/tmp/ref_a/angie_01.png').convert('RGB'); W=Image.new('RGB',(2340,860))
for i,(y,cx) in enumerate(((0,270),(90,632),(180,1057))): R.shot(f'/tmp/s{i}.png',(0,0,527.5),1075,y,(390,860),6,'#e8e8ea'); r=ref.crop((cx-195,35,cx+195,895)); W.paste(r,(i*780,0)); W.paste(Image.open(f'/tmp/s{i}.png').convert('RGB'),(i*780+390,0))
W.save('/tmp/b.jpg',quality=90)
if len(sys.argv)>1:
    Z=Image.new('RGB',(2100,700))
    for i,a in enumerate(sys.argv[1].split(',')): y,cz,h=[float(q) for q in a.split(':')]; R.shot('/tmp/q.png',(0,0,cz),h,y,(700,700),8,'#e8e8ea'); Z.paste(Image.open('/tmp/q.png').convert('RGB'),(i*700,0))
    Z.save('/tmp/q.jpg',quality=90)
