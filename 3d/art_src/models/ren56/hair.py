# 髪：頭の楕円に沿って流れ、毛先で離れて跳ねる「房」を、資料の毛先の位置に合わせて並べる
import numpy as np
from core import *
C=np.array([0,-8,140.]); E=np.array([94,111,107.])        # 髪の土台の楕円
WH=np.array([26,24,238.])                                # つむじ
def rad(d,k=1.0): return k/np.sqrt(((d/E)**2).sum(-1))
def unit(a): return a/np.linalg.norm(a,axis=-1,keepdims=True)
def slerp(a,b,t):
    o=np.arccos(np.clip(a@b,-1,1)); 
    return (np.sin((1-t)*o)[:,None]*a+np.sin(t*o)[:,None]*b)/max(np.sin(o),1e-6)
def lock(T,w=20,lift=1.0,up=0.0,root=None,th=0.40,leave=0.6,sway=0.0,n=18,name='lock',start=0.0,mat='hair',out=1.0,tip=None,fl=False,line=None):
    """T=毛先, w=最大幅, lift=表面からの高さ倍率, up=毛先の向き(+上へ跳ねる/-下へ垂れる), start=つむじから何割の所に根元を置くか"""
    if fl: n=26
    T=np.array(T,float); r0=unit((WH if root is None else np.array(root,float))-C); dT=unit(T-C)
    if start>0: r0=slerp(r0,dT,np.array([start]))[0]
    t=np.linspace(0,1,24); P=slerp(r0,dT,t*leave); rs=rad(P,lift*(0.95+0.07*np.sin(np.pi*0.5*np.clip(t*2,0,1))))
    S=C+P*rs[:,None]; A=S[-1]; tg=unit(S[-1]-S[-2]); L=np.linalg.norm(T-A)
    o=unit(np.array([T[0]-C[0],T[1]-C[1],0])+1e-6)*out; de=unit(o*(0.25+0.75*min(1,abs(up)))+np.array([0,0,up]) if up>0 else tg*0.6+np.array([0,0,-0.8]))
    pr=np.clip((np.linalg.norm(T-C)/rad(dT,lift)-1.02)/0.16,0,1); de=unit(de*pr+tg*(1-pr)*1.0)   # 頭に沿ったまま終わる房は、毛先を曲げない
    if tip is not None: de=unit(np.array(tip,float))
    q=np.linspace(0,1,24)[1:,None]; B1=A+tg*L*(0.42 if fl else 0.5); B2=T-de*L*(0.55 if fl else 0.42)
    Bz=(1-q)**3*A+3*(1-q)**2*q*B1+3*(1-q)*q*q*B2+q**3*T
    path=np.concatenate([S,Bz]) if line is None else np.asarray(line,float)   # line=通り道を直接指定
    ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]; ln/=ln[-1]
    t=np.concatenate([np.linspace(0,0.5,9),np.linspace(0.5,1,n-8)[1:]]) if fl else np.concatenate([np.linspace(0,0.86,n-4),[0.92,0.96,0.985,1.0]]); path=np.stack([np.interp(t,ln,path[:,k]) for k in range(3)],1)
    upv=unit((path-C)/E**2); tan=unit(np.gradient(path,axis=0)); s=unit(np.cross(tan,upv))
    path=path+s*(sway*np.sin(np.pi*t)*t**0.6)[:,None]
    tan=unit(np.gradient(path,axis=0)); s=unit(np.cross(tan,upv))
    if fl:   # 頭から離れて外を向く毛先でも面がねじれないよう、横方向を根元から順に運ぶ
        for i in range(8,len(s)): s[i]=unit(s[i-1]-tan[i]*(s[i-1]@tan[i]))
    up=np.cross(s,tan)
    # 幅：根元から太く、中ほどで最大、毛先へ弓なりに細る
    wd=w*0.5*(0.55+0.45*np.sin(np.pi*np.clip(t*1.15,0,1)))*np.where(t<0.45,1,np.clip((1-t)/0.55,0,1)**0.62)*1.28
    if fl: wd=w*0.5*np.interp(t,[0,0.2,0.45,0.6,0.75,0.88,1],[0.3,0.62,1,0.95,0.62,0.28,0])   # 跳ね用：先の手前で一番太い三日月
    # 断面：上は山形で丸く、下は平ら（7点）
    a=np.array([(-1,0),(-0.62,0.62),(0,0.95),(0.62,0.62),(1,0),(0.45,-0.3),(-0.45,-0.3)])
    m=len(a); V=[]; F=[]
    thk=np.interp(t,[0,0.35,0.6,1],[th*0.5,th*0.7,th,th]) if fl else np.full(n,th)
    for i in range(n-1):
        for q in a: V.append(path[i]+s[i]*q[0]*wd[i]+up[i]*q[1]*wd[i]*thk[i])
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
            pmax=np.interp(fr,[-1,-0.3,0.25,0.7,1],[2.45,2.2,1.56,1.33,1.24])
            p=ph*pmax; d=np.array([np.sin(p)*np.sin(a),np.sin(p)*np.cos(a),np.cos(p)])
            V.append(C+d*rad(d,0.995)*(1-0.14*max(0,ph-0.75)*4*(fr<0)))
    for i in range(m):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n; F.append((a,a+n,b+n,b))
    V=np.array(V); nn=normals(V,F)
    if ((V-C)*nn).sum()<0: F=[q[::-1] for q in F]
    return Part('haircap',V,F,'hairdark',None,None,0.0)
