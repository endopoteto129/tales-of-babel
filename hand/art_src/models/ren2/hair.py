# レンの髪。つむじから流れる大きな束を1本ずつ作る。束の位置は、頭の中心から見た方角(方位,仰角)で決める
# 方位 0=正面, 90=本人の左, 180=後ろ。設定画の正面・横・後ろの毛先に合わせた
import numpy as np,os
from scipy.interpolate import CubicSpline, PchipInterpolator as PI
from PIL import Image
from scipy.ndimage import gaussian_filter as gf
C0=np.array([0.,6.,140.]); POLE=(42,64)
def D(a,e): a,e=np.radians(a),np.radians(e); return np.stack([np.sin(a)*np.cos(e),np.cos(a)*np.cos(e),np.sin(e)],-1)
def surf(d):
    """方角 -> 髪の土台の面（頭より少し外）。上は楕円、下はえり足へ細くなる"""
    d=d/np.linalg.norm(d,axis=-1,keepdims=True); up=d[...,2]>0; ry=np.where(d[...,1]>0,94.,97.); rz=np.where(up,110.,150.); rx=93.; r=1/np.sqrt((d[...,0]/rx)**2+(d[...,1]/ry)**2+(d[...,2]/rz)**2); p=d*r[...,None]
    z=p[...,2]; k=np.interp(z,[-135,-110,-80,-45,-15,0],[.50,.56,.70,.88,.98,1.]); p[...,:2]*=k[...,None]; return p+C0
def nrm(p): q=(p-C0)/np.array([93.,96.,125.])**2; return q/np.linalg.norm(q,axis=-1,keepdims=True)
WP=PI([0,.15,.4,.6,.78,.91,1],[.45,.8,1.,.90,.60,.28,0])
WF=PI([0,.2,.45,.6,.75,.88,1],[.45,.85,1.,.86,.54,.24,0])
_r=np.random.RandomState(7)
def lock(end,w,h=.34,lift=(0,0,0),tip=None,bow=0.,dip=0.,out=.6,start=None,s0=.02,n=20,m=7,col=0,wp=WP,tw=0.,flat=.45):
    """つむじから方角 end=(方位,仰角) まで髪の面に沿って流れ、そこから離れて毛先 tip（頭の単位 x,y,z）へ。bow=途中の横へのふくらみ(度)、dip=はねる前に沈む量、out=外へ出てから曲がる割合"""
    a,b=D(*(start or POLE)),D(*end); q=np.arccos(np.clip(a@b,-1,1)); t=np.linspace(s0,1,40)[:,None]; d=(a*np.sin((1-t)*q)+b*np.sin(t*q))/np.sin(q); c=np.cross(a,b); c/=np.linalg.norm(c); d=d+c*np.tan(np.radians(bow))*np.sin(np.pi*t); P=surf(d); N=nrm(P); P=P+N*PI([0,.5,1],lift)(t[:,0])[:,None]
    if tip is not None:
        a=P[-1]; e=np.array(tip,float); g=P[-1]-P[-3]; g/=np.linalg.norm(g); f=e-a; q1=a+g*np.linalg.norm(f)*.3; q2=a+f*[out,out,out]; q2[2]=q2[2] if dip<=0 else min(a[2],e[2])-dip; q2[2]-=min(dip,0); u=np.linspace(0,1,24)[1:,None]; P=np.vstack([P,(1-u)**3*a+3*u*(1-u)**2*q1+3*u*u*(1-u)*q2+u**3*e])
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; s/=s[-1]; t=np.linspace(0,1,n)**.9; P=np.stack([PI(s,P[:,i])(t) for i in range(3)],1)
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); O=[]; b=nrm(P[:1])[0]   # 向きは根元から運ぶ（毛先でねじれない）
    for i in range(n):
        g=nrm(P[i:i+1])[0]; b=b*.75+g*.25 if (b@g)>.2 else b; b=b-T[i]*(b@T[i]); b/=np.linalg.norm(b); O.append(b.copy())
    return tube(P,np.array(O),w,h,m,col,wp,t,tw,flat)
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
# ---- 設定画をなぞった束。正面(4.6度起こす)、横、左右反転した後ろ姿の3枚に重ねて置いた ----
_Z=[-20,-5,20,40,60,80,100,120,140,160,180,200,220,240,255,263]
HW=PI(_Z,[34,38,50,68,90,99,104,108,110,110,106,98,86,66,40,6]); HF=PI(_Z,[95,95,95,95,95,100,112,122,126,126,120,110,98,72,45,10]); HB=PI(_Z,[36,42,55,75,92,105,112,118,118,116,112,104,92,70,40,6]); EX=2.3
BY=20.   # 後ろ姿の絵の向き：真後ろから、右のほほが見える側へ20度
def _rot(p,a): a=np.radians(a); c,s=np.cos(a),np.sin(a); return np.array([p[0]*c-p[1]*s,p[0]*s+p[1]*c,*p[2:]])
def hull(d,z):
    """高さ z で、水平の向き d（x,y）へ進んだ時の髪の外面までの距離"""
    W=HW(np.clip(z,-20,263)); Y=np.where(d[1]>0,HF(np.clip(z,-20,263)),HB(np.clip(z,-20,263))); return ((abs(d[0])/W)**EX+(abs(d[1])/Y)**EX)**(-1/EX)
