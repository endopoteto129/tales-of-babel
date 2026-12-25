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
            pmax=np.interp(fr,[-1,-0.3,0.25,0.7,1],[2.45,2.2,1.5,1.25,1.2])
            p=ph*pmax; d=np.array([np.sin(p)*np.sin(a),np.sin(p)*np.cos(a),np.cos(p)])
            V.append(C+d*rad(d,0.97)*(1-0.14*max(0,ph-0.75)*4*(fr<0)))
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
def blade(w,pts,th=.34,mat='hair',under='hairsh',n=24,wide=.5,root=.5,ink=(.28,.62),mass=1.0,k_=.75,ku=.0,horn=.0,gf=None):
    """設定画の髪の描き方に合わせた房。根元は髪全体の面に溶けて線も段差も出ず、毛先だけが離れて線と裏の影色を持つ。[表, 裏] を返す"""
    from scipy.interpolate import CubicSpline
    q=np.array(pts,float); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1)**.7)]; p=CubicSpline(k,q,bc_type='natural')(np.linspace(0,k[-1],200))
    ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; ln/=ln[-1]; t=np.linspace(0,1,n); p=np.stack([np.interp(t,ln,p[:,i]) for i in range(3)],1); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1))
    wd=w/2*np.where(t<wide,root+(1-root)*np.sin(t/wide*np.pi/2),1-np.clip((t-wide)/(1-wide),0,1)**1.6); tan=unit(np.gradient(p,axis=0)); gf=gf or (lambda v:unit((v-C)/E**2)); g=gf(p); u=g[0]; S_=[];U_=[]   # gf=外向きを返す関数（結んだ髪は自分の芯から外を向く）
    for i in range(n): u=unit(u*.55+g[i]*.45*(t[i]<k_)+1e-9); u=unit(u-tan[i]*(u@tan[i])); v=u+np.array([0,0,1.])*3*ku*ss(.4,.85,t[i]); v=unit(v-tan[i]*(v@tan[i])); S_.append(np.cross(tan[i],v)); U_.append(v)   # ku=毛先の表を上へ向ける量
    S_,U_=np.array(S_),np.array(U_); m=5; tk=th*(.25+.75*ss(.1,.6,t))*(1+horn*ss(.45,.85,t)); up=[(-1,0),(-.6,.6),(0,.9),(.6,.6),(1,0)]; dn=[(1,0),(.5,-.38),(0,-.5),(-.5,-.38),(-1,0)]; out=[]; own=ss(.35,.85,t)*mass+(1-mass); ol=ss(ink[0],ink[1],t)*np.clip(wd/5,.12,1)
    for c5,mt in ((up,mat),(dn,under or mat)):
        V=np.array([p[i]+S_[i]*a*wd[i]+U_[i]*h*wd[i]*tk[i] for i in range(n) for a,h in c5]); F=[(i*m+j,i*m+j+1,(i+1)*m+j+1,(i+1)*m+j) for i in range(n-1) for j in range(m-1)]; sg=1 if c5 is up else -1
        if (normals(V,F)*np.repeat(U_,m,0)).sum()*sg<0: F=[f[::-1] for f in F]
        gg=gf(V); o=np.repeat(own,m)[:,None]; N=unit(gg*(1-o)+(normals(V,F)*.55+np.repeat(U_,m,0)*.5*sg)*o); P=Part('lock',V,F,mt,skyuv(V),N,1.15); P.olw=np.repeat(ol,m); P.path,P.side,P.up,P.wd,P.th,P.w=p,S_,U_,wd,th,w; P.under=c5 is dn; out.append(P)
    return out