W0=np.array([28,46,229.])   # つむじ（正面図 px230・横図 px902）
def _on(x,y,z,l):
    d=np.array([x,y,z],float)-C; return C+d*rad(unit(d),1)/np.linalg.norm(d)*l
def fr(x,z,l=1.05): u=1-(x/E[0])**2-((z-C[2])/E[2])**2; return _on(x,C[1]+E[1]*np.sqrt(max(u,.02)),z,l)      # 正面図で (x,z) に見える、髪の表面の点
def bk(x,z,l=1.05): u=1-(x/E[0])**2-((z-C[2])/E[2])**2; return _on(x,C[1]-E[1]*np.sqrt(max(u,.02)),z,l)
def sd(s,y,z,l=1.05): u=1-((y-C[1])/E[1])**2-((z-C[2])/E[2])**2; return _on(s*E[0]*np.sqrt(max(u,.02)),y,z,l)  # 横図で (y,z) に見える点
def curl(w,pts,th=.5,mat='hair',n=22,wide=.55,root=.35):
    """大きな房。道 pts に沿う三日月形の帯で、途中が一番太く、先は針のように細る"""
    q=np.array(pts,float); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1)**.7)]; from scipy.interpolate import CubicSpline
    p=CubicSpline(k,q,bc_type='natural')(np.linspace(0,k[-1],200)); ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; ln/=ln[-1]; t=np.linspace(0,1,n); p=np.stack([np.interp(t,ln,p[:,i]) for i in range(3)],1)
    wd=w/2*np.where(t<wide,root+(1-root)*np.sin(t/wide*np.pi/2),1-np.clip((t-wide)/(1-wide),0,1)**1.8); tan=unit(np.gradient(p,axis=0)); u=unit((p[0]-C)/E**2); S_=[];U_=[]
    for i in range(n): g=unit((p[i]-C)/E**2); u=unit(u*.55+g*.45*(t[i]<.75)+1e-9); u=unit(u-tan[i]*(u@tan[i])); S_.append(np.cross(tan[i],u)); U_.append(u)
    S_,U_=np.array(S_),np.array(U_); c5=[(-1,-.05),(-.62,.6),(0,.92),(.62,.6),(1,-.05),(0,-.45)]; m=6
    V=np.array([p[i]+S_[i]*a*wd[i]+U_[i]*h*wd[i]*th for i in range(n) for a,h in c5]); F=[(i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j) for i in range(n-1) for j in range(m)]
    if (normals(V,F)*(V-np.repeat(p,m,0))).sum()<0: F=[f[::-1] for f in F]
    N=unit(normals(V,F)*.6+np.repeat(U_,m,0)*.55); P=Part('lock',V,F,mat,skyuv(V),N,1.15); P.olw=np.repeat(np.clip(wd/5,.12,1),m); P.path,P.side,P.up,P.wd,P.th,P.w=p,S_,U_,wd,th,w; return P