def hN(p):
    q=np.array([p[0]/90**2,p[1]/110**2,(p[2]-135)/125**2*(1 if p[2]>135 else .35)]); return q/np.linalg.norm(q)
def put(v,u,z,l,d=None):
    """絵の上の点 (u,z) を、その向きから見える髪の面へ置く。v=f 正面 / s 右横(u=前後) / b 後ろ"""
    dr={'f':np.array([0,1.]),'s':np.array([-1.,0]),'b':_rot(np.array([0,-1.]),-BY)}[v]; sd={'f':np.array([1.,0]),'s':np.array([0,1.]),'b':_rot(np.array([-1.,0]),-BY)}[v]; o=sd*u; lo,hi=-20.,170.
    if d is not None: q=o+dr*d
    elif hull(o/max(np.linalg.norm(o),1e-6),z)<=np.linalg.norm(o)+1: q=o
    else:
        lo=0.
        for _ in range(30):
            m=(lo+hi)/2; q=o+dr*m; n=np.linalg.norm(q)
            if n<hull(q/max(n,1e-6),z): lo=m
            else: hi=m
    p=np.array([q[0],q[1],z]); n=hN(p); n=n-np.array([sd[0],sd[1],0])*(n[:2]@sd)-np.array([0,0,n[2]]); return p+n*l
VD=dict(f=(0,1,0),s=(-1,0,0),b=(-np.sin(np.radians(-BY)),-np.cos(np.radians(BY)),0))
A=[]
def T(v,pts,l=4.,col=0,h=.34,flat=.5,face=.45,n=26,nm='lock',d=None,side=None,back=None,sd=None,bd=None,mir=False):
    """v=絵の向き。pts=[(横,高さ,幅)] または [(x,y,z,幅)]。d=奥行きを直接決める時の値（根元→毛先）
    side/back=横と後ろの設定画で、同じ束が描かれている位置。見る向きに合わせて束がそこへ動く（向きごとの絵を全部満たすため）"""
    def one(v,pts,d,face=face):
        P=[];W=[]
        for i,p in enumerate(pts):
            if len(p)==4: q=np.array(p[:3],float); P.append(q+hN(q)*l*(p[3]>3)); W.append(p[3])
            else: P.append(put(v,p[0],p[1],l if p[2]>3 else l*.5,None if d is None else np.interp(i/(len(pts)-1),np.linspace(0,1,len(d)),d))); W.append(p[2])
        P=np.array(P); P[0]-=hN(P[0])*(l+5); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; s/=s[-1]; t=np.linspace(0,1,n)**.92; Q=CubicSpline(s,P)(t); w=np.maximum(PI(s,W)(t)*np.clip(.35+t/.12,0,1),.2)
        vd=np.array(VD[v],float); G=np.gradient(Q,axis=0); G/=np.linalg.norm(G,axis=1,keepdims=True); N=[]; b=None
        for q,g in zip(Q,G):
            c=hN(q)*(1-face)+vd*face; c=c-g*(c@g); k=np.linalg.norm(c); c=c/max(k,1e-6); b=c if b is None else b*(1-min(k,1)*.6)+c*min(k,1)*.6; b=b-g*(b@g); b/=np.linalg.norm(b); N.append(b.copy())
        g=lambda p:(lambda r:hull(p[:2]/r,p[2])-r)(max(np.hypot(*p[:2]),1e-6)); G0=np.array([g(q) for q in Q]); E=np.exp(-(np.maximum(-G0-6,0)/8)**2)*np.clip((w-8)/16,0,1)*np.interp(Q[:,2],[235,250],[1,0])
        def conf(C):   # 幅の広い束は、頭の丸みに沿わせる（毛先のはねは除く）
            C=C.copy()
            for i,p in enumerate(C):
                if E[i]>.02: r=max(np.hypot(*p[:2]),1e-6); C[i,:2]+=p[:2]/r*np.clip(g(p)-G0[i],-14,14)*E[i]
            return C
        a=tube(Q,np.array(N),1.,h,7,col,lambda _:w,t,flat=flat,conf=conf); k=len(a['v'])//n
        if col==2:   # 光の帯は、設定画と同じ高さ（215〜182）に置く
            y=np.repeat(np.interp(-Q[:,2],[-245,-228,-188,-150,-90],[.02,.24,.5,.62,.99]),k); a['uv'][:,1]=y+(a['uv'][:,0]*4%1-.5)*.08
        return a
    a=one(v,pts,d); a['vs']=(one('s',side,sd,.8)['v'] if side else a['v'])-a['v']; a['vb']=(one('b',back,bd,.8)['v'] if back else a['v'])-a['v']; A.append((nm,a))
    if mir:
        m={k:np.array(x,copy=True) if isinstance(x,np.ndarray) else x for k,x in a.items()}; m['v'][:,0]*=-1; m['f']=m['f'][:,::-1]; m['vs']*=0; m['vb']*=0; A.append((nm+'_L',m))
