import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE,HERE+'/../ren56',HERE+'/../sona56',HERE+'/../beast56']
import render as R, ahair, face
from PIL import Image
R.reset(); ahair.setup(); face.draw('/tmp/ag_face.png',btilt=3,bup=-1,mouth='flat'); ahair.tex('/tmp/ag_hair.png'); ps=ahair.build(); print('tris',sum(len(p.f) for p in ps))
light=(-0.45,-0.65,0.61); M={k:R.toon(k,v,light) for k,v in ahair.SPEC.items()}; ink=R.ink('#0d0a12')
for p in ps: R.add(p,M,1.5,ink)
ref=Image.open('/tmp/ref_a/angie_02.png').convert('RGB'); W=Image.new('RGB',(2000,1700))
for i,(y,cx) in enumerate(((0,206),(90,790),(180,1165),(-90,1540))):   # 正面・左横・背面・右横（352px=514単位）
    R.shot(f'/tmp/h{i}.png',(0,0,60),584,y,(500,500),6); m=Image.open(f'/tmp/h{i}.png').convert('RGB'); W.paste(ref.crop((cx-200,271,cx+200,671)).resize((500,500)),(i*500,0)); W.paste(m,(i*500,500))
for i,(y,cz,h) in enumerate(((0,90,330),(35,90,420),(180,-140,900))): R.shot('/tmp/q.png',(0,0,cz),h,y,(666,700),6); W.paste(Image.open('/tmp/q.png').convert('RGB'),(i*667,1000))
W.save('/tmp/h.jpg',quality=88)