def blade(w,pts,th=.34,mat='hair',under='hairsh',n=24,wide=.5,root=.5,ink=(.28,.62),mass=1.0,k_=.75,ku=.0,horn=.0,gf=None,kd=(0,0,1.),tp=1.6,dn_=1.0):
    """設定画の髪の描き方に合わせた房。根元は髪全体の面に溶けて線も段差も出ず、毛先だけが離れて線と裏の影色を持つ。[表, 裏] を返す"""
    from scipy.interpolate import CubicSpline
    q=np.array(pts,float); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1)**.7)]; p=CubicSpline(k,q,bc_type='natural')(np.linspace(0,k[-1],200))
    ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; ln/=ln[-1]; t=np.linspace(0,1,n)**dn_; p=np.stack([np.interp(t,ln,p[:,i]) for i in range(3)],1); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1))
    wd=w/2*np.where(t<wide,root+(1-root)*np.sin(t/wide*np.pi/2),1-np.clip((t-wide)/(1-wide),0,1)**tp); tan=unit(np.gradient(p,axis=0)); gf=gf or (lambda v:unit((v-C)/E**2)); g=gf(p); u=g[0]; S_=[];U_=[]   # gf=外向きを返す関数（結んだ髪は自分の芯から外を向く）
    for i in range(n): u=unit(u*.55+g[i]*.45*(t[i]<k_)+1e-9); u=unit(u-tan[i]*(u@tan[i])); v=u+np.array(kd)*3*ku*ss(.4,.85,t[i]); v=unit(v-tan[i]*(v@tan[i])); S_.append(np.cross(tan[i],v)); U_.append(v)   # ku=毛先の表を上へ向ける量
    S_,U_=np.array(S_),np.array(U_); m=5; tk=th*(.25+.75*ss(.1,.6,t))*(1+horn*ss(.45,.85,t)); up=[(-1,0),(-.6,.6),(0,.9),(.6,.6),(1,0)]; dn=[(1,0),(.5,-.38),(0,-.5),(-.5,-.38),(-1,0)]; out=[]; own=ss(.35,.85,t)*mass+(1-mass); ol=ss(ink[0],ink[1],t)*np.clip(wd/5,.12,1)
    for c5,mt in ((up,mat),(dn,under or mat)):
        V=np.array([p[i]+S_[i]*a*wd[i]+U_[i]*h*wd[i]*tk[i] for i in range(n) for a,h in c5]); F=[(i*m+j,i*m+j+1,(i+1)*m+j+1,(i+1)*m+j) for i in range(n-1) for j in range(m-1)]; sg=1 if c5 is up else -1
        if (normals(V,F)*np.repeat(U_,m,0)).sum()*sg<0: F=[f[::-1] for f in F]
        gg=gf(V); o=np.repeat(own,m)[:,None]; N=unit(gg*(1-o)+(normals(V,F)*.55+np.repeat(U_,m,0)*.5*sg)*o); P=Part('lock',V,F,mt,skyuv(V),N,1.15); P.olw=np.repeat(ol,m); P.path,P.side,P.up,P.wd,P.th,P.w=p,S_,U_,wd,th,w; P.under=c5 is dn; P.gf=gf; out.append(P)
    return out
def wisps(q,w,k=3,seed=0,mat='hair',under='hairsh',gf=None,size=(.17,.27),fan=.5,ext=(-.08,.10),t0=(.12,.42),lift=1.6,ink=(.25,.6),n=20):
    """大きな房 q（blade の表）の面に沿って、細い毛束を k 本のせる。根元は房に溶け、毛先だけが少し広がって離れる"""
    rg=np.random.default_rng(seed); p,S_,U_,wd=q.path,q.side,q.up,q.wd; m=len(p); T=np.linspace(0,1,m); out=[]; end=unit(p[-1]-p[-3]); L=np.linalg.norm(np.diff(p,axis=0),axis=1).sum(); at_=np.linspace(-.72,.72,k)+rg.uniform(-.14,.14,k)
    lay=lambda a:np.interp(abs(a),[0,.6,1],[.9,.6,.0])   # 房の断面の高さ
    for a in at_:
        s0=rg.uniform(*t0); e=1+rg.uniform(*ext); P=[]
        for t in np.linspace(s0,e,7):
            c=min(t,1.); f=lambda A:np.array([np.interp(c,T,A[:,i]) for i in range(3)]); r=np.interp(c,T,wd); g=np.clip((t-.55)/.45,0,1.2)**1.6; o=np.sign(a)*fan*w/2*g*abs(a); sm=np.clip((t-s0)/.25,0,1)
            tk=q.th*(.25+.75*np.clip((c-.1)/.5,0,1)); P.append(f(p)+f(S_)*(a*r+o)+f(U_)*(lay(a)*r*tk+lift*(sm-.35)+g*w*.05)+end*L*max(t-1,0))
        out+=blade(w*rg.uniform(*size),P,th=.5,mat=mat,under=under,n=n,wide=.45,root=.25,ink=ink,mass=.45,k_=.75,gf=gf,tp=1.5)[:1]   # 裏面は作らない。薄い毛束に輪郭線の裏面を付けると、黒い点々がにじむ
    return out