# --- 正面と横の両方に描かれている束（x,y,z,幅）
T('f',[(38,45,236,22),(2,2,245,36),(-45,-50,235,38),(-76,-92,228,30),(-95,-114,240,17),(-100,-118,268,1)],4,3,back=[(44,240,14),(58,241,12),(80,244,17),(91,258,18),(86,276,10),(70,287,1)],bd=(-30,40,60))
T('f',[(46,46,236,14),(30,24,249,26),(4,2,250,30),(-28,-30,242,28),(-62,-72,230,1)],4,0,face=.8,back=[(46,238,14),(34,252,24),(8,252,28),(-22,246,22),(-60,232,1)],bd=(20,60,40))
T('f',[(28,28,250,10),(0,5,259,12),(-22,-8,261,8),(-47,-14,261,1)],2,3,n=16,back=[(30,246,10),(5,250,12),(-18,246,8),(-40,238,1)],bd=(60,60))
T('f',[(36,68,226,20),(-18,84,226,40),(-68,56,205,46),(-108,-22,185,36),(-130,-52,184,22),(-141,-70,197,12),(-143,-76,214,1)],4,0,side=[(66,226,20),(30,214,42),(-8,196,46),(-42,182,36),(-66,182,20),(-76,189,1)],sd=(-30,60,100,112,118,122),back=[(50,228,20),(80,206,34),(106,184,34),(128,164,24),(149,158,13),(166,170,1)],bd=(10,20,0,-10))
T('f',[(10,96,204,26),(-38,104,168,40),(-78,62,140,40),(-108,-28,122,28),(-133,-54,114,18),(-153,-74,116,10),(-161,-81,129,1)],3,
  side=[(66,206,24),(26,168,40),(-18,144,40),(-55,131,26),(-74,133,12),(-81,143,1)],sd=(60,107,114,120,122,124),back=[(86,176,30),(106,136,38),(118,104,28),(128,88,14),(143,88,1)],bd=(20,10,0,-10))
