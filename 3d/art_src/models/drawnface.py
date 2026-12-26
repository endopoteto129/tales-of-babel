# 絵として描いた顔（art_src/faces/<id>/n0..n7.png、つるりとした頭の正面図 1024x1024）から、顔の部品だけを取り出して 4x2 の表情の絵にする
# 絵の座標：1単位=3.2画素、x −160..160、z 260（上）..−60。模型へ貼る範囲は x −100..100
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
DIR=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','faces'); K=3.2
def has(cid): return all(os.path.exists(os.path.join(DIR,cid,'n%d.png'%i)) for i in range(8))
def region(polys,blur=6):
    """部品がある所だけを残すマスク。輪郭線や耳、首の影を顔へ持ち込まない"""
    m=Image.new('L',(1024,1024),0); d=ImageDraw.Draw(m)
    for q in polys:
        for s in (1,-1): d.polygon([(512+s*x*K,(260-z)*K) for x,z in q],fill=255)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(blur)),float)[...,None]/255
def cell(cid,i,skin,polys,w=800,h=1280):
    im=Image.open(os.path.join(DIR,cid,'n%d.png'%i)).convert('RGB').resize((1024,1024),Image.LANCZOS); a=np.asarray(im,float)
    base=np.median(a[380:440,470:554].reshape(-1,3),0); to=np.array([int(skin[j:j+2],16) for j in (1,3,5)],float)   # 額の色を肌の基準にそろえる
    dist=np.abs(a-base).max(-1,keepdims=True); k=np.clip((dist-5)/12,0,1)*region(polys)
    out=to+(a*(1+(to/base-1)*np.clip(1-dist/90,0,1))-to)*k   # 肌に近い色だけ寄せ、白目や瞳の色は変えない
    return Image.fromarray(np.clip(out,0,255).astype('uint8')).crop((192,0,832,1024)).resize((w,h),Image.LANCZOS)
def sheet(cid,path,skin,polys,w=800,h=1280):
    import faceshade as FS
    im=Image.new('RGB',(w*4,h*2)); [im.paste(FS.on(cell(cid,i,skin,polys,w,h)),((i%4)*w,(i//4)*h)) for i in range(8)]; im.save(path)
