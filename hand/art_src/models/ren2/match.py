# 設定画と模型を同じ角度で重ね、被らない所を測る。赤=設定画だけ、青=模型だけ
import numpy as np, view as V
from PIL import Image,ImageOps
from scipy import ndimage as N
K=3.; H=360; RES=(1080,1080); INK=(38,22,20)
# 正面は頭が4.6度かしいでいるので起こす。後ろ姿は、はね・頭頂の毛・マフラーの房がどれも正面と左右逆に描かれているので、反転して使う
BOX=dict(front=(5,140,H),side=(-80,140,H),back=(0,140,H)); BYAW=[180.]
def art(v):
    im=V.sheet(v,(0,140,H) if v!='side' else BOX[v],RES)
    if v=='front': im=im.rotate(-4.6,Image.BICUBIC,center=(540,540+140*K),fillcolor=(255,240,222)); im=im.transform(RES,Image.AFFINE,(1,0,5*K,0,1,0),Image.BICUBIC,fillcolor=(255,240,222))
    if v=='back': im=ImageOps.mirror(im)
    return im
def aregions(v):
    """設定画の塗り分け。髪のオレンジ色の縁は肌と色が近いので、位置で髪に直す"""
    R=regions(art(v)); y,x=np.mgrid[0:1080,0:1080]; z=140-(y-540)/K; u=(x-540)/K+(BOX['side'][0]+V.CHIN if v=='side' else 0); s=R==2
    k=dict(front=(z>166)|((np.abs(u)>98)&(z>30)),side=(z>158)|((u>101)&(z>94))|(u<-32),back=(z>70)|(u<30))[v]; R[s&k&(z>8)]=1; hole=(R==3)&(z>120); R[hole]=0; return R
def cam(v): return dict(front=dict(yaw=0,cx=(0,0,140)),side=dict(yaw=-90,cx=(0,V.CHIN-80,140)),back=dict(yaw=BYAW[0],cx=(0,0,140)))[v]|dict(h=H,res=RES)
def zpix(z): return 540-(z-140)*K
def regions(im):
    """0=背景 1=髪(線も) 2=肌 3=白目など"""
    a=np.asarray(im.convert('RGB'),float); mx,mn=a.max(-1),a.min(-1); lite=(mn>196)&(mx-mn<62); lab,_=N.label(lite); e=np.unique(np.r_[lab[0],lab[:,0],lab[:,-1]]); bg=np.isin(lab,e[e>0]); sz=np.bincount(lab.ravel())
    r,g,b=np.moveaxis(a,-1,0); skin=(r>195)&(g>120)&(b>75)&~bg&(r-b<150); o=np.where(bg,0,1); o[skin]=2; o[lite&~bg]=3; return o
_flat={}
def flat(g):
    if id(g) not in _flat: b=np.array(g); b[...,:3]=(120,70,50); _flat[id(g)]=Image.fromarray(b,'RGBA')
    return _flat[id(g)]
def mrender(parts,v):
    """部品ごとに色を塗り分けて描く"""
    ps=[]
    for p in parts:
        t=p['rid']
        if t in (0,2): ps.append(dict(p,sh=(1,1,1),ink=(.15,.09,.08))); continue
        if t==1 and p.get('proj'): p=dict(p,proj=dict(p['proj'],img=[flat(g) for g in p['proj']['img']]))
        c={1:(120,70,50),2:(255,205,160),3:(255,255,255)}[t]
        ps.append(dict(p,tex=c+(255,),sh=(1,1,1),ink=(.15,.09,.08)))
    return V.Scene(ps).shot(**cam(v))
def over(parts,v,out=None):
    """重ねた絵。灰=同じ、赤=設定画だけにある、青=模型だけにある、橙/緑=髪と肌の入れ違い"""
    a=art(v); m=mrender(parts,v); A,B=aregions(v),regions(m); B[(B==3)&((140-(np.mgrid[0:1080,0:1080][0]-540)/K)>120)]=0; o=np.full(A.shape+(3,),255,'uint8'); s=(A>0)&(B>0); o[s]=(205,205,205); o[s&(A==1)&(B==1)]=(120,105,100); o[(A==1)&(B>1)]=(255,150,0); o[(A>1)&(B==1)]=(0,170,80); o[(A>0)&(B==0)]=(230,0,0); o[(A==0)&(B>0)]=(0,60,255)
    if out: Image.fromarray(o).save(out)
    z=140-(np.arange(1080)-540)/K; k=z>8; x=np.arange(1080); return round(100*((A>0)&(B>0))[k].sum()/((A>0)|(B>0))[k].sum(),1),A,B,o