def finer(L,wmin=24,mats=('hair',),k=(2,3),big=40,**o):
    """できあがった房の一覧のうち、太いものの上に細い毛束を足す（人物ごとの build の最後、lockuv の前に呼ぶ）"""
    add=[]
    for i,q in enumerate(L):
        if not hasattr(q,'path') or not hasattr(q,'gf') or q.under or q.mat not in mats or q.w<wmin: continue
        for r in wisps(q,q.w,k[1] if q.w>=big else k[0],i,q.mat,None,q.gf,**o):
            r.name=q.name
            if hasattr(q,'grp'): r.grp=q.grp
            add.append(r)
    L.extend(add)
def gl(T,w,l=1.06,O=(0,80,204),bend=0.,hook=12,curl=(.96,.985),t3=(0,.24,.5,.74),lead=.30,**k):
    """頭の面に沿って、根元 O から毛先 T まで一続きに流れる太い房。先だけが面を離れ、鎌のように反る。[表, 裏]"""
    T=np.array(T,float); O=np.array(O,float); dn=lambda v:unit((v-C)/E); d0,d1=dn(O),dn(T); om=np.arccos(np.clip(d0@d1,-1,1)); sd=unit(np.cross(d0,d1)); P=[]
    for t in t3: d=(np.sin((1-t)*om)*d0+np.sin(t*om)*d1)/np.sin(om)+sd*bend*np.sin(np.pi*t); P.append(C+E*unit(d)*np.interp(t,[0,lead,1],[.95,l,l+.03]))
    a=P[-1]*.46+T*.54; a[2]-=hook*1.25; a[0]*=curl[0]; b=P[-1]*.14+T*.86; b[2]-=hook*.95; b[0]*=curl[1]
    return blade(w,P+[a,b,T],**{**dict(ink=(.0,.14),mass=.6,wide=.5,root=.5,tp=1.4,th=.4,n=22,ku=.5,horn=.6),**k})
def lockuv(h,mats=('hair',),seed=2,cap=('cap',)):
    """房ごとに locktex の絵を割り当てる。陰の側は下を向いた側。下地(cap)は溝の色になる"""
    rv=np.random.default_rng(seed)
    for p in h:
        if hasattr(p,'path') and p.mat in mats and not getattr(p,'under',False):
            n=len(p.wd); u=np.array([.01,.2,.5,.8,.99]); m=n//2
            if p.side[m][2]>0: u=1-u
            p.uv=np.stack([np.tile((u+rv.integers(4))/4,n),1-np.repeat(np.linspace(.035,.99,n),5)],1)
        elif p.name in cap: p.uv=np.full((len(p.v),2),(.125,.985))
def locktex(path,base,shade,deep,lit,top,gap,size=(2048,1024),hl=(.16,.66)):
    """房の絵を4種類。横=房の幅（左が陰の側）、縦=根元（上）から毛先。base 地, shade 陰, deep 陰の縁と毛筋, lit 光の筋, top 光の芯, gap 根元と境目の溝"""
    from PIL import Image,ImageDraw
    W_,H_=size; im=Image.new('RGB',size,base); d=ImageDraw.Draw(im); w=W_//4; t=np.linspace(0,1,60)
    for k in range(4):
        X=lambda u,v:[(k*w+np.clip(a,0,1)*w,b*H_) for a,b in zip(u,v)]
        def band(c,a,b,v0,v1,ph,fill): q=np.sin(np.pi*t)**.8; m=c+.03*np.sin(t*5+ph); v=v0+(v1-v0)*t; d.polygon(X(m-b*q,v)+X((m+a*q)[::-1],v[::-1]),fill=fill)
        e=.23+.07*np.sin(t*4.5+k*1.7); d.polygon([(k*w,0)]+X(e,t)+[(k*w,H_)],fill=shade); d.polygon([(k*w,H_*.2)]+X(e*.42*np.sin(np.pi*np.clip(t*1.1,0,1))**.6,.2+.8*t)+[(k*w,H_)],fill=deep)
        band(.62,.055,.055,*hl,k,lit); band(.64,.026,.03,hl[0]+.08,hl[1]-.22,k,top); band(.80,.008,.008,.2,.9,k+.9,deep)
        d.rectangle([k*w,0,(k+1)*w,H_*.028],fill=gap)
        for u0,u1 in ((0,.045),(.955,1)): d.rectangle([(k+u0)*w,0,(k+u1)*w,H_],fill=deep)
    im.save(path)
