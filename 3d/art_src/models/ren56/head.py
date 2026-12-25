import numpy as np
from scipy.ndimage import gaussian_filter
from core import *
# 正面図・側面図から読んだ寸法表（あご先 z=0）
W=interp([(-2,3),(0,8),(3,11),(8,16.5),(14,23.5),(29,38),(36,45),(52,60),(66,68),(80,71.5),(100,75),(125,80),(150,83),(180,80),(205,71),(225,55),(238,38),(246,21),(250,6)])
F=interp([(-2,78),(0,82),(7,88),(14,90),(22,90),(31,95.5),(36,94.5),(44,99),(54,99),(68,98),(80,97),(92,95),(105,99),(125,101),(150,97),(180,86),(205,71),(225,51),(238,32),(246,14),(250,-2)])
B=interp([(-2,74),(0,64),(4,56),(9,44),(20,30),(33,16),(48,8),(60,2),(68,-30),(80,-68),(100,-100),(130,-114),(155,-116),(185,-108),(210,-90),(228,-66),(240,-44),(246,-28),(250,-12)])
NOSE=[(50,99),(54,103),(60,112),(66,118),(70,117.5),(80,109),(90,101),(99,95)]
NECK=(41,45); NCY=0.0; NR=(50,99); SCALP=138.0; EAR=(82,-10,92)   # 首の前後位置、鼻の範囲、頭皮を髪の下へ収め始める高さ、耳の位置
def ell(X,Y,Z,c,r): return ((X-c[0])/r[0])**2+((Y-c[1])/r[1])**2+((Z-c[2])/r[2])**2<1
def head():
    s=1.0; xs=np.arange(-100,101,s); ys=np.arange(-145,135,s); zs=np.arange(-60,265,s)
    X,Y,Z=np.meshgrid(xs,ys,zs,indexing='ij')
    zc=np.clip(zs,-2,250); w=W(zc)[None,None,:]; fr=F(zc)[None,None,:]; bk=B(zc)[None,None,:]
    ok=((zs>-1)&(zs<250))[None,None,:]
    # 断面：最大幅の位置 m から前は楕円、後ろも楕円。あご付近は幅の最大が後ろ寄り
    m=np.where(zc<66, bk+(fr-bk)*0.28, -8.0); 
    pf=interp([(-2,2.0),(30,1.9),(60,2.05),(100,2.15),(250,2.0)])(zc)[None,None,:]
    t=np.where(Y>m,(Y-m)/np.maximum(fr-m,1),(m-Y)/np.maximum(m-bk,1))
    g=np.abs(X/w)**np.where(Y>m,pf,2.0)+np.clip(t,0,None)**np.where(Y>m,pf,2.0)
    occ=((g<1)&ok).astype(np.float32)
    occ=gaussian_filter(occ,2.6)
    # 鼻：眉間から鼻先へ伸びる稜線
    zt=NOSE
    R=interp(zt)(np.clip(zs,*NR))[None,None,:]; hb=interp([(50,8),(56,11),(66,9),(80,7),(99,5)])(50+49*np.clip((zs-NR[0])/(NR[1]-NR[0]),0,1))[None,None,:]
    base=F(zc)[None,None,:]-8
    q=(np.abs(X)/hb)**1.25+np.clip((Y-base)/(R-base+1e-3),0,None)
    nose=((q<1)&(Y>base-4)&((zs>NR[0])&(zs<NR[1]))[None,None,:]).astype(np.float32)
    occ=np.maximum(occ,gaussian_filter(nose,1.1)*1.08)
    # 首
    nz=interp([(-60,-8),(10,-6),(60,-14)]) ; cy=(NCY+4+ -8*np.clip((zs+60)/100,0,1))[None,None,:]
    neck=(((X/NECK[0])**2+((Y-cy)/NECK[1])**2<1)&(zs<70)[None,None,:]).astype(np.float32)
    occ=np.maximum(occ,gaussian_filter(neck,3.0))
    occ[:,:,0]=0
    v,f=marching(occ,(xs[0],ys[0],zs[0]),s)
    v,f=simplify(v,f,9000)
    # 頭皮を髪の土台の内側へ収める（すき間から肌が見えないように）
    import hair as HR
    d=v-HR.C; r=np.linalg.norm(d,axis=1); lim=0.93/np.sqrt(((d/r[:,None]/HR.E)**2).sum(1)); kk=np.clip((v[:,2]-SCALP)/14,0,1); k2=np.where(r>lim,1+(lim/r-1)*kk,1); v=HR.C+d*k2[:,None]
    n=normals(v,f)
    # セル影が乱れないよう、顔の法線は大きな楕円の法線へ寄せる（鼻だけ形を残す）
    e=np.stack([v[:,0]/90**2,(v[:,1]+5)/120**2,(v[:,2]-105)/150**2],1); e/=np.linalg.norm(e,axis=1,keepdims=True)
    k=np.clip((v[:,2]-6)/14,0,1)*np.clip((v[:,1]-15)/30,0,1)*0.85
    k*=1-0.7*np.exp(-(v[:,0]/9)**2)*((v[:,2]>50)&(v[:,2]<78)&(v[:,1]>99))
    n=n*(1-k[:,None])+e*k[:,None]; n/=np.linalg.norm(n,axis=1,keepdims=True)
    uv=np.stack([(v[:,0]+100)/200,(v[:,2]+60)/320],1)
    uv[v[:,1]<20]=(0.02,0.02)
    p=Part('head',v,f,'face',uv,n); p.olw=1-0.6*((np.abs(v[:,0])<16)&(v[:,2]>46)&(v[:,2]<102)&(v[:,1]>90)); return p
def ears():
    out=[]
    s=0.8; xs=np.arange(-14,18,s); ys=np.arange(-24,24,s); zs=np.arange(-36,36,s)
    X,Y,Z=np.meshgrid(xs,ys,zs,indexing='ij')
    # 横から見た耳の輪郭：上が広く下がすぼむ。耳輪・くぼみ
    tl=Y+0.22*Z; wy=interp([(-32,4),(-26,8),(-10,11.5),(8,14.5),(22,12.5),(30,5)])(np.clip(zs,-32,30))[None,None,:]
    e=(tl/wy)**2; ins=(e<1)&((zs>-31)&(zs<29.5))[None,None,:]
    th=3.2
    body=ins&(np.abs(X-0.22*(-Y))<th)
    bowl=(((tl-2)/(wy*0.66))**2+((Z-3)/20)**2<1)&(X-0.22*(-Y)>-0.6)
    occ=gaussian_filter((body&~bowl).astype(np.float32),0.9)
    v,f=marching(occ,(xs[0],ys[0],zs[0]),s); v,f=simplify(v,f,700)
    for sd in (1,-1):
        a=0.42; w=v.copy(); x=w[:,0]*np.cos(a)-w[:,1]*np.sin(a); y=w[:,0]*np.sin(a)+w[:,1]*np.cos(a)
        w[:,0]=x+EAR[0]; w[:,1]=y+EAR[1]; w[:,2]+=EAR[2]
        ff=f
        if sd<0: w[:,0]*=-1; ff=[q[::-1] for q in f]
        out.append(Part('ear%d'%sd,w,ff,'skin'))
    return out
