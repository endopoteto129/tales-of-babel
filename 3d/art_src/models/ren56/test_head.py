import sys,time; sys.path.insert(0,'.')
import render as R, head as H, hair, facetex
from PIL import Image
t=time.time(); R.reset(); facetex.draw('/tmp/face.png'); hair.tex('/tmp/hair.png')
parts=[H.head()]+H.ears()+hair.build(); print('geo',time.time()-t,sum(len(p.f) for p in parts))
light=(-0.45,-0.65,0.61)
M={'face':R.toon('face',{'tex':'/tmp/face.png','mul':'#dea493','th':-0.35},light),'skin':R.toon('skin',{'base':'#fbd0ac','shade':'#dc9c80'},light),
 'hair':R.toon('hair',{'tex':'/tmp/hair.png','mul':'#a9a0c0','th':0.12},light),'hairdark':R.toon('hd',{'base':'#1d1926','shade':'#1d1926'},light)}
M['hairline']=R.toon('hl',{'base':'#17121f','shade':'#130e1a'},light)
M['hairgold']=R.toon('hg',{'base':'#f0b24c','shade':'#b8752c','th':0.12},light)
M['skin_sh']=R.toon('skin_sh',{'base':'#dc9c80','shade':'#dc9c80'},light)
ink=R.ink('#0d0a12')
for p in parts: R.add(p,M,1.5,ink)
ref=Image.open('/tmp/ref/ren_02.png').convert('RGB'); W=Image.new('RGB',(2000,800))
# 資料と同じ縮尺（400px角）で上下に並べる
for i,(y,cx) in enumerate(((0,200),(-38,545),(-90,850),(-135,1175),(180,1492))):
    R.shot(f'/tmp/h{i}.png',(0,0,124),400,y,(400,400),8)
    W.paste(ref.crop((cx-200,549-324,cx+200,549+76)),(i*400,0)); W.paste(Image.open(f'/tmp/h{i}.png').convert('RGB'),(i*400,400))
W.save('/tmp/h.jpg',quality=90); print('done',time.time()-t)

A=(0,-22,-38,-60,-90,38); Z=Image.new('RGB',(1800,1200))   # 顔の寄り：いろいろな角度で崩れを見る
for i,y in enumerate(A): R.shot(f'/tmp/z{i}.png',(0,20,80),240,y,(600,600),6); Z.paste(Image.open(f'/tmp/z{i}.png').convert('RGB'),(i%3*600,i//3*600))
Z.save('/tmp/z.jpg',quality=88)
