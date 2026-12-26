# 角度を増やした設定画の下敷き：python3 guide.py <id> [out]。12方向を2x2の3枚に
import sys; ID=sys.argv[1]; OUT=sys.argv[2] if len(sys.argv)>2 else f'/tmp/guide_{ID}'; sys.argv=['x',ID]
src=open('ren56/closeup.py').read().split("print('tris'")[0].replace("__file__","'/home/user/tales-of-babel/3d/art_src/models/ren56/closeup.py'"); exec(src)
V=[(0,0),(45,0),(90,0),(135,0),(180,0),(-90,0),(0,35),(45,35),(90,35),(0,-30),(45,-30),(90,-30)]
for s in range(3):
    W=Image.new('RGB',(1536,1536),'#ffffff')
    for i,(y,p) in enumerate(V[s*4:s*4+4]):
        R.shot(T+'g.png',(0,-10,115 if ID=='john' else 100),400 if ID=='john' else 520,y,(768,768),6,**({"pitch":p} if p else {})); W.paste(Image.open(T+'g.png').convert('RGB'),(i%2*768,i//2*768))
    W.save(f'{OUT}_{"abc"[s]}.png')