# --- 正面：右側（向かって左）の外まわり
T('f',[(-58,234,16),(-94,217,13),(-114,197,1)],1,3,n=16,d=(-20,-60),side=[(-30,196,30),(-62,176,30),(-84,164,18),(-94,150,1)],back=[(84,220,14),(112,212,12),(130,196,8),(136,181,1)],bd=(0,0))
T('f',[(-86,184,30),(-114,170,24),(-130,150,13),(-137,126,1)],1,d=(-35,-70),side=[(-50,206,30),(-88,180,36),(-100,140,28),(-104,112,16),(-94,88,1)],back=[(96,176,34),(126,148,24),(144,128,12),(150,109,1)],bd=(-10,-10))
T('f',[(-92,130,44),(-106,108,36),(-117,94,20),(-124,84,8),(-122,73,1)],1,d=(-25,-60),side=[(-30,168,36),(-60,146,36),(-76,118,26),(-78,98,14),(-72,82,1)],back=[(98,106,34),(114,86,20),(119,72,10),(111,61,1)],bd=(-10,-10))
T('f',[(-84,112,46),(-97,86,34),(-100,70,18),(-107,60,7),(-113,56,1)],0,d=(-35,-65),side=[(-92,128,36),(-114,90,30),(-116,68,18),(-114,48,1)],back=[(84,90,34),(90,62,18),(90,48,8),(96,38,1)],bd=(-10,-10))
T('f',[(-64,-34,76,34),(-68,-40,54,24),(-69,-44,40,11),(-79,-46,30,1)],0,1,back=[(70,92,34),(65,66,26),(60,38,1)],bd=(25,30))
T('f',[(-48,-32,58,30),(-49,-38,34,26),(-49,-42,19,14),(-56,-44,8,1)],0,1,back=[(44,54,34),(50,30,18),(49,4,1)],bd=(30,20))
# --- 正面：左側（向かって右）の外まわり
T('f',[(40,50,236,16),(62,46,232,22),(82,40,218,20),(97,36,203,10)],4,3,side=[(46,238,16),(70,233,22),(90,220,22),(110,208,10)],sd=(-40,-50))
T('f',[(74,84,214,14),(98.5,96,206,9),(109,104,202,8),(116.5,110,193,7),(122.5,112,181,6),(123,112,166,1)],0,3,h=.5,nm='loop',side=[(78,224,14),(94,223,11),(109,222.5,8),(121,213.5,7),(123,201,6),(119,187,1)],sd=(-40,-60),back=[(-40,236,20),(-72,226,18),(-98,204,12),(-108,182,1)],bd=(20,60))
T('f',[(40,66,222,20),(74,58,200,32),(102,36,166,32),(124,14,144,22),(144,2,138,11),(159,-4,149,1)],3,3,back=[(-56,206,34),(-98,178,32),(-124,163,20),(-145,165,11),(-155,177,1)],bd=(10,0))
T('f',[(74,30,196,34),(102,10,154,36),(121,0,126,30),(132,-6,108,13),(148,-8,111,1)],2,back=[(-76,140,40),(-100,104,28),(-122,88,14),(-139,93,1)],bd=(0,0))
T('f',[(94,130,44),(112,104,34),(121,88,16),(119,74,8),(113,65,1)],1,d=(-15,-45),back=[(-92,172,34),(-114,148,22),(-125,133,14),(-128,118,8),(-124,103,1)],bd=(0,0))
T('f',[(84,110,46),(100,86,26),(100,68,12),(102,55,7),(108,48,1)],0,d=(-25,-50),back=[(-84,112,34),(-95,82,22),(-98,64,9),(-102,50,1)],bd=(0,0))
T('f',[(62,-34,66,34),(64,-40,40,18),(73,-44,19,1)],0,1,back=[(-66,80,28),(-82,60,8),(-77,47,5),(-72,38,1)],bd=(30,20))
T('f',[(45,-32,56,30),(49,-40,24,18),(54,-44,3,1)],0,1,back=[(-44,50,34),(-50,26,14),(-60,14,1)],bd=(40,30))
# --- 前髪
T('f',[(34,86,218,24),(12,113,170,52),(-1,120,135,44),(-3,117,110,24),(5,106,91,1)],5,2,side=[(92,215,22),(101,170,44),(109,132,48),(111,111,38),(107,99,24),(104,90,1)],sd=(-34,-5,0))
T('f',[(-14,112,168,20),(-19,116,128,20),(-17,110,108,12),(-8,102,95,1)],3,side=[(92,200,20),(101,160,30),(105,125,34),(102,107,26),(91,92,1)],sd=(0,17,24))
T('f',[(38,90,214,16),(33,116,180,20),(26,127,145,22),(19,126,128,12),(15,122,112,1)],7,2,side=[(94,214,18),(112,170,30),(124,130,24),(127,112,12),(123,100,1)],sd=(-36,-25,-13))
T('f',[(36,76,222,20),(18,108,196,34),(-10,116,177,24),(-44,106,173,1)],12,2,side=[(66,224,20),(45,195,36),(14,172,28),(-16,161,1)],sd=(-30,100,120,126))
T('f',[(0,94,212,30),(-36,114,172,40),(-60,92,130,34),(-70,62,98,26),(-68,44,78,16),(-57,42,62,1)],3,2,side=[(82,212,26),(57,170,40),(36,128,36),(27,96,26),(32,80,14),(41,70,1)],sd=(0,102,90,74,66,57))
T('f',[(-20,78,212,30),(-56,100,166,38),(-81,64,122,40),(-87,30,98,30),(-83,15,78,16),(-71,17,66,1)],1,side=[(70,212,26),(38,165,40),(18,125,32),(10,98,18),(12,86,10),(18,77,1)],sd=(20,106,104,96,88,75))
T('f',[(-10,94,204,20),(-34,98,160,24),(-55,72,124,18),(-65,52,104,10),(-62,46,89,1)],5,side=[(80,204,24),(72,160,32),(52,125,26),(43,105,12),(46,90,1)],sd=(10,100,84,66,64))
T('f',[(42,86,216,16),(58,108,176,34),(69,86,136,38),(76,62,102,28),(71,46,80,16),(57,46,62,1)],3,2)
T('f',[(48,80,214,22),(74,90,182,38),(91,54,140,38),(94,24,108,30),(88,14,84,18),(76,18,66,1)],1)
T('s',[(48,86,212,16),(60,106,192,18),(68,131,166,17),(72,139,147,9),(72,137,127,1)],2,3,h=.45)      # 横から見て前へ浮く束
T('f',[(-71,50,92,16),(-67,50,77,13),(-61,48,67,7),(-54,46,62,1)],2,side=[(34,112,16),(33,96,13),(36,82,7),(41,71,1)],sd=(72,70,66,60))
T('f',[(71,52,92,16),(68,52,77,13),(63,50,67,7),(55,48,62,1)],2)
# --- 横と後頭部
T('f',[(-70,152,34),(-87,116,32),(-93,94,22),(-91,76,1)],2,d=(70,30),side=[(22,176,34),(12,146,28),(4,126,14),(0,116,1)],sd=(98,100,99,96),mir=True)     # 耳の上半分にかかる束
T('s',[(-62,228,30),(-112,202,30),(-140,186,16),(-156,165,1)],2,3,nm='rear')
T('s',[(-80,212,34),(-118,182,28),(-135,162,12),(-143,144,1)],1,nm='rear')
T('s',[(-70,196,44),(-116,148,42),(-128,124,30),(-150,119,16),(-169,127,1)],2,nm='rear')
T('s',[(-90,150,38),(-122,110,26),(-134,94,14),(-144,86,8),(-145,76,1)],1,nm='rear')
for q in ([(-30,196,30),(-62,176,30),(-84,164,18),(-94,150,1)],[(-50,206,30),(-88,180,36),(-100,140,28),(-104,112,16),(-94,88,1)],[(-30,168,36),(-60,146,36),(-76,118,26),(-78,98,14),(-72,82,1)],[(50,216,20),(10,200,36),(-30,178,34),(-62,172,1)],[(-20,216,24),(-60,196,38),(-100,170,28),(-122,160,1)]): T('s',q,0); A[-1][1]['v'][:,0]*=-1; A[-1][1]['f']=A[-1][1]['f'][:,::-1]     # 左耳の後ろ
for p in ([(-84,62,40),(-80,40,20),(-92,26,1)],[(-62,48,36),(-61,26,18),(-69,12,1)],[(-38,46,32),(-44,20,18),(-45,2,1)],[(-31,64,26),(-26,45,17),(-21,31,9),(-18,20,1)]): T('s',p,-2,1,mir=True)
# --- 後ろ（反転した絵の横位置）
for p in ([(-34,40,26),(-37,14,18),(-37,-4,8)],[(2,46,44),(0,14,26),(1,-8,1)],[(28,40,26),(30,20,14),(28,6,1)]): T('b',p,-2,1)
for nm,a in A:   # 後頭部から手前へ突き出す毛先は、真後ろから見た時だけ頭の丸みへ引っ込める
    if nm=='rear': v=a['v']; r=np.linalg.norm(v[:,:2],axis=1); k=np.array([hull(p[:2]/max(q,1e-6),p[2]) for p,q in zip(v,r)]); a['vb'][:,:2]=v[:,:2]*np.minimum(1,(k-30)/r)[:,None]-v[:,:2]
