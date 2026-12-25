# 髪：頭の楕円に沿って流れ、毛先で離れて跳ねる「房」を、資料の毛先の位置に合わせて並べる
import numpy as np
from core import *
C=np.array([0,-8,140.]); E=np.array([102,117,126.])        # 髪の土台の楕円
WH=np.array([24,38,238.])                                # つむじ
def rad(d,k=1.0): return k/np.sqrt(((d/E)**2).sum(-1))
def unit(a): return a/np.linalg.norm(a,axis=-1,keepdims=True)
def slerp(a,b,t):
    o=np.arccos(np.clip(a@b,-1,1)); 
    return (np.sin((1-t)*o)[:,None]*a+np.sin(t*o)[:,None]*b)/max(np.sin(o),1e-6)
def lock(T,w=20,lift=1.0,up=0.0,root=None,th=0.40,leave=0.6,sway=0.0,n=18,name='lock',start=0.0,mat='hair',out=1.0,tip=None):
    """T=毛先, w=最大幅, lift=表面からの高さ倍率, up=毛先の向き(+上へ跳ねる/-下へ垂れる), start=つむじから何割の所に根元を置くか"""
    T=np.array(T,float); r0=unit((WH if root is None else np.array(root,float))-C); dT=unit(T-C)
    if start>0: r0=slerp(r0,dT,np.array([start]))[0]
    t=np.linspace(0,1,24); P=slerp(r0,dT,t*leave); rs=rad(P,lift*(0.95+0.07*np.sin(np.pi*0.5*np.clip(t*2,0,1))))
    S=C+P*rs[:,None]; A=S[-1]; tg=unit(S[-1]-S[-2]); L=np.linalg.norm(T-A)
    o=unit(np.array([T[0]-C[0],T[1]-C[1],0])+1e-6)*out; de=unit(o*(0.25+0.75*min(1,abs(up)))+np.array([0,0,up]) if up>0 else tg*0.6+np.array([0,0,-0.8]))
    pr=np.clip((np.linalg.norm(T-C)/rad(dT,lift)-1.02)/0.16,0,1); de=unit(de*pr+tg*(1-pr)*1.0)   # 頭に沿ったまま終わる房は、毛先を曲げない
    if tip is not None: de=unit(np.array(tip,float))
    q=np.linspace(0,1,24)[1:,None]; B1=A+tg*L*0.5; B2=T-de*L*0.42
    Bz=(1-q)**3*A+3*(1-q)**2*q*B1+3*(1-q)*q*q*B2+q**3*T
    path=np.concatenate([S,Bz]); ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]; ln/=ln[-1]
    t=np.concatenate([np.linspace(0,0.86,n-4),[0.92,0.96,0.985,1.0]]); path=np.stack([np.interp(t,ln,path[:,k]) for k in range(3)],1)
    upv=unit((path-C)/E**2); tan=unit(np.gradient(path,axis=0)); s=unit(np.cross(tan,upv))
    path=path+s*(sway*np.sin(np.pi*t)*t**0.6)[:,None]
    tan=unit(np.gradient(path,axis=0)); s=unit(np.cross(tan,upv)); up=np.cross(s,tan)
    # 幅：根元から太く、中ほどで最大、毛先へ弓なりに細る
    wd=w*0.5*(0.55+0.45*np.sin(np.pi*np.clip(t*1.15,0,1)))*np.where(t<0.45,1,np.clip((1-t)/0.55,0,1)**0.62)*1.28
    # 断面：上は山形で丸く、下は平ら（7点）
    a=np.array([(-1,0),(-0.62,0.62),(0,0.95),(0.62,0.62),(1,0),(0.45,-0.3),(-0.45,-0.3)])
    m=len(a); V=[]; F=[]
    for i in range(n-1):
        for q in a: V.append(path[i]+s[i]*q[0]*wd[i]+up[i]*q[1]*wd[i]*th*(1.0))
    V.append(path[-1]); tip=len(V)-1
    for i in range(n-2):
        for j in range(m):
            p0=i*m+j; p1=i*m+(j+1)%m; F.append((p0,p1,p1+m,p0+m))
    for j in range(m): F.append(((n-2)*m+j,(n-2)*m+(j+1)%m,tip))
    F.append(tuple(range(m))[::-1])
    V=np.array(V); 
    # 外向きに
    nn=normals(V,F); 
    ctr=np.repeat(path[:n-1],m,0)
    if ((V[:-1]-ctr)*nn[:-1]).sum()<0: F=[q[::-1] for q in F]; nn=-nn
    # 影の形を大きくまとめる：房の法線と頭全体の法線を混ぜる
    g=unit((V-C)/E**2); N=unit(nn*0.62+g*0.55)
    uv=skyuv(V)
    p=Part(name,V,F,mat,uv,N,1.15); p.path=path; p.side=s; p.up=up; p.wd=wd; p.th=th; p.w=w; p.olw=np.append(np.repeat(np.clip(wd[:n-1]/5,0.15,1),m),0.1); return p
