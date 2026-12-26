import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE,HERE+'/../ren56']
import render as R, char
from PIL import Image
R.reset(); ps=char.parts(); print('tris',sum(len(p.f) for p in ps)); light=(-0.45,-0.65,0.61); M={k:R.toon(k,v,light) for k,v in char.specs().items()}; ink=R.ink('#0d0a12')
for p in ps: R.add(p,M,1.0,ink)
ref=Image.open('/tmp/ref_s/sona_01.png').convert('RGB'); W=Image.new('RGB',(2600,1010))
for i,(y,cx) in enumerate(((0,354),(90,770),(180,1176))): R.shot(f'/tmp/s{i}.png',(0,0,495),1010,y,(430,1010),6,'#e8e8ea'); W.paste(ref.crop((cx-215,0,cx+215,1010)),(i*866,0)); W.paste(Image.open(f'/tmp/s{i}.png').convert('RGB'),(i*866+430,0))
W.save('/tmp/b.jpg',quality=90)
if len(sys.argv)>1:
    Z=Image.new('RGB',(2100,700))
    for i,a in enumerate(sys.argv[1].split(',')): y,cz,h=[float(q) for q in a.split(':')]; R.shot('/tmp/q.png',(0,0,cz),h,y,(700,700),8,'#e8e8ea'); Z.paste(Image.open('/tmp/q.png').convert('RGB'),(i*700,0))
    Z.save('/tmp/q.jpg',quality=90)