def seen(yaw):
    """見る向きごとの、横・後ろの絵へ寄せる割合"""
    a=lambda c:abs((yaw-c+180)%360-180); s=lambda lo,hi,x:(lambda t:t*t*(3-2*t))(np.clip((x-lo)/(hi-lo),0,1)); return s(50,8,a(-90)),s(60,10,a(180+BY))
T('f',[(52,49,238,9),(59,50,260,14),(48,36,281,13),(20,10,295,12),(-12,-16,294,8),(-34,-38,285,5),(-47,-57,275,1)],0,3,face=.6,h=.6,flat=.8,nm='ahoge',side=[(48,244,9),(49,261,14),(37,279,13),(12,292,12),(-13,291,8),(-40,281,5),(-57,267,1)],sd=(-52,-50,0,47),back=[(-33,250,9),(-36,267,14),(-25,285,13),(-2,297,11),(17,296,7),(28,291,5),(34,285,1)],bd=(-49,-36,20,57))
def base():
    """髪の土台。すき間から頭が見えないように敷く。えり足は濃い色の一枚の面で、毛先だけ束を足す"""
    a=np.linspace(-180,180,91); s=np.linspace(0,1,30); lim=np.where(a<0,np.interp(-a,[0,16,26,38,50,62,88,108,116,122,135,180],[172,162,155,136,124,119,113,110,58,38,20,10]),np.interp(a,[0,20,30,38,62,88,108,116,122,135,180],[172,168,147,125,119,113,110,58,38,20,10])); P=np.zeros((30,91,3)); U=np.zeros((30,91,2))
    for j,t in enumerate(a):
        d=np.array([np.sin(np.radians(t)),np.cos(np.radians(t))])
        for i,q in enumerate(s): z=261-(261-lim[j])*q**1.5; r=hull(d,z); p=np.array([*(d*r),z]); P[i,j]=p-hN(p)*np.interp(z,[60,115,150,235,262],[3,6,17,17,8]); U[i,j]=((t+180)/360,q)
    P[0]=P[0].mean(0); n,m=30,91; i=np.arange(n-1)[:,None]*m+np.arange(m-1)[None]; F=np.concatenate([np.stack([i,i+m,i+m+1],-1).reshape(-1,3),np.stack([i,i+m+1,i+1],-1).reshape(-1,3)]); v=P.reshape(-1,3); c=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]])
    if (c*(v[F].mean(1)-C0)).sum()<0: F=F[:,::-1]
    return dict(v=v,f=F,uv=U.reshape(-1,2),ol=np.full(len(v),2.3))
def inkmap(im):
    """設定画の髪を、線・濃い色・地の色・光・縁の5色のくっきりした絵に直す"""
    a=np.asarray(im.convert('RGB'),float); pal=np.array([(38,20,20),(58,37,38),(112,68,55),(150,84,58),(226,146,68)],float); src=np.array([(34,20,20),(55,35,36),(106,64,54),(148,86,62),(236,162,92)],float)
    a=np.stack([gf(a[...,i],1.) for i in range(3)],-1); d=((a[...,None,:]-src)**2).sum(-1); w=np.stack([gf((d.argmin(-1)==i).astype(float),1.6) for i in range(5)],-1); return pal[w.argmax(-1)]*.55+a*.45