def softtex(path,base,shade,deep,lit,top,gap,size=(2048,1024),seed=5,tipd=0.):   # tipd=毛先へ向かって影色に沈める量
    """房の絵を4種類（なめらかな陰）。横=房の幅（左が陰の側）、縦=根元（上）から毛先。段の境目を少しぼかし、面の中でもゆるく明るさを変える"""
    from PIL import Image
    c=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float); W_,H_=size; w=W_//4; u,v=np.meshgrid((np.arange(w)+.5)/w,(np.arange(H_)+.5)/H_); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1)); rg=np.random.default_rng(seed); out=[]
    mix=lambda A,B,k:A+(B-A)*k[...,None]
    for k in range(4):
        e=.30+.05*np.sin(v*4.2+k*1.7); im=mix(c(shade)[None,None],c(base)[None,None],ss(e-.05,e+.05,u)); im=mix(im,c(deep)[None,None],.75*ss(e*.62,.0,u)*ss(.05,.35,v)); im=mix(im,c(lit)[None,None],.75*ss(.42,.72,u)*ss(1.02,.80,u)*ss(.04,.2,v)*ss(.92,.45,v))
        m=.62+.03*np.sin(v*5+k); q=np.sin(np.pi*np.clip((v-.16)/.36,0,1))**.7; im=mix(im,c(top)[None,None],.9*ss(.075*q+1e-6,.045*q,np.abs(u-m))*(q>.02))
        for x0,wd,a in ((.47,.010,.5),(.83,.012,.55),(.72,.006,.35)): x=x0+rg.uniform(-.03,.03)+.03*np.sin(v*4+k+x0*9); im=mix(im,c(deep)[None,None],a*ss(wd,wd*.3,np.abs(u-x))*ss(.1,.3,v)*ss(.97,.75,v))   # 毛筋
        im=mix(im,c(shade)[None,None],tipd*ss(.52,.92,v)); im=mix(im,c(gap)[None,None],ss(.10,.0,v)*.9); im=mix(im,c(deep)[None,None],np.maximum(ss(.03,.012,u),ss(.975,.99,u))); out.append(im)
    Image.fromarray(np.clip(np.concatenate(out,1),0,255).astype('uint8')).save(path)
def cleantex(path,base,shade,line,lit,top,tip,size=(2048,1024),seed=7,tipd=.75,vary=(1,1,1,1)):   # vary=4種類の房の明るさの差
    """房の絵を4種類。広い平らな面に、ごく薄い濃淡、細い毛筋を数本、ぎざぎざの照りをひとつ。毛先へ向かって tip の色に深まる"""
    from PIL import Image; from scipy.ndimage import gaussian_filter1d as g1
    c=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float); W_,H_=size; w=W_//4; u,v=np.meshgrid((np.arange(w)+.5)/w,(np.arange(H_)+.5)/H_); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1)); rg=np.random.default_rng(seed); out=[]; mix=lambda A,B,k:A+(B-A)*k[...,None]
    for k in range(4):
        im=np.broadcast_to(c(base),(H_,w,3)); im=mix(im,c(shade),.55*ss(.42,.0,u+.05*np.sin(v*5+k))); im=mix(im,c(lit),.40*ss(.40,.72,u)*ss(1.0,.80,u)*ss(.9,.3,v)); im=mix(im,c(tip),tipd*ss(.45,1.,v)); im=mix(im,c(shade),.55*ss(.12,.0,v))
        q=np.zeros(w)   # 照り：毛の束ごとに長さの違う縦の光
        for x0 in rg.uniform(.16,.94,9): q=np.maximum(q,rg.uniform(.35,1)*np.clip(1-np.abs(np.arange(w)/w-x0)/rg.uniform(.025,.06),0,1))
        q=g1(q,2.); m=.30+.03*np.sin(np.arange(w)/w*3+k); d=np.abs(v-m[None])/(.02+.13*q[None]); im=mix(im,c(top),.85*ss(1.05,.75,d)*ss(.12,.3,q)[None])
        for x0,wd,a,v0,v1 in ((.24,.007,.6,.10,.96),(.50,.006,.45,.35,.99),(.66,.005,.5,.02,.55),(.82,.006,.5,.2,.9)): x=x0+rg.uniform(-.04,.04)+.02*np.sin(v*4+k+x0*9); im=mix(im,c(line),a*ss(wd,wd*.35,np.abs(u-x))*ss(v0,v0+.15,v)*ss(v1,v1-.2,v))
        im=mix(im,c(line),.6*np.maximum(ss(.02,.006,u),ss(.982,.994,u))); out.append(im*vary[k])
    Image.fromarray(np.clip(np.concatenate(out,1),0,255).astype('uint8')).save(path)
