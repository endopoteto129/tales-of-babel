"""空のパノラマの雲に陰影を足す。元絵(sky_f1_flat.png)は輪郭だけの平らな塗り。
雲ごとの上の輪郭を、雲の高さに応じて右下へずらし、その内側を影にする（もこもこした形が影の境目にも出る）。"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
S=3; PAD=512
im=Image.open('sky_f1_flat.png').convert('RGB'); W,H=im.size
a=np.asarray(im).astype(np.float32)[:580]
a=np.concatenate([a[:,-PAD:],a,a[:,:PAD]],1)
big=nd.zoom(a,(S,S,1),order=1); r,g,b=big[...,0],big[...,1],big[...,2]
yy=np.arange(big.shape[0])[:,None]/S
red=(r-np.maximum(g,b))>70; red&=yy<330
lum=big.mean(-1); cream=(lum>190)&(b>132)
out=big.copy()
# 地平に近い雲ほど、影も夕焼けの色に寄せる
LOW=np.array([(226,178,128)],np.float32)
def paint(mask,tones,minh,low=False):
    lab,n=nd.label(mask)
    for i,sl in enumerate(nd.find_objects(lab),1):
        m=lab[sl]==i; h=m.shape[0]
        if m.sum()<900: continue
        # 雲の厚みは場所で違うので、列ごとの厚みをならした値でずらす量を決める
        th=nd.gaussian_filter1d(m.sum(0).astype(np.float32),h*.35)
        Y,X=np.mgrid[:m.shape[0],:m.shape[1]]
        for (fy,fx),col in tones:
            d=np.maximum(th*fy,minh*S if fy>0 else 0)[None]
            q=nd.map_coordinates(m.astype(np.float32),[Y-d,X-d*fx+np.sin(Y/(h*.09+1))*h*.012],order=1)>.5
            q=nd.binary_opening(q&m,iterations=2)
            k=np.clip((yy[sl[0]]-300)/140,0,1)[...,None]*(.85 if low else 0)
            out[sl][q]=np.broadcast_to(np.array(col,np.float32)*(1-k)+LOW[0]*(1-.1*(fy>.6))*k,out[sl].shape)[q]
paint(cream,[((.40,.45),(222,196,186)),((.72,.7),(186,166,178))],3,True)
paint(red,[((-.02,0),(182,44,56)),((.30,.5),(134,24,44)),((.62,.8),(88,18,46))],4)
res=nd.zoom(nd.gaussian_filter(out,(S*.33,S*.33,0)),(1/S,1/S,1),order=1)[:580,PAD:PAD+W]
f=np.asarray(im).copy(); f[:572]=np.clip(res[:572],0,255).astype(np.uint8)
Image.fromarray(f).save('../../assets/painted/sky_f1.png')