def skyuv(V):
    d=unit((V-C)/E); return np.stack([np.arctan2(d[:,0],d[:,1])/(2*np.pi)+0.5,np.arcsin(np.clip(d[:,2],-1,1))/np.pi+0.5],1)
def nape():
    # えり足：首の後ろに沿う下地
    V=[];F=[];n=25;m=6
    for i in range(m+1):
        for j in range(n):
            a=np.pi+(j/(n-1)-0.5)*3.0; k=i/m; z=92-(84+ (10 if j%2 else -4))*k; r=1+0.35*(1-k)**1.5
            V.append((np.sin(a)*45*r, -8+np.cos(a)*50*r, z))
    for i in range(m):
        for j in range(n-1): a=i*n+j; F.append((a,a+1,a+n+1,a+n))
    V=np.array(V); nn=normals(V,F)
    if ((V-np.array([0,-8,40]))*np.array([1,1,0])*nn).sum()<0: F=[q[::-1] for q in F]
    return Part('nape',V,F,'hairdark',None,None,0.0)
def cap():
    # 房のすき間から地肌を見せない土台
    V=[];F=[];n=40;m=20
    for i in range(m+1):
        ph=i/m
        for j in range(n):
            a=2*np.pi*j/n; fr=np.cos(a)      # 前は生え際で止める、後ろは首まで
            pmax=np.interp(fr,[-1,-0.3,0.25,0.7,1],[2.45,2.2,1.5,1.25,1.2])
            p=ph*pmax; d=np.array([np.sin(p)*np.sin(a),np.sin(p)*np.cos(a),np.cos(p)])
            V.append(C+d*rad(d,0.93)*(1-0.14*max(0,ph-0.75)*4*(fr<0)))
    for i in range(m):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n; F.append((a,a+n,b+n,b))
    V=np.array(V); nn=normals(V,F)
    if ((V-C)*nn).sum()<0: F=[q[::-1] for q in F]
    return Part('haircap',V,F,'hairdark',None,None,0.0)
