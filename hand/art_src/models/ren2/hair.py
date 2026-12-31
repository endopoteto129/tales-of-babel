# レンの髪。形は一つだけで、見る向きで変えない。つむじから流れる束を、下の段から上の段へ重ねる
# 正面の設定画から左右と高さ、横の設定画から前後と高さを取った（単位は頭。x=本人の左、y=前、あご先 z=0）
import numpy as np,os
from scipy.interpolate import CubicSpline, PchipInterpolator as PI
from PIL import Image
from scipy.ndimage import gaussian_filter as gf
C0=np.array([0.,6.,140.]); WHORL=np.array([40.,38.,244.]); _r=np.random.RandomState(7)
def tube(P,N,w,h,m,col,wp,t,tw=0.,flat=.35,conf=lambda c:c):
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); S=np.cross(T,N); S/=np.linalg.norm(S,axis=1,keepdims=True); N=np.cross(S,T)
    if tw: a=np.radians(tw)*t[:,None]; S,N=S*np.cos(a)+N*np.sin(a),N*np.cos(a)-S*np.sin(a)
    W=w/2*wp(t); W=np.maximum(W,.12); u=np.linspace(-1,1,m); V=[];UV=[]
    for sd,k in ((1,h),(-1,h*flat)):
        for x in (u if sd>0 else u[-2:0:-1]): V.append(conf(P+S*(W*x)[:,None])+N*(sd*W*k*(1-abs(x)**2.2))[:,None]-N*(W*abs(x)**2*.16)[:,None]); UV.append(np.stack([np.full(len(t),(x+1)/2),1-t],1))
    V=np.stack(V,1); UV=np.stack(UV,1); k=V.shape[1]; n=len(t); i=np.arange(n-1)[:,None]*k+np.arange(k)[None]; j=np.arange(n-1)[:,None]*k+(np.arange(k)+1)%k
    F=np.concatenate([np.stack([i,j,j+k],-1).reshape(-1,3),np.stack([i,j+k,i+k],-1).reshape(-1,3)]); v=V.reshape(-1,3); uv=UV.reshape(-1,2); c=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); g=v[F].mean(1)-P[np.clip(F[:,0]//k,0,n-1)]
    if (c*g).sum()<0: F=F[:,::-1]
    uv=uv.copy(); uv[:,0]=(col+.04+.92*uv[:,0])/4; uv[:,1]=np.clip(uv[:,1]+_r.uniform(-.07,.07)*np.sin(np.pi*uv[:,1]),0,1); ol=np.repeat(np.clip(W/3,.25,1),k); return dict(v=v,f=F,uv=uv,ol=ol*2.3)
_Z=[-20,-5,20,40,60,80,100,120,140,160,180,200,220,240,255,263]
HW=PI(_Z,[34,38,50,68,90,99,104,108,110,110,106,98,86,66,40,6]); HF=PI(_Z,[95,95,95,95,95,100,112,122,126,126,120,110,98,72,45,10]); HB=PI(_Z,[36,42,55,75,92,105,112,118,118,116,112,104,92,70,40,6]); EX=2.3
BY=0.; LIM=([0,20,34,50,62,88,108,116,122,135,180],[178,172,150,130,124,118,112,62,42,24,14])   # LIM=下に敷く面の下端：方角 -> 高さ
def _rot(p,a): a=np.radians(a); c,s=np.cos(a),np.sin(a); return np.array([p[0]*c-p[1]*s,p[0]*s+p[1]*c,*p[2:]])
def hull(d,z):
    """高さ z で、水平の向き d（x,y）へ進んだ時の髪の外面までの距離"""
    W=HW(np.clip(z,-20,263)); Y=np.where(d[1]>0,HF(np.clip(z,-20,263)),HB(np.clip(z,-20,263))); return ((abs(d[0])/W)**EX+(abs(d[1])/Y)**EX)**(-1/EX)
def hN(p):
    q=np.array([p[0]/90**2,p[1]/110**2,(p[2]-135)/125**2*(1 if p[2]>135 else .35)]); return q/np.linalg.norm(q)

def surf(d):
    """頭の中心から方角 d へ進んだ、髪の外面の点"""
    d=d/np.linalg.norm(d); lo,hi=20.,230.
    for _ in range(34):
        m=(lo+hi)/2; p=C0+d*m; r=np.hypot(p[0],p[1])
        if p[2]<262 and p[2]>-19 and r<hull(p[:2]/max(r,1e-6),p[2]): lo=m
        else: hi=m
    return C0+d*lo
WP=PI([0,.1,.35,.6,.8,.92,1],[.55,.85,1.,.94,.66,.30,0])
A=[]
def add(nm,P,W,l,col,h=.36,flat=.5,n=24,round_=.0,sm=True):
    """点の列 P と幅 W から束を作る。l=面からの浮き。毛先へ向かうほど断面を丸くして、どの向きからも厚みが見えるようにする"""
    P=np.array(P,float); W=np.array(W,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; s/=s[-1]; t=np.linspace(0,1,n)**.92; Q=(CubicSpline if len(P)<9 else PI)(s,P)(t); w=np.maximum(PI(s,W)(t),.2); N=[]; G=np.gradient(Q,axis=0); G/=np.linalg.norm(G,axis=1,keepdims=True); b=None
    for q,g in zip(Q,G):
        c=hN(q); c=c-g*(c@g); k=np.linalg.norm(c); c/=max(k,1e-6); b=c if b is None else b*(1-min(k,1)*.5)+c*min(k,1)*.5; b=b-g*(b@g); b/=np.linalg.norm(b); N.append(b.copy())
    N=np.array(N); Q=Q+N*(l*np.interp(t,[0,.15,1],[.2,1,1])-(0 if sm is None else np.interp(Q[:,2],[190,246],[0,11])))[:,None]
    def conf(C):   # 幅の広い所は頭の丸みに沿わせる
        C=C.copy()
        for i,p in enumerate(C):
            r=max(np.hypot(*p[:2]),1e-6); q=Q[i]; rq=max(np.hypot(*q[:2]),1e-6); e=np.clip((w[i]-8)/16,0,1)*np.interp(q[2],[225,245],[1,0]); C[i,:2]+=p[:2]/r*np.clip((hull(p[:2]/r,p[2])-r)-(hull(q[:2]/rq,q[2])-rq),-16,16)*e
        return C
    a=tube(Q,N,1.,h,7,col,lambda _:w,t,flat=flat,conf=(lambda c:c) if nm=='temple' else conf); k=len(a['v'])//n; a['uv'][:,1]=np.repeat(1-np.interp(1-t,[0,1],[0,1]),k); a['z']=np.repeat(Q[:,2],k); 
    if nm=='loop': a['uv'][:,0]=(2*col+1)/4-a['uv'][:,0]   # 明るい縁を前へ向ける
    A.append((nm,a)); return a
def L(end,tip,w,l=0.,col=0,start=None,leave=.35,dip=0.,bow=0.,h=.36,n=24,nm='lock'):
    """start（方位,高さ。なければつむじ）から頭の面に沿って end（方位,高さ）へ流れ、毛先 tip へ離れる"""
    def on(a,z): a=np.radians(a); d=np.array([np.sin(a),np.cos(a)]); return np.array([*(d*hull(d,z)),z])
    a=(WHORL if start is None else on(*start))-C0; b=on(*end)-C0; a/=np.linalg.norm(a); b/=np.linalg.norm(b); q=np.arccos(np.clip(a@b,-1,1)); c=np.cross(a,b); c/=max(np.linalg.norm(c),1e-6); P=[]
    for t in np.linspace(0,1,9): d=(a*np.sin((1-t)*q)+b*np.sin(t*q))/np.sin(q)+c*np.tan(np.radians(bow))*np.sin(np.pi*t); P.append(surf(d))
    P=np.array(P); tip=np.array(tip,float); g=P[-1]-P[-2]; g/=np.linalg.norm(g); f=tip-P[-1]; k=np.linalg.norm(f); q1=P[-1]+g*k*leave; q2=P[-1]+f*.72; q2[2]-=dip; q1[2]-=dip*.3; u=np.linspace(0,1,8)[1:,None]; P=np.vstack([P,(1-u)**3*P[-1]+3*u*(1-u)**2*q1+3*u*u*(1-u)*q2+u**3*tip]); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; s/=s[-1]; return add(nm,P,w*WP(s),l,col,h,n=n)
def F(pts,l=2.,col=0,h=.36,nm='bang',n=24):
    """設定画をなぞった点（x,y,高さ,幅）。前髪と、正面で見える大きなはね"""
    p=np.array(pts,float); return add(nm,p[:,:3],p[:,3],l,col,h,n=n,sm=None if nm in ('ahoge','loop') else True)
# ---- えり足（濃い色）
for x,y,z,a,w in ((4,-74,-3,180,50),(-32,-68,8,204,44),(33,-70,1,156,48),(-54,-44,5,230,42),(54,-46,9,131,40),(-67,-30,19,248,40),(67,-28,20,112,40)): L((a,40),(x,y,z),w,-13,1,start=(a,110),h=.3,n=16)
for x,y,z,a,w,b in ((-10,-104,26,187,62,5),(-60,-84,20,218,56,-8),(30,-98,36,165,54,8),(66,-74,24,142,56,6),(-80,-44,31,241,50,0),(76,-44,22,120,50,0)): L((a,62),(x,y,z),w,-9,1,start=(a,140),h=.3,n=16,bow=b,dip=3)
# ---- 後ろの中段
for x,y,z,a,w,b in ((-40,-122,46,198,70,-10),(18,-124,62,172,62,8),(-84,-100,58,222,62,-6),(66,-110,48,150,68,10),(-109,-58,68,243,52,0),(104,-58,48,118,54,4)): L((a,94),(x,y,z),w,-5,2,start=(a,195),h=.34,dip=8,bow=b)
for x,y,z,a,w,b in ((-66,-140,96,208,66,8),(56,-136,88,157,70,12),(-108,-96,80,232,58,-6),(100,-92,78,130,62,6)): L((a,124),(x,y,z),w,-1,0,start=(a,222),h=.38,dip=12,bow=b)
F([(-10,-84,196,50),(-10,-112,150,70),(-9,-124,114,62),(-8,-134,96,40),(-8,-143,86,20),(-8,-147,75,1)],0,0,h=.55)
# ---- 後ろの上段（つむじから）
for x,y,z,a,e,w,b,c in ((-92,-118,130,222,160,70,-14,0),(110,-84,142,124,172,62,12,2)): L((a,e),(x,y,z),w,3,c,dip=20,bow=b,h=.42,n=28)
F([(24,-40,240,40),(26,-92,206,66),(20,-116,166,66),(12,-128,134,50),(6,-145,120,32),(2,-160,118,16),(0,-171,128,1)],2,2,h=.6,n=28)
F([(62,-30,236,34),(76,-80,204,58),(76,-104,178,52),(74,-124,164,34),(72,-137,154,17),(72,-144,143,1)],4,0,h=.6)
F([(-6,-20,244,36),(-30,-72,226,58),(-44,-102,204,58),(-48,-126,192,40),(-46,-144,180,22),(-44,-158,164,1)],6,2,h=.6)
# ---- 横（耳の上）
for s in (-1,1): L((s*102,132),(s*99,-14,104),46,0,0,start=(s*80,214),h=.34,bow=8*s); L((s*82,132),(s*98,24,84),40,2,0,start=(s*62,222),h=.34,bow=5*s)
L((-100,150),(-121,-32,78),54,2,0,start=(-70,226),dip=8); L((-112,160),(-137,-58,124),54,4,2,dip=14,start=(-80,238)); L((102,140),(116,-28,66),54,2,0,start=(80,226),dip=8)
# ---- 正面から見える大きなはね
F([(74,34,204,30),(90,20,176,42),(106,6,144,38),(121,-2,124,28),(133,-6,110,16),(148,-8,111,1)],2)
F([(52,40,232,26),(76,44,204,40),(100,30,168,42),(124,12,144,28),(144,2,138,14),(159,-4,149,1)],6,3)
F([(26,60,238,26),(-34,66,214,42),(-80,44,176,46),(-103,8,142,40),(-126,-28,118,28),(-150,-58,116,14),(-161,-66,129,1)],4,2)
F([(38,58,238,24),(-6,72,234,44),(-54,56,212,52),(-98,14,188,44),(-126,-22,184,28),(-140,-44,197,14),(-143,-50,214,1)],8,2)
F([(40,40,246,22),(2,16,250,38),(-42,-34,242,44),(-74,-82,232,36),(-94,-108,241,20),(-100,-118,268,1)],10,3,h=.42)
F([(-60,30,226,24),(-92,22,176,34),(-102,12,128,30),(-104,8,102,18),(-98,10,80,1)],2,0,nm='temple')
# ---- 前髪
F([(38,70,232,26),(62,74,196,42),(84,48,150,42),(94,20,112,32),(91,14,86,18),(79,20,66,1)],1,2,nm='temple')
F([(30,66,234,24),(-40,68,210,42),(-75,51,162,40),(-83,36,122,34),(-81,28,94,22),(-68,30,66,1)],1,2,nm='temple')
F([(32,74,232,20),(-34,84,204,30),(-62,72,164,27),(-72,58,134,19),(-74,46,102,1)],3,0,nm='temple')
F([(33,77,232,20),(-22,95,204,30),(-49,87,168,25),(-59,77,142,17),(-61,68,117,1)],4,0,nm='temple')
F([(34,80,232,20),(-8,106,202,30),(-30,111,170,27),(-38,111,146,20),(-42,107,121,1)],5,2,nm='temple')
F([(38,78,228,16),(50,95,192,28),(65,79,160,24),(77,58,132,1)],1,0,nm='temple')
F([(36,78,230,22),(62,85,182,32),(77,56,138,33),(79,44,104,29),(72,40,80,16),(57,46,62,1)],3,nm='temple')
F([(34,82,230,22),(14,116,182,44),(-4,122,142,44),(-6,118,114,26),(5,108,91,1)],5,2)
F([(37,82,230,18),(36,114,184,24),(27,126,148,22),(20,125,128,14),(15,119,108,1)],7,2)
F([(35,80,232,18),(6,112,200,28),(-10,122,164,30),(-14,121,128,22),(-8,113,94,1)],7,2)
F([(48,52,236,14),(74,68,222,22),(94,66,196,22),(106,52,166,13),(114,42,146,1)],7,3)
# ---- 前で浮く細い輪と、頭頂の一本
F([(46,44,228,12),(58,62,233,12),(80,86,226,12),(100,104,217,10),(113,116,205,9),(121,121,191,7),(123,119,174,1)],0,3,h=.7,nm='loop',n=28)
F([(50,44,238,10),(59,48,260,14),(48,34,281,13),(20,8,295,12),(-12,-16,294,8),(-34,-38,285,5),(-47,-57,275,1)],0,3,h=.8,nm='ahoge',n=30)
def base():
    """束の下に敷く面。すき間から頭が見えないように、束より内側へ置く"""
    a=np.linspace(-180,180,73); s=np.linspace(0,1,26); q=np.abs(a); lim=np.interp(q,*LIM); P=np.zeros((26,73,3)); U=np.zeros((26,73,2))
    for j,t in enumerate(a):
        d=np.array([np.sin(np.radians(t)),np.cos(np.radians(t))])
        for i,k in enumerate(s): z=258-(258-lim[j])*k**1.5; r=hull(d,z); p=np.array([*(d*r),z]); P[i,j]=p-hN(p)*np.interp(z,[20,60,115,150,235,262],[14,14,24,26,18,8]); U[i,j]=((1 if z<112 else 0)*.25+.125,.35)
    P[0]=P[0].mean(0); n,m=26,73; i=np.arange(n-1)[:,None]*m+np.arange(m-1)[None]; F_=np.concatenate([np.stack([i,i+m,i+m+1],-1).reshape(-1,3),np.stack([i,i+m+1,i+1],-1).reshape(-1,3)]); v=P.reshape(-1,3); c=np.cross(v[F_[:,1]]-v[F_[:,0]],v[F_[:,2]]-v[F_[:,0]])
    if (c*(v[F_].mean(1)-C0)).sum()<0: F_=F_[:,::-1]
    return dict(v=v,f=F_,uv=U.reshape(-1,2),ol=np.full(len(v),1.5))
def texture(path):
    """横4列：0=ふつう 1=濃い下の段 2=光の入る前髪 3=明るい縁。縦は上が根元、下が毛先"""
    H,W=1024,1024; w=W//4; r=np.random.RandomState(4); h=lambda s:np.array([int(s[i:i+2],16) for i in (1,3,5)],float); O=np.zeros((H,W,3)); y=np.linspace(0,1,H)[:,None]; x=np.linspace(0,1,w)[None]; s=lambda a,b,q:(lambda t:t*t*(3-2*t))(np.clip((q-a)/(b-a),0,1))
    for i,(b,d,l) in enumerate((('#714437','#4a2e2a','#96543a'),('#3f2929','#2c1c1e','#4c302d'),('#714437','#4a2e2a','#96543a'),('#714437','#4a2e2a','#96543a'))):
        c=np.tile(h(b),(H,w,1)); mix=lambda c,q,t:c+(h(q)-c)*np.clip(t,0,1)[...,None]
        c=mix(c,d,s(.80,1.0,x)*.7*np.ones_like(y)); c=mix(c,d,s(.86,1.,y)*.35*np.ones_like(x))
        for X0,Y0,hw in ((.30,.30,.017),(.68,.42,.013)): c=mix(c,d,s(.004,-.004,np.abs(x-.5-(X0-.5)*(1.2-.5*y))-hw*s(Y0,.8,y))*s(Y0,Y0+.05,y))   # 毛先へ向かう細い筋
        e=np.minimum(x,1-x); c=mix(c,'#2c1816',s(.052,.034,e)*s(.10,.3,y)*(.95 if i!=1 else .6))
        if i==2:   # つやは、下がぎざぎざの帯
            zz=np.interp(x[0],[0,.12,.2,.3,.38,.5,.56,.68,.76,.88,1],[.24,.27,.37,.30,.42,.32,.44,.33,.38,.28,.24]); up=np.interp(x[0],[0,.12,.5,.88,1],[.24,.23,.18,.23,.24]); c=mix(c,l,s(.006,-.006,up[None]-y)*s(.006,-.006,y-zz[None]))
        if i==3: c=mix(c,'#d98236',s(.70,.76,x+.05*np.sin(y*9))*s(.05,.2,y)*s(1.,.8,y)); c=mix(c,'#f0a452',s(.86,.90,x+.03*np.sin(y*11))*s(.08,.25,y)*s(.95,.75,y))
        O[:,i*w:(i+1)*w]=c
    Image.fromarray(O.clip(0,255).astype('uint8')).save(path)
def parts(fit=True):
    """fit=設定画の輪郭へ寄せた細かいずれ（fit.py が書く hair_fit.npz）を足す"""
    R=[(n,dict(p)) for n,p in A+[('base',base())]]; f=os.path.dirname(os.path.abspath(__file__))+'/hair_fit.npz'
    if fit and os.path.exists(f):
        z=np.load(f)['d']; i=0
        if len(z)==sum(len(p['v']) for _,p in R):
            for _,p in R: k=len(p['v']); p['v']=p['v']+z[i:i+k]; i+=k
        else: print('hair_fit.npz が古い。fit.py を動かし直す')
    return R
def neck(path='/tmp/r2/neck.png'):
    """首。あごの下の濃い影と、設定画と同じ形の影を絵で入れる"""
    n=64; a=np.linspace(0,2*np.pi,n+1); z=np.linspace(-70,60,40); H,W=512,1024; A=np.linspace(0,2*np.pi,W)[None]; Z=np.linspace(60,-70,H)[:,None]; X=40*np.sin(A); Y=2-(Z+10)*.12+41*np.cos(A); jaw=np.interp(np.abs(X),[0,4,14,22,33,41,60],[-2,-1,4,8,16,21,40]); fr=np.cos(A)>0; c=np.tile(np.array([250,201,150.]),(H,W,1)); sh=fr&((Z>jaw-46+np.where(X>0,X*.9,0))&(np.abs(X)<38.5)|(Y>7+(48-Z)*.36)&(np.abs(X)>30)); c[np.broadcast_to(sh,(H,W))]=(203,118,88); dk=(np.cos(A)>.62)&(Z>jaw-10); c[np.broadcast_to(dk,(H,W))]=(40,22,22); Image.fromarray(c.astype('uint8')).resize((W,H)).save(path)
    th=lambda q:(lambda u:u*u*(3-2*u))(np.clip((q+14)/26,0,1)); V=np.array([(40*np.sin(t),2-(q+10)*.12+41*np.cos(t)+15*th(q)*max(np.cos(t),0)**2,q) for q in z for t in a]); U=np.array([(t/(2*np.pi),(60-q)/130) for q in z for t in a]); i=np.arange(39)[:,None]*(n+1)+np.arange(n)[None]; F=np.concatenate([np.stack([i,i+n+1,i+n+2],-1).reshape(-1,3),np.stack([i,i+n+2,i+1],-1).reshape(-1,3)]); c=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if (c*(V[F].mean(1)*[1,1,0])).sum()>0 else F[:,::-1]
    return dict(rid=2,v=V,f=F,uv=U,ol=2.6,tex=path,sh=(.93,.88,.86),th=-.2,soft=.05)
def calm(q,v):
    """陰影は、束の丸みと頭全体の丸みを混ぜた向きで付ける（細かい角ばった影を出さない）"""
    from view import normals; n=normals(v,q['f']); g=np.stack([v[:,0]/90**2,v[:,1]/110**2,(v[:,2]-120)/125**2],1); g/=np.linalg.norm(g,axis=1,keepdims=True); return n*.3+g*.7
def scene(tex,yaw=0):
    return [dict(q,tex=tex,n=calm(q,q['v']),back=2.,sh=(.70,.62,.64),th=.02,soft=.03,ink=(.12,.06,.055),order=0,rid=1) for n,q in parts()]
def seen(yaw):
    """顔の細かな見え方の調整だけに使う"""
    a=lambda c:abs((yaw-c+180)%360-180); s=lambda lo,hi,x:(lambda t:t*t*(3-2*t))(np.clip((x-lo)/(hi-lo),0,1)); return s(50,8,a(-90)),0.
