import sys; from shape import *
import render as R, importlib
from PIL import Image
c=importlib.import_module(sys.argv[1]); R.reset(); ps=c.parts(); print('tris',sum(len(p.f) for p in ps)); L=(-0.45,-0.65,0.61); M={k:R.toon(k,v,L) for k,v in c.specs().items()}; ink=R.ink('#0f1226')
for p in ps: R.add(p,M,1.3,ink)
V=getattr(c,'VIEWS',None)
if V:   # 並べて出す：横1000の枠に折り返す
    W=Image.new('RGB',(2000,sum(s[1] for *_,s in V)*0+1500),'#e8e8ea'); x=y=0
    for i,(a,ctr,h,s) in enumerate(V):
        if x+s[0]>2000: x=0; y+=s[1]
        R.shot('/tmp/w%d.png'%i,ctr,h,a,s,8,'#e8e8ea'); W.paste(Image.open('/tmp/w%d.png'%i).convert('RGB'),(x,y)); x+=s[0]
    W.save('/tmp/w.jpg',quality=88); sys.exit()
W=Image.new('RGB',(2000,1500),'#e8e8ea')
for i,(y,ctr,h,s) in enumerate(((90,(0,-100,240),500,(1000,500)),(0,(0,0,240),500,(500,500)),(180,(0,0,240),500,(500,500)),(35,(0,-80,230),560,(1000,900)),(20,(0,150,340),260,(600,500)))):
    R.shot('/tmp/w%d.png'%i,ctr,h,y,s,8,'#e8e8ea'); W.paste(Image.open('/tmp/w%d.png'%i).convert('RGB'),((0,0),(1000,0),(1500,0),(0,500),(1100,600))[i])
W.save('/tmp/w.jpg',quality=88)