def build():
    L=[cap(),nape()]; A=lambda *a,**k: L.append(lock(*a,**k))
    def front(tx,ty,tz,w,rx,rz=196,sw=0,lift=1.0):
        tz+=7+9*np.exp(-((abs(tx)-40)/16)**2)   # ゲームの見下ろし視点でも目が隠れないよう少し短く   # 前髪：根元(rx,rz)から毛先へほぼ真下に下りる
        A((tx,ty,tz),w,lift,-1,root=(rx,95,rz),leave=0.55,sway=sw)
    # --- 前髪（正面図の毛先 x,z）。中央の束、左右の束の間は額が三角に見える
    front(-21,113,74,30,-10,sw=4,lift=1.03); front(17.5,114,76,32,2,sw=-7,lift=1.05); front(11,110,98,20,16,sw=0)
    front(-46,100,110,24,-38,sw=2,lift=1.02); front(-22,108,103,20,-26); front(-40,104,120,24,-24,sw=0,lift=1.04)
    front(-54,88,67,24,-66,sw=-3); front(-70,72,72,24,-72,lift=1.02)
    front(55,86,70,24,68,sw=3); front(56,95,108,22,56,sw=2,lift=1.02); front(70,72,74,24,74,lift=1.02); front(68,84,96,24,62,lift=1.05)
    # --- もみあげ
    for s in (1,-1):
        A((s*80,50,60),24,1.0,-1,root=(s*66,66,190),leave=0.6); A((s*87,34,84),26,1.03,-1,root=(s*80,40,185),leave=0.6)
    # --- 襟足（2層）
    for s in (1,-1):
        A((s*88,-50,46),30,0.95,-1,root=(s*74,-90,140),leave=0.7); A((s*78,-46,28),30,0.95,-1,root=(s*70,-94,120),leave=0.7)
    for x,y,z,w in [(62,-46,14,32),(47,-60,3,30),(28,-72,-4,32),(8,-78,-8,32),(-12,-78,-6,32),(-30,-72,-3,32),(-48,-60,3,30),(-62,-46,15,32)]:
        A((x,y,z),w,0.93,-1,root=(x*1.0,-108,105),leave=0.7)
        A((x*1.02-7,y-6,z+22),w,0.97,-1,root=(x*1.0,-114,125),leave=0.7)
    # --- 横の下段：外へ小さく跳ねる
    for s in (1,-1):
        A((s*97,-46,44),30,1.0,0.5,root=(s*84,-78,140)); A((s*83,-44,24),28,0.96,0.4,root=(s*76,-86,120)); A((s*66,-52,10),26,0.95,0.3,root=(s*60,-96,110))
    # --- 後ろ中段
    for x,y,z,w in [(0,-140,46,44),(34,-134,52,42),(-34,-134,50,42),(66,-112,54,42),(-66,-112,54,42),(98,-74,60,40),(-98,-74,60,40),(18,-148,82,44),(-20,-148,84,44),(58,-136,88,44),(-58,-134,86,44),(94,-106,92,42),(-94,-106,94,42)]:
        A((x*1.05,y*1.02,z),w,1.03,0.55,start=0.38,leave=0.66)
    # --- 横の大きな跳ね（正面のシルエット）
    for x,y,z,w in [(121,-46,56,36),(-127,-46,62,36),(137,-6,110,40),(-142,-4,114,40),(118,42,112,32),(-116,44,112,32),(148,-26,142,42),(-154,-24,150,42),(143,16,188,38),(-150,12,184,40),(120,10,226,34),(-130,0,240,38)]:
        A((C[0]+(x-C[0])*1.07,y,z+4),w*1.25,1.10,0.9,start=0.3,leave=0.58)
    # --- 後ろ上段（側面のシルエット）
    for x,y,z,w in [(-10,-168,132,46),(36,-162,124,44),(-52,-152,128,44),(78,-136,134,44),(-92,-126,138,44),(8,-156,178,44),(54,-140,184,42),(-44,-144,190,44),(-10,-134,240,42),(-62,-104,240,40),(52,-104,232,40)]:
        A((x*1.03,y*1.02,z+4),w*1.15,1.12,0.9,start=0.22,leave=0.6)
    # --- 頭頂を覆う短い房と前上の跳ね（つむじから流れる）
    for x,y,z,w,u in [(-92,-56,278,42,1.0),(40,-72,258,36,0.6),(-78,64,196,40,0.3),(-104,40,164,40,0.4),(-108,-20,176,40,0.4),(100,52,200,36,0.8),(112,40,164,36,0.6),(84,-60,190,40,0.3),(-70,-90,190,42,0.3),(10,-122,196,42,0.2),(-112,-34,190,42,0.4),(108,-34,196,42,0.4),(-104,2,140,38,0.2),(104,0,140,38,0.2)]:
        A((x,y,z),w,1.10,u,leave=0.66)
    # 前上を横切る三日月形の房
    A((34,112,140),36,1.03,-1,leave=0.6,sway=4); A((52,106,146),34,1.05,-1,leave=0.6)
    A((-54,114,158),44,1.09,0,leave=0.62,tip=(-1,0.1,0.35)); A((-92,84,150),44,1.08,0,leave=0.62,tip=(-1,-0.2,0.5)); A((-12,121,176),34,1.10,0,leave=0.6,tip=(-1,0.1,-0.1))
    A((84,92,152),40,1.09,0,leave=0.62,tip=(0.8,0.1,0.3)); A((62,106,176),32,1.10,0,leave=0.6,tip=(0.9,0.2,-0.3))
    # --- あほ毛
    t=np.linspace(0,1,20); 
    base=np.array([24,34,244.]); 
    ang=np.linspace(-0.55,np.pi*0.93,20); px=base[0]-34+52*np.cos(ang); pz=264+40*np.sin(ang); 
    path=np.stack([px,34-10*t,pz],1); path[0]=base
    path[:,0]+=0
    V=[];F=[]; wd=9.5*np.clip(np.sin(np.pi*(0.25+0.75*t)),0,1)**0.8*np.where(t>0.97,0.05,1)
    tan=unit(np.gradient(path,axis=0)); yv=np.array([0,1,0.]); sd=unit(np.cross(tan,yv)); m=8
    for i in range(20):
        for j in range(m):
            a=2*np.pi*j/m; V.append(path[i]+sd[i]*np.cos(a)*wd[i]*0.62+yv*np.sin(a)*wd[i]*0.6)
    for i in range(19):
        for j in range(m): F.append((i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j))
    V=np.array(V); nn=normals(V,F)
    uv0=np.full((len(V),2),0.01)
    if ((V-np.repeat(path,m,0))*nn).sum()<0: F=[q[::-1] for q in F]
    L.append(Part('ahoge',V,F,'hair',uv0,None,1.15))
        # 房どうしの境目に線が出るよう、高さを少しずつずらす
    rg=np.random.default_rng(5)
    for p in L[2:-1]: p.v=C+(p.v-C)*(1+rg.uniform(-0.02,0.03))
    S=[]
    for p in L[2:-1]:   # 毛筋：太い房の上に、先細りの線を1〜2本
        if p.w<33: continue
        pt=C+(p.path-C)*(np.linalg.norm(p.v[0]-C)/np.linalg.norm(p.path[0]+p.side[0]*-p.wd[0]-C))
        for off in ((-0.3,0.34) if p.w>40 else (0.1,)):
            a=rg.integers(2,6); b=rg.integers(11,15); V=[];F=[]
            for k,i in enumerate(range(a,b)):
                h=0.9*np.sin(np.pi*(k+0.4)/(b-a)); o=off+0.10*np.sin(k*0.5)
                c0=pt[i]+p.side[i]*o*p.wd[i]+p.up[i]*(p.wd[i]*p.th*(0.95-0.5*abs(o))+0.9)
                V+=[c0-p.side[i]*h,c0+p.side[i]*h]
                if k: j=2*k; F.append((j-2,j-1,j+1,j))
            V=np.array(V); 
            if (normals(V,F)*np.repeat(p.up[a:b],2,0)).sum()<0: F=[q[::-1] for q in F]
            S.append(Part('strand',V,F,'hairline',None,None,0.0))
    return L+S
def tex(path):
    from PIL import Image,ImageDraw
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#3a3441'); d=ImageDraw.Draw(im); rg=np.random.default_rng(3)
    x=0; up=[];lo=[]
    while x<W_+40:
        w=rg.uniform(34,96); y=H_*(1-0.735); up+= [(x,y-rg.uniform(4,14)),(x+w*0.5,y-rg.uniform(20,60))]; lo+=[(x,y+rg.uniform(0,8)),(x+w*0.5,y+rg.uniform(10,70))]; x+=w
    d.polygon(up+lo[::-1],fill='#5b474d')
    im.save(path)
