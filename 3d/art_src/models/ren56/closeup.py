# 顔の寄り：python3 closeup.py <id> → /tmp/z_<id>.jpg（上段=設定画02、下=正面・斜め・横・見下ろし・見上げ）
import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); ID=sys.argv[1]; sys.path[:0]=[f'{HERE}/../{ID}56',HERE,HERE+'/../sona56',HERE+'/../beast56']
import render as R, head as H, math, bpy
from PIL import Image
R.reset(); T=f'/tmp/cu_{ID}_{os.getpid()}_'
if ID=='ren':
    import hair,facetex,renhead; facetex.draw('/tmp/face.png'); hair.tex('/tmp/hair.png'); ps=renhead.head()+hair.build(); SP={'neckd':{'base':'#d08a6c','shade':'#c07c60'},'face':{'tex':'/tmp/face.png','mul':'#dea493','th':-.35},'skin':{'base':'#fbd0ac','shade':'#dc9c80'},'hair':{'tex':'/tmp/hair.png','mul':'#a9a0c0','th':.12},'hairdark':{'base':'#1d1926','shade':'#1d1926'},'hairline':{'base':'#17121f','shade':'#130e1a'},'hairgold':{'tex':'/tmp/hairg.png','mul':'#c89470','th':.12}}
elif ID=='sona':
    import hairs,face; face.draw('/tmp/face_s.png'); hairs.tex('/tmp/hair_s.png'); ps=hairs.build(); SP=hairs.SPEC
elif ID=='angie':
    import ahair,face; ahair.setup(); face.draw('/tmp/ag_face.png',btilt=6,bup=-6,mouth='flat'); ahair.tex('/tmp/ag_hair.png'); ps=ahair.build(); SP=ahair.SPEC
elif ID=='john':
    import jhead; jhead.setup(); jhead.draw('/tmp/jo_face.png'); jhead.tex('/tmp/jo_hair.png'); ps=jhead.build(); SP=jhead.SPEC
else:
    import nhead,face; nhead.setup(); face.draw('/tmp/ni_face.png',*face.FACES[0]); nhead.tex('/tmp/ni_hair.png'); ps=nhead.build(); SP=nhead.SPEC
light=(-.45,-.65,.61); M={k:R.toon(k,dict(v),light) for k,v in SP.items()}; c=SP['skin']['shade']; M['skin_sh']=R.toon('skin_sh',{'base':c,'shade':c},light); ink=R.ink('#0d0a12')
for p in ps: R.add(p,M,1.5,ink)
print('tris',sum(len(p.f) for p in ps)); W=Image.new('RGB',(1800,1700),'#e2e6f0'); r=Image.open(f'/tmp/ref/{ID}_02.png').convert('RGB'); r=r.resize((1800,round(r.height*1800/r.width))); W.paste(r.crop((0,200,1800,700)),(0,0))
for i,y in enumerate((0,-22,-38,-90,38,70)): R.shot(T+'q.png',(0,20,85),250,y,(600,600),6); W.paste(Image.open(T+'q.png').convert('RGB'),(i%3*600,500+i//3*600))
W.save(f'/tmp/z_{ID}.jpg',quality=88)