def at(a,z,l=1.0):   # 頭の楕円の上の点。a=真後ろ0度・横90度・正面180度、z=高さ
    r=np.radians(a); q=np.sqrt(max(.1,1-((z-C[2])/E[2])**2)); return C+np.array([E[0]*q*np.sin(r)*l,-E[1]*q*np.cos(r)*l,z-C[2]])
FRONT=([60,130,175,215],[66,84,112,165])   # 房の根元を置いてよい一番前の角度（高さごと）。耳と顔にかからないようにする
def flow(rj,z,rx,ry,az,w,mat='hair',hook=17,dz=(62,40,12),da=(92,54,24),jz=8,ja=8,lift=1.06,out=26,sides=(1,-1),top=86,fall=1.0,**k):   # fall=真後ろの房ほど横へ流さず下へ垂らす度合い
    """額の生え際から頭に沿って後ろへ流れ、毛先だけが外へ跳ねる房を、高さ z に並べる。rx,ry=毛先の張り出し（横、後ろ）"""
    R=[]
    for s in sides:
        for a in az:
            a=a+rj.uniform(-ja,ja); r=np.radians(a); zz=z+rj.uniform(-jz,jz); kr=1+rj.uniform(-.05,.04); o=np.array([np.sin(r),-np.cos(r),0]); T=np.array([0,-18,zz])+o*[rx*kr,(ry-18)*kr,0]; tb=np.array([np.cos(r),np.sin(r),0])
            c=fall*np.clip(np.cos(r),0,1)**1.3; T-=o*14*c; P=[at(min(a+d*(1-.72*c),np.interp(zz+h,*FRONT)),min(zz+h*(1+.9*c)+14*c,C[2]+top),l) for d,h,l in zip(da,dz,(1.0,1.03,lift))]+[T-o*(out-14*c)+tb*20*(1-.8*c)-np.array([0,0,hook-44*c]),T]
            for p in P: p[0]*=s
            R+=blade(w*rj.uniform(.9,1.12),P,mat=mat,**{**dict(ku=.8*(1-.85*c),horn=1.2*(1-.8*c),wide=.42),**k})
    return R
def puff(L,k,c=C):   # 髪の量を設定画に合わせる：横と後ろの房を頭の中心から外へ広げる。前髪と生え際は動かさない
    for p in L:
        if p.name in ('haircap','cap','capd','nape'): continue
        f=lambda v:c+(v-c)*(1+(k-1)*np.clip((62-v[:,1:2])/50,0,1)*np.clip((v[:,2:3]-10)/60,0,1)*np.array([1,1,.8]))
        p.v=f(p.v)
        if hasattr(p,'path'): p.path=f(p.path)
