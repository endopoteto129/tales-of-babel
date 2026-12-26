# 顔の絵に、前髪が落とす影・頬の赤みを焼き込む（正面から見た形をそのまま使うので、どの角度でも顔に貼り付く）
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from facetex import S, WPX, HPX
MASK=None; TINT=(.90,.68,.62)   # 影の中の色の掛け率
def bake(parts,dx=2.5,dz=-9.0,ymin=20.0,path=None,tint=None,side=36,soft=2,fade=None):
    """髪の部品を正面へ投影し、光の向き（左上）と逆にずらした形を影とする"""
    global MASK,TINT
    if tint: TINT=tint
    m=Image.new('L',(WPX,HPX),0); d=ImageDraw.Draw(m)
    for p in parts:
        if getattr(p,'mat','')=='hairline': continue
        for f in p.f:
            q=p.v[list(f)]
            if q[:,1].min()>ymin: d.polygon([((x+dx+100)*S,(260-z-dz)*S) for x,_,z in q],fill=255)
    e=ImageDraw.Draw(m); [e.rectangle([a*S,0,b*S,HPX],fill=0) for a,b in ((0,side),(200-side,200))]   # 横へ回り込む所は絵が伸びるので影を入れない
    MASK=m.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(soft))
    if fade: a=np.asarray(MASK,float)*np.clip((fade[1]-np.abs((np.arange(WPX)+.5)/S-100))/(fade[1]-fade[0]),0,1)[None]; MASK=Image.fromarray(a.astype('uint8'))   # 横へ向かって影を消し、四角い切れ目を出さない
    if path and os.path.exists(path): on(Image.open(path).convert('RGB')).save(path)
def on(im):
    if MASK is None: return im
    m=MASK.resize(im.size,Image.LANCZOS); t=ImageChops.multiply(im,Image.new('RGB',im.size,tuple(int(255*k) for k in TINT))); return Image.composite(t,im,m)
