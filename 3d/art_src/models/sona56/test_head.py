import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[HERE,HERE+'/../ren56']
import render as R, hairs, face
from PIL import Image
R.reset(); face.draw('/tmp/face_s.png'); hairs.tex('/tmp/hair_s.png'); ps=hairs.build(); print('tris',sum(len(p.f) for p in ps))
light=(-0.45,-0.65,0.61); M={k:R.toon(k,v if 'tex' in v else dict(v),light) for k,v in hairs.SPEC.items()}; ink=R.ink('#0d0a12')
for p in ps: R.add(p,M,1.5,ink)
ref=Image.open('/tmp/ref_s/sona_02.png').convert('RGB'); W=Image.new('RGB',(1900,1520))
for i,(y,cx) in enumerate(((0,198),(-45,530),(-90,850),(135,1170),(180,1487))):   # 02の並び：正面・左前・右横・左後ろ・背面
    y={1:45}.get(i,y); R.shot(f'/tmp/h{i}.png',(0,0,124),380,y,(760 if i in(0,2) else 380,)*2,8); m=Image.open(f'/tmp/h{i}.png').convert('RGB')
    W.paste(ref.crop((cx-190,547-314,cx+190,547+66)),(i*380,0)); W.paste(m.resize((380,380)),(i*380,380))
    if i in(0,2): W.paste(m,(i//2*760,760))
W.paste(ref.crop((8,233,388,613)),(1520,760)); W.paste(ref.crop((660,233,1040,613)),(1520,1140)); W.save('/tmp/h.jpg',quality=90)
