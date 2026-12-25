import sys,time; sys.path.insert(0,'.')
import render as R, head as H, hair, facetex
from PIL import Image
t=time.time(); R.reset(); facetex.draw('/tmp/face.png'); hair.tex('/tmp/hair.png')
parts=[H.head()]+H.ears()+hair.build(); print('geo',time.time()-t,sum(len(p.f) for p in parts))
light=(-0.45,-0.65,0.61)
M={'face':R.toon('face',{'tex':'/tmp/face.png','mul':'#dea493','th':-0.05},light),'skin':R.toon('skin',{'base':'#fbd0ac','shade':'#dc9c80'},light),
 'hair':R.toon('hair',{'tex':'/tmp/hair.png','mul':'#a9a0c0','th':0.12},light),'hairdark':R.toon('hd',{'base':'#1d1926','shade':'#1d1926'},light)}
M['hairline']=R.toon('hl',{'base':'#17121f','shade':'#130e1a'},light)
M['hairgold']=R.toon('hg',{'base':'#f0b24c','shade':'#b8752c','th':0.12},light)
ink=R.ink('#0d0a12')
for p in parts: R.add(p,M,1.5,ink)
ref=Image.open('/tmp/ref/ren_02.png').convert('RGB'); W=Image.new('RGB',(2000,800))
# 資料と同じ縮尺（400px角）で上下に並べる
for i,(y,cx) in enumerate(((0,200),(-45,545),(-90,850),(-135,1175),(180,1492))):
    R.shot(f'/tmp/h{i}.png',(0,0,124),400,y,(400,400),8)
    W.paste(ref.crop((cx-200,549-324,cx+200,549+76)),(i*400,0)); W.paste(Image.open(f'/tmp/h{i}.png').convert('RGB'),(i*400,400))
W.save('/tmp/h.jpg',quality=90); print('done',time.time()-t)

for i,y in enumerate((0,45)): R.shot(f'/tmp/z{i}.png',(0,0,110),330,y,(900,900),8)
Z=Image.new('RGB',(1800,900)); [Z.paste(Image.open(f'/tmp/z{i}.png').convert('RGB'),(i*900,0)) for i in (0,1)]; Z.save('/tmp/z.jpg',quality=88)
