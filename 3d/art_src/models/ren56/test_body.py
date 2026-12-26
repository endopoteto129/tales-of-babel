import sys,time; sys.path.insert(0,'.')
import render as R, head as H, hair, facetex, body, numpy as np
from PIL import Image
t=time.time(); R.reset(); facetex.draw('/tmp/face.png'); hair.tex('/tmp/hair.png')
hp=[H.head()]+H.ears()+hair.build(); k=1/2.23
for p in hp: p.v=p.v*k+np.array([0,0,812.]); p.ol*=0.72
bp=body.build(); print('geo',round(time.time()-t,1),sum(len(p.f) for p in hp),sum(len(p.f) for p in bp))
light=(-0.45,-0.65,0.61); M=body.mats(R,light)
M['face']=R.toon('face',{'tex':'/tmp/face.png','mul':'#dea493','th':-0.05},light); M['hair']=R.toon('hair',{'tex':'/tmp/hair.png','mul':'#a9a0c0','th':0.12},light); M['hairdark']=R.toon('hd',{'base':'#1d1926','shade':'#1d1926'},light); M['hairline']=R.toon('hl',{'base':'#17121f','shade':'#130e1a'},light)
M['hairgold']=R.toon('hg',{'base':'#f0b24c','shade':'#b8752c','th':0.12},light)
ink=R.ink('#0d0a12')
for p in hp+bp: R.add(p,M,1.0,ink)
views=[int(a) for a in sys.argv[1].split(',')] if len(sys.argv)>1 else [0,90,180]
for y in views: R.shot(f'/tmp/b{y}.png',(0,0,490),1010,y,(700,1010),6,'#e6e4e8')
print('done',round(time.time()-t,1))

if len(sys.argv)>2:
    Z=Image.new('RGB',(2100,700))
    for i,a in enumerate(sys.argv[2].split(',')): 
        y,cz,h=[float(q) for q in a.split(':')]; R.shot('/tmp/q.png',(0,0,cz),h,y,(700,700),8,'#e6e4e8'); Z.paste(Image.open('/tmp/q.png').convert('RGB'),(i*700,0))
    Z.save('/tmp/q.jpg',quality=90)