def build():
    c0=cap(); c0.mat='hair'; c0.uv=skyuv(c0.v); c0.n=unit((c0.v-C)/E**2); L=[c0,nape()]; W=W0
    def A(w,*pts,**k): m_=k.get('mat','hair'); L.extend(blade(w*1.12,pts,**{**dict(under='hairdark',ink=(.08,.4),mass=.8,th=.4,wide=.55),**k}))
    G=dict(mat='hairgold')
    rj=np.random.default_rng(3); fl=lambda *a,**k: L.extend(flow(rj,*a,**{**dict(under='hairdark'),**k})); low=dict(dz=(96,62,30),da=(8,5,2),ku=.0,horn=.4,wide=.6,under=None,fall=0)
    # ---- 襟足（暗い下段）→ 後ろと横の、段ごとに跳ねる房（毛先の位置は設定画02の正面・横面のシルエット）
    for rx,ry,z,az,w in ((54,86,6,(6,28,50,72),30),(84,102,36,(14,36,58,80),34)):
        for s_ in (1,-1):
            for a in az:
                a+=rj.uniform(-5,5); r=np.radians(a); zz=z+rj.uniform(-7,7); o=lambda k,h:np.array([s_*np.sin(r)*rx*k,-14-np.cos(r)*(ry-14)*k,zz+h]); A(w,o(.62,74),o(.84,40),o(.94,14),o(1.03,-3 if a>45 else -8),under=None,mass=.95,th=.4,wide=.35,tp=1.1,ku=.2)
    def row(z,rx,ry,l,az,w,sides=(1,-1),O=None,**k):   # つむじから毛先まで一続きの房を、下の段から順に重ねる
        for s_ in sides:
            for n_,a in enumerate(az):
                r=np.radians(a+rj.uniform(-4,4)); c=max(0,np.cos(r))**1.5; m_=np.exp(-((a-62)/22)**2); zz=z+rj.uniform(-8,8)-16*c-38*m_; q=(1-.15*c)*(1-.17*m_); T=(s_*np.sin(r)*rx*q,-14-np.cos(r)*(ry-14)*q,zz);   # 真後ろと斜め後ろ(m_)の房は跳ねず、とがった先を下へ向ける。斜め後ろで外へ跳ねると、先を正面から見る形になり丸い塊に見える
                g_=s_>0 and a>=54 and z>=96; T=(T[0]*(.84 if g_ else 1),T[1],T[2]); lg=l-(.10 if g_ else 0)   # 金の房の下になる側は、突き抜けないよう低く
                o=O or (W0[0]*.5+s_*np.sin(r)*16,-6-np.cos(r)*18,242)
                L.extend(gl(T,w*rj.uniform(.93,1.08),lg+(.022 if n_%2 else 0),O=o,bend=s_*(.34 if n_%2 else -.16),hook=(13*(1-c)-3*c)*(1-m_)-26*m_,**{**dict(under='hairdark',mat='hair',kd=(0,-.5,.85),ku=.5*(1-c)*(1-m_),wide=.36,tp=1.15,t3=(.12,.32,.55,.76)),**k}))
    row(58,108,122,1.015,(40,58,78),72,mass=.9,th=.27); row(98,136,156,1.052,(50,74),76,mass=.9,th=.27); row(142,156,176,1.098,(48,68,88),76,mass=.9,th=.27); row(188,148,168,1.145,(46,64,84),84,mass=.9,th=.27); row(228,124,134,1.13,(56,78),52)
    # 後ろ：設定画(heads_v5/ren/d.png を480画素に縮めた図)の房をなぞる。つむじから放射に下り、外の房ほど先が外へ跳ね、下の段ほど中央へ集まる
    def rs(px,py,l):
        x,z=px*.81,250-(py-88)*.81; zz=max(z,96.); lo,hi=0.,260.
        for _ in range(30):
            y=(lo+hi)/2; q=np.array([x*.96,-y,zz],float)-C; lo,hi=(y,hi) if np.linalg.norm(q)<rad(unit(q),l) else (lo,y)
        return np.array([x,-lo+max(0,96-z)*.36,z])
    def tr(P_,w,l,out=0.,**k):
        for n_,s_ in enumerate((1,-1)):
            if abs(P_[-1][0])<4 and n_: continue
            g=[rs(s_*a+(5 if n_ else 0)*c,b+(6 if n_ else 0)*(c==len(P_)-1),(l-.09,l-.01,l+.01,l+.0,l)[min(c,4)]) for c,(a,b) in enumerate(P_)]; g[-1]=g[-1]+np.array([s_*out*.5,-out,0]); A(w*(1 if s_>0 else .93),*g,**{**dict(th=.36,wide=.46,tp=1.35,root=.35,n=26,ku=.0,horn=.3,mass=.9),**k})
    # (中央からの距離, 先の高さ, 外へ起きる量, 太さ)。左右で少しずつ変え、板に見えないよう先を面から起こす
    for d,y,o,w in ((90,356,14,38),(64,384,12,34),(38,372,16,38),(16,406,10,34),(0,388,14,30)): tr([(d*.70,215),(d*1.05+2,270),(d*1.12+2,y-34),(d,y)],w,.99,o,th=.5)
    for d,y,o,w in ((106,282,24,52),(80,322,20,46),(52,300,26,54),(24,340,20,50),(0,312,24,40)): tr([(d*.30,120),(d*.82,175),(d*1.08,y-52),(d*.98,y)],w,1.045,o,th=.5)
    for d,y,o,w in ((104,206,28,56),(76,246,26,54),(44,222,30,58),(14,256,26,54)): tr([(d*.10+2,96),(d*.55,122),(d*1.0,y-54),(d*1.03,y)],w,1.10,o,th=.5)
    A(32,W+[-4,-4,4],(-22,16,254),(-70,-30,242),(-97,-52,248),(-104,-62,266),(-90,-68,281),wide=.42)
    # ---- 本人の左の金メッシュ
    # 設定画の真横から読んだ道（y=前後、z=高さ、最後の数=面からの浮き）。つむじから後ろへ流れ、先が三日月に反って離れる。上の房ほど手前
    for w,q in ((24,((-6,176,1.10),(-32,150,1.17),(-30,122,1.24),(120,2,96))),(30,((42,196,1.10),(36,164,1.17),(8,142,1.24),(144,-30,148))),(38,((38,214,1.12),(18,190,1.20),(-22,176,1.27),(150,-66,192))),(38,((24,232,1.14),(-6,216,1.23),(-46,198,1.31),(134,-84,226))),(30,((12,243,1.16),(-26,238,1.26),(-64,226,1.34),(104,-92,268)))):
        A(w,*([W+[2,-2,-6]] if q[0][1]>190 else []),*[sd(1,*v) if v[2]<2 else v for v in q],wide=.5,th=.34,tp=1.5,ku=.3,mass=.9,ink=(.0,.2),kd=(0,-.3,.9),**{**G,'under':'hairgold'})
    A(34,W+[4,-6,4],(54,24,252),(84,6,226),(104,-20,206))
    A(20,W+[-4,-6,8],(-8,20,254),(-44,4,252),(-78,-8,238),th=.4)
    # ---- 前髪。眉間に落ちる二股の束、その両脇に額の三角、目の外側に長い束
    A(22,W+[-4,8,0],fr(-20,182),fr(-44,144,1.04),(-52,97,124),(-54,94,107)); A(20,W+[0,10,-2],fr(-2,176),fr(-20,140,1.05),(-26,110,120),(-22,106,104))
    A(18,W+[-5,8,0],fr(-20,180),fr(-38,142,1.03),(-38,108,122),(-34,106,108))
    A(25,W+[2,10,-4],fr(14,180,1.07),fr(-2,134,1.08),(-5,114,106),(-17,108,87),wide=.6); A(23,W+[4,10,-4],fr(22,180,1.06),fr(10,134,1.06),(7,114,107),(14,109,90),wide=.6)
    A(20,W+[6,8,-6],fr(46,178),fr(54,140,1.03),(56,94,122),(56,92,108))
    A(32,W+[-8,4,-2],fr(-50,180),sd(-1,62,138,1.05),(-81,54,104),(-72,51,70),wide=.6); A(30,W+[-8,2,-2],sd(-1,50,184),sd(-1,44,136,1.06),(-92,32,100),(-85,27,67),wide=.6); A(28,sd(-1,40,190),sd(-1,22,140,1.05),(-98,10,108),(-93,4,76),wide=.6)
    A(30,W+[8,4,-2],fr(56,180),sd(1,60,138,1.05),(81,54,104),(73,51,71),wide=.6); A(30,W+[8,2,-2],sd(1,50,184),sd(1,44,136,1.06),(92,30,100),(85,26,69),wide=.6); A(28,sd(1,38,190),sd(1,20,140,1.05),(98,8,106),(94,2,78),wide=.6)
    # 前を横切って右へ流れる大きな三日月
    A(38,W+[-4,6,2],fr(-18,218,1.1),fr(-62,184,1.16),(-92,62,178),(-110,36,192),th=.5,wide=.6); A(32,W+[0,8,0],fr(18,196,1.1),fr(-8,162,1.13),(-36,120,150),(-54,112,158),th=.45,wide=.6); A(28,sd(-1,56,200,1.1),sd(-1,30,152,1.12),(-103,-4,134),(-104,-34,146),th=.45,wide=.6)
    # ---- あほ毛
    A(17,W+[0,0,-4],(40,42,254),(36,38,286),(-6,30,305),(-46,24,292),(-56,20,264),th=.9,wide=.3,root=.8); L[-1].name='ahoge'
    A(6,W+[3,4,-2],(45,45,256),(39,42,288),(6,34,308),(-14,30,306),th=.9,wide=.35,root=.7,**G)
    S=[]; rg=np.random.default_rng(5)
    for i,p in enumerate(L[2:]):   # 房どうしの面が重なってちらつかないよう、高さをずらす
        k=(.045+.004*(i%3)) if p.mat=='hairgold' else .012*(i%3); p.v=C+(p.v-C)*(1+k); p.path=C+(p.path-C)*(1+k)
    puff(L,1.13)
    lockuv(L,('hair','hairgold'))
    import faceshade as FS
    FS.bake(L,path='/tmp/face.png',tint=(.95,.77,.72),dz=-7.,soft=7,fade=(56,78))
    return L+S
def tex(path):
    cleantex(path,'#4a3d44','#2a2029','#130d13','#6d5b61','#a08582','#2c212a',tipd=.5,vary=(1.,1.12,.92,1.06)); locktex(path.replace('.png','g.png'),'#f3ad4c','#dc8c36','#a8622a','#ffcf80','#ffe6b0','#b8742e',hl=(.12,.55))