def build():
    c0=cap(); c0.mat='hair'; c0.uv=skyuv(c0.v); c0.n=unit((c0.v-C)/E**2); L=[c0,nape()]; W=W0
    def A(w,*pts,**k): L.append(curl(w,pts,**k))
    G=dict(mat='hairgold')
    # ---- 首すじ・襟足（暗い下段）
    for x,y,z,w in [(-66,-50,16,34),(-50,-64,4,34),(-28,-74,-4,34),(-4,-80,-8,36),(20,-78,-6,34),(42,-68,0,34),(62,-52,12,34)]:
        A(w,bk(x*1.1,110,1.0),(x*1.15,y-34,64),(x*1.05,y-12,30),(x*1.0,y,z),mat='hairdark')
    for s in (1,-1):
        A(28,sd(s,-60,110,1.0),(s*86,-62,70),(s*82,-58,46),(s*96,-60,28)); A(26,sd(s,-78,100,1.0),(s*74,-78,60),(s*66,-72,30),(s*76,-78,10)); A(24,sd(s,-42,96,1.0),(s*84,-40,66),(s*80,-38,44),(s*88,-44,22))
    # ---- 後ろ：つむじから大きく流れ、下は逆三角にまとまる
    for x0,x1,x2,z2,w in [(-30,-78,-66,74,44),(-14,-56,-40,66,44),(2,-28,-14,54,46),(14,4,12,50,46),(26,34,36,58,46),(38,62,58,70,44),(48,84,78,86,42)]:
        A(w,W+[0,-6,2],bk(x0,226),bk(x1,170,1.08),bk((x1+x2)/2*1.03,115,1.1),(x2,bk(x2,100)[1]*.96,z2),wide=.6)
    # 後ろへ跳ねる房（横図のシルエット）
    A(36,W+[0,-6,3],(0,-40,248),(-6,-96,226),(-8,-122,217),(-10,-134,238)); A(34,W+[4,-6,0],(24,-60,238),(30,-116,196),(34,-138,186),(38,-152,176)); A(40,W+[-6,-4,0],(-24,-50,236),(-30,-122,168),(-30,-146,138),(-32,-166,152))
    A(34,bk(34,190),(46,-120,140),(50,-138,112),(54,-140,84)); A(34,bk(-50,180),(-62,-112,132),(-64,-124,100),(-66,-138,82)); A(30,bk(10,150),(10,-124,110),(10,-118,80),(6,-134,58)); A(30,bk(70,150),(76,-92,110),(78,-90,80),(84,-108,58)); A(30,bk(-74,140),(-80,-84,104),(-82,-80,76),(-92,-100,58))
    # ---- 本人の右（画面左）へ流れる大きな跳ね
    A(32,W+[-4,-4,4],(-22,16,254),(-70,-30,242),(-97,-52,248),(-104,-62,266),(-90,-68,281),th=.55,wide=.42)
    A(38,W+[-4,-2,0],(-38,24,242),(-90,-18,216),(-120,-44,210),(-134,-58,231),th=.6)
    A(42,W+[-6,0,-2],sd(-1,20,206,1.1),(-110,-20,178),(-141,-46,167),(-160,-60,184),th=.6)
    A(40,sd(-1,20,196),sd(-1,4,156,1.1),(-112,-30,130),(-138,-54,120),(-157,-68,132),th=.6)
    A(34,sd(-1,-6,160),sd(-1,-14,120,1.08),(-108,-42,98),(-124,-62,90),(-142,-76,97),th=.6)
    A(30,sd(-1,-20,130),(-99,-40,96),(-101,-54,72),(-118,-72,63),th=.6)
    A(34,sd(-1,-10,205),sd(-1,-60,170,1.1),(-86,-92,140),(-98,-108,128),(-112,-118,142),th=.6); A(32,sd(-1,-10,222),(-64,-76,212),(-80,-100,196),(-98,-112,206),th=.6)
    # ---- 本人の左（画面右）。上に金メッシュ
    A(40,W+[4,-4,0],(56,20,238),(96,-16,204),(120,-36,186),(143,-46,198),th=.6); A(40,W+[5,-2,-3],sd(1,24,200,1.1),(106,-16,152),(129,-36,136),(151,-48,146),th=.6)
    A(34,sd(1,10,170),sd(1,2,130,1.08),(108,-28,104),(123,-48,97),(138,-62,106),th=.6); A(30,sd(1,-20,130),(98,-40,96),(101,-56,74),(116,-72,67),th=.6)
    A(34,sd(1,-20,200),sd(1,-62,160,1.1),(90,-94,128),(104,-108,118),(118,-116,130),th=.6)
    A(30,W+[5,0,6],(56,34,253),(88,18,232),(108,10,216),(127,6,232),th=.6,**G); A(32,W+[6,2,3],(66,34,238),(104,10,200),(126,4,184),(146,0,200),th=.62,**G)
    A(20,sd(1,30,214,1.13),sd(1,24,176,1.14),(120,8,146),(134,4,139),(152,0,148),th=.6,**G); A(16,sd(1,34,150,1.1),(104,24,124),(114,18,104),(130,14,102),th=.6,**G)
    A(24,W+[2,-10,4],(46,-30,250),(74,-76,214),(96,-96,200),(112,-104,216),th=.6,**G); A(26,W+[4,-10,2],(56,-34,238),(84,-80,186),(104,-92,166),(122,-98,180),th=.6,**G)
    A(20,W+[-4,-6,8],(-8,20,254),(-44,4,252),(-78,-8,238),th=.4,**G)
    # ---- 前髪。眉間に落ちる二股の束、その両脇に額の三角、目の外側に長い束
    A(22,W+[-4,8,0],fr(-20,182),fr(-44,144,1.04),(-52,97,124),(-54,94,107)); A(20,W+[0,10,-2],fr(-2,176),fr(-20,140,1.05),(-26,110,120),(-22,106,104))
    A(18,W+[-5,8,0],fr(-20,180),fr(-38,142,1.03),(-38,108,122),(-34,106,108))
    A(30,W+[2,10,-4],fr(14,180,1.07),fr(-2,130,1.08),(-6,118,98),(-22,116,78),wide=.6); A(28,W+[4,10,-4],fr(22,180,1.06),fr(10,130,1.06),(6,119,100),(16,118,80),wide=.6)
    A(20,W+[6,8,-6],fr(46,178),fr(54,140,1.03),(56,94,122),(56,92,108))
    A(32,W+[-8,4,-2],fr(-50,180),sd(-1,62,138,1.05),(-72,74,100),(-54,82,70),wide=.6); A(30,W+[-8,2,-2],sd(-1,50,184),sd(-1,44,136,1.06),(-88,50,98),(-74,60,70),wide=.6); A(28,sd(-1,40,190),sd(-1,22,140,1.05),(-92,26,104),(-84,36,78),wide=.6)
    A(30,W+[8,4,-2],fr(56,180),sd(1,60,138,1.05),(74,74,102),(58,82,72),wide=.6); A(30,W+[8,2,-2],sd(1,50,184),sd(1,44,136,1.06),(90,48,98),(78,58,72),wide=.6); A(28,sd(1,38,190),sd(1,20,140,1.05),(92,24,104),(86,34,80),wide=.6)
    # 前を横切って右へ流れる大きな三日月
    A(38,W+[-4,6,2],fr(-18,218,1.1),fr(-62,184,1.16),(-92,62,178),(-110,36,192),th=.5,wide=.6); A(32,W+[0,8,0],fr(18,196,1.1),fr(-8,162,1.13),(-36,120,150),(-54,112,158),th=.45,wide=.6); A(28,sd(-1,56,200,1.1),sd(-1,30,152,1.12),(-103,-4,134),(-104,-34,146),th=.45,wide=.6)
    # ---- あほ毛
    A(17,W+[0,0,-4],(40,42,254),(36,38,286),(-6,30,305),(-46,24,292),(-56,20,264),th=.9,wide=.3,root=.8); L[-1].name='ahoge'
    A(12,W+[3,4,-2],(45,45,256),(39,42,288),(6,34,308),(-14,30,306),th=.9,wide=.35,root=.7,**G)
    S=[]; rg=np.random.default_rng(5)
    for i,p in enumerate(L[2:]):   # 房どうしの面が重なってちらつかないよう、高さをずらす
        k=.035 if p.mat=='hairgold' else .012*(i%3); p.v=C+(p.v-C)*(1+k); p.path=C+(p.path-C)*(1+k)
    for p in L[2:]:   # 毛筋：太い房の上に、先細りの線
        if p.w<32 or p.mat!='hair': continue
        for off in (-.32,.3):
            a=rg.integers(3,7); b=rg.integers(13,18); V=[];F=[]
            for k,i in enumerate(range(a,b)):
                h=.8*np.sin(np.pi*(k+.4)/(b-a)); o=off+.08*np.sin(k*.5); c=p.path[i]+p.side[i]*o*p.wd[i]+p.up[i]*(p.wd[i]*p.th*(.92-.52*abs(o))+.8); V+=[c-p.side[i]*h,c+p.side[i]*h]
                if k: j=2*k; F.append((j-2,j-1,j+1,j))
            V=np.array(V)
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