def shell(path,p):
    """土台の絵。横と後ろの設定画の線を、同じ場所へ写す（左横は右横の鏡写し）"""
    import match as M; H,W=1024,2048; g=[(p['v']+k).reshape(30,91,3) for k in (p['vs'],p['vb'],0*p['v'])]; from scipy.ndimage import map_coordinates as mc; T,Q=np.meshgrid(np.linspace(0,90,W),np.linspace(0,1,H)*29); pos=[np.stack([mc(k[...,i],[Q,T],order=1) for i in range(3)],-1) for k in g]
    az=np.linspace(-180,180,W)[None]*np.ones((H,1)); z=pos[2][...,2]; C=np.where((z<112)[...,None],(58,37,38),(112,68,55)).astype(float); s=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
    def take(v,P,yaw):
        im=M.art(v); R=M.aregions(v); a=np.radians(yaw); rt=np.array([np.cos(a),-np.sin(a),0]); cx=np.array(M.cam(v)['cx'],float); q=P-cx; x=(q@rt)*3+540; y=540-q[...,2]*3; I=inkmap(im); from scipy.ndimage import binary_erosion as be; ok=be(R==1,iterations=5); X=np.clip(x,0,1079).round().astype(int); Y=np.clip(y,0,1079).round().astype(int); return I[Y,X],ok[Y,X]
    e=lambda c,w:np.abs((az-c+180)%360-180)<w
    Pm=pos[0].copy(); mir=pos[2].copy(); mir[...,0]*=-1
    for v,P,yaw,m in (('side',Pm,-90,e(-90,48)),('side',mir,-90,e(90,48)),('back',pos[1],180+BY,(az<-138)|(az>137))):
        I,ok=take(v,P,yaw); m=m&ok; C[m]=I[m]
    Image.fromarray(C.clip(0,255).astype('uint8')).save(path)
def texture(path):
    """横4列：0=ふつう 1=濃い下の層 2=前髪・明るい縁。縦は上が根元、下が毛先"""
    H,W=1024,1024; w=W//4; r=np.random.RandomState(4); h=lambda s:np.array([int(s[i:i+2],16) for i in (1,3,5)],float); O=np.zeros((H,W,3)); y=np.linspace(0,1,H)[:,None]; x=np.linspace(0,1,w)[None]; s=lambda a,b,q:(lambda t:t*t*(3-2*t))(np.clip((q-a)/(b-a),0,1))
    for i,(b,d,l,g) in enumerate((('#754839','#442b28','#8a5540',.7),('#40292a','#2c1c1e','#553530',.35),('#784a3b','#472c28','#9c573a',1.),('#754839','#3e2826','#8d5842',1.))):
        c=np.tile(h(b),(H,w,1)); mix=lambda c,q,t:c+(h(q)-c)*np.clip(t,0,1)[...,None]
        st=gf(r.rand(H,w),(90,1.6)); st=(st-st.mean())/st.std(); c=mix(c,d,s(.7,1.6,st)*.10); c=mix(c,l,s(.7,1.6,-st)*.10*g)
        c=mix(c,d,s(.75,1.02,x)*(.75 if i<3 else 0)*np.ones_like(y)); c=mix(c,d,s(.25,.0,y)*.35*np.ones_like(x)); c=mix(c,d,s(.72,1.,y)*.45*np.ones_like(x))
        if i==2:   # 光は、下がぎざぎざの帯（設定画のM字の光）
            zz=np.interp(x[0],[.0,.12,.2,.3,.38,.5,.56,.68,.76,.88,1],[.30,.33,.42,.36,.46,.37,.48,.38,.43,.33,.30]); up=np.interp(x[0],[0,.12,.5,.88,1],[.30,.31,.27,.31,.30]); c=mix(c,l,s(.006,-.006,up[None]-y)*s(.006,-.006,y-zz[None]))
        for X0,Y0,Y1,hw,k in () if i==2 else ((.40,.24,.50,.125,1.),(.585,.29,.43,.05,1.),(.235,.31,.45,.04,.9)):   # 光は、流れに沿った細長いひし形
            t=(y-Y0)/(Y1-Y0); q=np.clip(np.minimum(t/.35,(1-t)/.65),0,1); c=mix(c,l,s(.006,-.006,np.abs(x-X0-.02*np.sin(t*5))-hw*q)*(q>0)*(k if g==1 else .35*g))
        for X0,Y0,hw in ((.30,.55,.012),(.66,.62,.010)): c=mix(c,d,s(.004,-.004,np.abs(x-.5-(X0-.5)*(1.25-.6*y))-hw*s(Y0,.8,y))*s(Y0,Y0+.05,y))   # 毛先の細い筋
        if i==3: c=mix(c,'#e08a3c',s(.74,.80,x+.05*np.sin(y*17))*s(.02,.12,y)*s(.99,.80,y)); c=mix(c,'#f7b060',s(.88,.91,x+.03*np.sin(y*23))*s(.05,.15,y)*s(.95,.8,y))
        e=np.minimum(x,1-x)-.04; c=mix(c,'#2a1614',s(.045,.03,e)*s(.08,.3,y)*.9)
        O[:,i*w:(i+1)*w]=c
    Image.fromarray(O.clip(0,255).astype('uint8')).save(path)
def parts(fit=True):
    """fit=設定画の輪郭へ寄せた最後の細かいずれ（fit.py が書く hair_fit.npz）を足す"""
    R=list(A)+[('base',base())]; R=[(n,dict(p)) for n,p in R]; f=os.path.dirname(os.path.abspath(__file__))+'/hair_fit.npz'
    for _,p in R: p.setdefault('vs',np.zeros_like(p['v'])); p.setdefault('vb',np.zeros_like(p['v']))
    if fit and os.path.exists(f):
        z=np.load(f); i=0
        if len(z['d'])==sum(len(p['v']) for _,p in R):
            for _,p in R: k=len(p['v']); p['v']=p['v']+z['d'][i:i+k]; p['vs']=p['vs']+z['s'][i:i+k]; p['vb']=p['vb']+z['b'][i:i+k]; i+=k
        else: print('hair_fit.npz が古い。fit.py を動かし直す')
    return R
def neck(path='/tmp/r2/neck.png',yaw=None):
    """首。あごの下の濃い影と、設定画と同じ形の影を絵で入れる"""
    n=64; a=np.linspace(0,2*np.pi,n+1); z=np.linspace(-70,60,40); H,W=512,1024; A=np.linspace(0,2*np.pi,W)[None]; Z=np.linspace(60,-70,H)[:,None]; X=40*np.sin(A); Y=2-(Z+10)*.12+41*np.cos(A); jaw=np.interp(np.abs(X),[0,4,14,22,33,41,60],[-2,-1,4,8,16,21,40]); fr=np.cos(A)>0; c=np.tile(np.array([250,201,150.]),(H,W,1)); sh=fr&((Z>jaw-46+np.where(X>0,X*.9,0))&(np.abs(X)<38.5)|(Y>7+(48-Z)*.36)&(np.abs(X)>30)); c[np.broadcast_to(sh,(H,W))]=(203,118,88); dk=(np.cos(A)>.62)&(Z>jaw-10); c[np.broadcast_to(dk,(H,W))]=(40,22,22); Image.fromarray(c.astype('uint8')).resize((W,H)).save(path)
    V=np.array([(40*np.sin(t),2-(q+10)*.12+41*np.cos(t),q) for q in z for t in a]); U=np.array([(t/(2*np.pi),(60-q)/130) for q in z for t in a]); i=np.arange(39)[:,None]*(n+1)+np.arange(n)[None]; F=np.concatenate([np.stack([i,i+n+1,i+n+2],-1).reshape(-1,3),np.stack([i,i+n+2,i+1],-1).reshape(-1,3)]); c=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F if (c*(V[F].mean(1)*[1,1,0])).sum()>0 else F[:,::-1]
    return dict(rid=2,**({} if yaw is None else dict(proj=proj(yaw,'neck',(V,V,V)))),v=V,f=F,uv=U,ol=2.6,tex=path,sh=(.93,.88,.86),th=-.2,soft=.05)
_done=set()
def calm(q,v):
    """陰影は、束の丸みと頭全体の丸みを混ぜた向きで付ける（細かい角ばった影を出さない）"""
    from view import normals; n=normals(v,q['f']); g=np.stack([v[:,0]/90**2,v[:,1]/110**2,(v[:,2]-120)/125**2],1); g/=np.linalg.norm(g,axis=1,keepdims=True); return n*.3+g*.7
_art={}
def artmap(v,k='hair'):
    """設定画から切り抜いた絵。hair=髪だけ、over=顔の上にかかる髪（目もとは除く）、neck=首と、首にかかる髪"""
    if (v,k) not in _art:
        import match as M; from scipy.ndimage import distance_transform_edt as E; R=M.aregions(v); a=np.asarray(M.art(v),float); y,x=np.mgrid[0:1080,0:1080]; z=140-(y-540)/3; u=(x-540)/3+(M.V.CHIN-80 if v=='side' else 0); red=(a[...,0]>105)&(a[...,1]<62)&(z<14); h=(R==1)&~red&(z>4)
        I=inkmap(M.art(v))
        w=np.abs(u); e=(R>0)&~h&~red&{'front':(w>np.interp(z,[30,60,76,120],[60,69,70,72]))&(z<115)&(z>36),'side':(u<14)&(z>9)&(z<114),'back':((u>44)&(z<78)|(z<30))&(z>4)}[v]   # 髪のすき間に見える耳と首
        from scipy.ndimage import binary_opening as bo; zone={'front':(w>np.interp(z,[30,60,76,120],[60,69,70,72]))&(w<96)&(z<100)&(z>40),'side':(u<13)&(u>-33)&(z>44)&(z<112)|(u<40)&(u>-26)&(z<50),'back':(u>46)&(z<72)}[v]; m=(E(h)<3.5)&~zone; I[m]=(42,25,23); I[zone]=a[zone]
        if k=='hair': I[e]=a[e]; h0=h; h=h|e; ix=E(~h,return_distances=False,return_indices=True); I=I[tuple(ix)]; h=h0+.6*(e&~h0)
        if k=='over':
            h=h&~{'front':(w<np.interp(z,[-20,8,30,50,74],[45,40,57,54,54]))&(z<76)|(np.abs(w-39)<27)&(z<np.interp(w,[12,20,30,50,66],[84,112,134,134,120]))&(z>74),'side':(u>42)&(z<92)|(u>np.interp(z,[70,92,110,140],[36,50,47,58]))&(u<np.interp(z,[80,110,140],[100,96,80]))&(z<137)|(u>-12)&(z<72),'back':(u>47)&(z<64)&(u<74)}[v]
            e=(R>0)&~red&{'front':(w>np.interp(z,[30,60,76,120],[60,69,70,72]))&(z<115)&(z>36),'side':(u<14)&(z>46)&(z<114),'back':(u>44)&(z<78)&(z>4)}[v]; from scipy.ndimage import label; lb,_=label(h); h&=np.bincount(lb.ravel())[lb]>500; I[~h]=a[~h]; h|=e
        if k=='neck': h=(R>0)&~red&(z>4); I=a; h=h*np.clip((z-5)/9,0,1)
        _art[v,k]=Image.fromarray(np.dstack([I,h*255.]).clip(0,255).astype('uint8'),'RGBA')
    return _art[v,k]
PITCH=[0.]   # 見下ろす・見上げる角度。大きい時は、設定画の絵へ寄せない
def near(yaw,hi=(34,34,36),d=18):
    """設定画と同じ3つの向きに、どれだけ近いか"""
    s=lambda c,hi:(lambda t:t*t*(3-2*t))(np.clip((hi-abs((yaw-c+180)%360-180))/d,0,1)*np.clip((24-abs(PITCH[0]))/12,0,1)); return s(0,hi[0]),s(-90,hi[1]),s(180+BY,hi[2])
def proj(yaw,k,P3,**o):
    t=near(yaw,(13,13,13),9); return dict(img=[artmap(x,k) for x in ('front','side','back')],w=near(yaw) if k=='hair' else t,tight=max(t),h=360,uv=[artuv(p,x) for p,x in zip(P3,('front','side','back'))],**o)
def artuv(p,v):
    """絵の上の位置と、その面が絵の向きにどれだけ正対しているか"""
    import match as M; c=M.cam(v); a=np.radians({'front':0,'side':-90,'back':180+BY}[v]); q=p-np.array(c['cx'],float); g=(p-[0,0,120])/np.array([90.,110.,125.])**2; g/=np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-9); return np.stack([(q@[np.cos(a),-np.sin(a),0])*3/1080+.5,q[:,2]*3/1080+.5,g@[np.sin(a),np.cos(a),0]],1)
def scene(tex,yaw=0):
    ws,wb=seen(yaw); R=parts(); f=tex[:-4]+'_shell.png'; k=max(near(yaw)); S=[]
    if tex not in _done: shell(f,R[-1][1]); _done.add(tex)
    for n,q in R:
        v=q['v']+ws*q['vs']+wb*q['vb']; S.append(dict(q,tex=f if n=='base' else tex,v=v,n=calm(q,v),proj=proj(yaw,'hair',(q['v'],q['v']+q['vs'],q['v']+q['vb']),wide=1.,cut=1.),back=12*max(k,*near(yaw,(34,34,85),30)),sh=(.73,.65,.67),th=.05,soft=.03,ink=(.12,.06,.055),order=0,rid=1))
    return S
if __name__=='__main__':
    import view as V,face,sys; o='/tmp/r2/ren56'; texture('/tmp/r2/hair.png'); P=face.shape(); face.paint(P,face.CFG,o); S=V.Scene(face.scene(P,o)+[neck()]+scene('/tmp/r2/hair.png')); B=(('front',(0,140,330)),('side',(-60,140,330)),('back',(0,140,330))); V.compare(S,'/tmp/r2/hcmp.jpg',B)
    W=Image.new('RGB',(1600,800)); [W.paste(S.shot(y,p,(0,0,140),340,(400,400)),((i%4)*400,(i//4)*400)) for i,(y,p) in enumerate(((30,0),(60,0),(-45,0),(120,0),(150,0),(-135,10),(15,35),(20,-20)))]; W.save('/tmp/r2/hturn.jpg',quality=90); print(sum(len(q['f']) for _,q in parts()))
