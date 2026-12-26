# 布と筒：u=横, v=上から下 の格子で面を作り、飾りはUV上に描く
import numpy as np
from PIL import Image, ImageDraw
from core import *
GOLD='#f0b24c'; NAVY='#2c2a45'; RED='#a81e33'; BLACK='#2b2730'; BROWN='#5b3d36'; CUFF='#75697c'
def U(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
def sheet(name,fn,nu,nv,mat,back=None,th=1.6,closed=False,out=None,ol=1.0):
    """fn(u,v)->(3,) を格子で評価。back=裏地の材質なら厚みを付けて裏も作る。out=外向きの基準点を返す関数"""
    us=np.linspace(0,1,nu); vs=np.linspace(0,1,nv)
    G=np.array([[fn(u,v) for u in us] for v in vs],float)
    V=G.reshape(-1,3); uv=np.array([[u,1-v] for v in vs for u in us])
    F=[(i*nu+j,i*nu+j+1,(i+1)*nu+j+1,(i+1)*nu+j) for i in range(nv-1) for j in range(nu-1)]
    n=normals(V,F)
    if closed:
        a=np.arange(nv)*nu; m=U(n[a]+n[a+nu-1]); n[a]=m; n[a+nu-1]=m
    ref=np.array([0,-5,0]) if out is None else out
    d=(V-(ref(V) if callable(ref) else ref)); 
    if not callable(ref): d[:,2]=0
    if (d*n).sum()<0: F=[q[::-1] for q in F]; n=-n
    p=Part(name,V,F,mat,uv,n,ol); p.grid=G; P=[p]
    if back:
        W=V-n*th; P.append(Part(name+'_in',W,[q[::-1] for q in F],back,uv.copy(),-n,0.0 if closed else ol*0.8))
        rim=[i*nu for i in range(nv)]; e=[]
        loops=[] if closed else [[i*nu for i in range(nv)],[i*nu+nu-1 for i in range(nv)]]
        loops+=[[j for j in range(nu)],[(nv-1)*nu+j for j in range(nu)]]
        for l in loops:
            vv=np.concatenate([V[l],W[l]]); k=len(l); ff=[(i,i+1,k+i+1,k+i) for i in range(k-1)]; ff+=[q[::-1] for q in ff]
            P.append(Part(name+'_rim',vv,ff,'skin' if mat=='skin' else 'creamsh' if mat.startswith('cream') else 'gold_flat',None,None,0.0))
    return P
def path3(pts,n):
    from scipy.interpolate import CubicSpline
    pts=np.array(pts,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts[:,:3],axis=0),axis=1))]; t/=t[-1]
    return CubicSpline(t,pts)(np.linspace(0,1,n)) if len(pts)>2 else np.stack([np.interp(np.linspace(0,1,n),t,pts[:,k]) for k in range(pts.shape[1])],1)
def tube(name,pts,mat,nu=20,nv=24,ref=(0,1,0),wob=None,cap=True,ol=1.0,tilt=None):
    """pts: (x,y,z,rx,ry) の列。ref=断面の縦方向"""
    from scipy.interpolate import PchipInterpolator
    p=np.array(pts,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p[:,:3],axis=0),axis=1))]; t/=t[-1]
    q=PchipInterpolator(t,p)(np.linspace(0,1,nv)); c=q[:,:3]; tan=U(np.gradient(c,axis=0)); ref=np.array(ref,float)
    s=U(np.cross(tan,ref)); b=np.cross(s,tan)
    V=[];uv=[]
    for i in range(nv):
        for j in range(nu+1):
            a=2*np.pi*j/nu; r=1+(wob(j/nu,i/(nv-1)) if wob else 0); o=tilt(j/nu)*tan[i] if tilt and False else 0
            V.append(c[i]+s[i]*np.cos(a)*q[i,3]*r+b[i]*np.sin(a)*q[i,4]*r); uv.append((j/nu,1-i/(nv-1)))
    V=np.array(V); F=[(i*(nu+1)+j,i*(nu+1)+j+1,(i+1)*(nu+1)+j+1,(i+1)*(nu+1)+j) for i in range(nv-1) for j in range(nu)]
    n=normals(V,F); a=np.arange(nv)*(nu+1); m=U(n[a]+n[a+nu]); n[a]=m; n[a+nu]=m
    if ((V-np.repeat(c,nu+1,0))*n).sum()<0: F=[f[::-1] for f in F]; n=-n
    P=[Part(name,V,F,mat,np.array(uv),n,ol)]; P[0].grid=V.reshape(nv,nu+1,3)
    if cap:
        for i,sg in ((0,-1),(nv-1,1)):
            r=V[i*(nu+1):i*(nu+1)+nu]; vv=np.vstack([r,c[i]]); ff=[(j,(j+1)%nu,nu) for j in range(nu)]
            if (normals(vv,ff).sum(0)@tan[i])*sg<0: ff=[f[::-1] for f in ff]
            P.append(Part(name+'_cap',vv,ff,mat if mat in('skin','black','brown') else 'black',None,None,0.0))
    return P
def ribbon(name,path,nrm,w,th,mat,ol=0.7,closed=False):
    """面に沿う帯（ベルト、鎖、縁飾り）。path (n,3), nrm=表の向き (n,3)"""
    path=np.asarray(path,float); nrm=U(np.asarray(nrm,float)); tan=np.gradient(path,axis=0)
    if closed: tan[0]=tan[-1]=path[1]-path[-2]
    tan=U(tan); s=U(np.cross(tan,nrm)); nrm=np.cross(s,tan); w=np.broadcast_to(w,(len(path),))
    P=[(-.5,0),(-.5,.7),(-.4,1),(.4,1),(.5,.7),(.5,0)]; V=[];uv=[]
    for i in range(len(path)):
        for k,(a,b) in enumerate(P): V.append(path[i]+s[i]*a*w[i]+nrm[i]*b*th); uv.append((i/(len(path)-1),k/5))
    m=6; F=[(i*m+k,i*m+(k+1)%m,(i+1)*m+(k+1)%m,(i+1)*m+k) for i in range(len(path)-1) for k in range(m)]
    if not closed: F+=[tuple(range(m))[::-1],tuple((len(path)-1)*m+k for k in range(m))]
    V=np.array(V); n=normals(V,F)
    if ((V-np.repeat(path+nrm*th*0.5,m,0))*n).sum()<0: F=[f[::-1] for f in F]
    return [Part(name,V,F,mat,np.array(uv),None,ol)]
def boxframe(c,ax,ay,az,w,h,t,d,mat='gold'):
    """バックル：四角い枠"""
    c,ax,ay,az=[np.array(k,float) for k in (c,ax,ay,az)]; P=[]
    for (ox,oy,sx,sy) in ((0,h/2-t/2,w,t),(0,-h/2+t/2,w,t),(-w/2+t/2,0,t,h-2*t),(w/2-t/2,0,t,h-2*t),(0.12*w,0,w*0.5,t*0.6)):
        v=[c+ax*(ox+a*sx/2)+ay*(oy+b*sy/2)+az*(e*d) for e in(0,1) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]
        f=[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]; v=np.array(v)
        if normals(v,f)[4:].sum(0)@az<0: f=[q[::-1] for q in f]
        P.append(Part('buckle',v,f,mat,None,None,0.6))
    return P
def tones(base,k=(.72,.52,1.22)):
    """地の色から、しわの (影, 濃い影, 明るい面)。影は少し紫へ寄せる"""
    c=np.array([int(base[i:i+2],16) for i in (1,3,5)],float); f=lambda m,t:'#%02x%02x%02x'%tuple(int(v) for v in np.clip(c*m+np.array(t),0,255)); return f(k[0],(0,0,3)),f(k[1],(0,0,4)),f(k[2],(2,2,3))
class Paint:
    """sheet/tube の格子の実寸を使って、世界の太さで線を引く"""
    def __init__(s,grid,base,size=(1024,1024),ss=2):
        s.G=grid; s.W,s.H=size[0]*ss,size[1]*ss; s.ss=ss; s.im=Image.new('RGB',(s.W,s.H),base); s.d=ImageDraw.Draw(s.im)
        s.lu=np.linalg.norm(np.diff(grid,axis=1),axis=2).sum(1); s.lv=np.linalg.norm(np.diff(grid,axis=0),axis=2).sum(0)
    def LU(s,v): return np.interp(v,np.linspace(0,1,len(s.lu)),s.lu)
    def LV(s,u): return np.interp(u,np.linspace(0,1,len(s.lv)),s.lv)
    def px(s,p): return [(u*s.W,v*s.H) for u,v in p]
    def poly(s,p,c): s.d.polygon(s.px(p),fill=c)
    def gather(s,v0,d,n,ln,cs,seed=0,w=.016,bend=.03):
        """絞った縁 v0 から d の向き（+1/-1）へ伸びる布のしわ。長短をまぜ、先は針のように細る。cs=(薄い影, 濃い影)"""
        rg=np.random.default_rng(seed)
        for i in range(n):
            u=(i+.5+rg.uniform(-.25,.25))/n; L=rg.uniform(*ln)*(1 if i%2 else .62); b=rg.uniform(-bend,bend); t=np.linspace(0,1,14); c=u+b*t**1.6
            for k,(ww,ll,off) in enumerate(((w,1.0,0),(w*.38,.78,w*.45))):
                h=ww*(1-t)**.75; v=v0+d*L*ll*t; q=[(a+off-e,z) for a,e,z in zip(c,h,v)]+[(a+off+e,z) for a,e,z in zip(c[::-1],h[::-1],v[::-1])]; s.poly(q,cs[k])
    # ---- 服のしわ。cs=(影, 濃い影, 明るい面) は tones(地の色) で作る。縁取りや刺しゅうより先に描く
    def toward(s,d,v):
        """高さ v の輪で、向き d（世界の向き）にいちばん出ている所の u。筒の「ひじの内側」などを探す"""
        r=s.G[int(round(v*(len(s.G)-1)))]; return float(np.argmax((r-r.mean(0))@np.asarray(d,float)))/(r.shape[0]-1)
    def fold(s,pts,w,cs,side=1,wrap=False):
        """1本のしわ。pts=UVの通り道、w=いちばん太い所（実寸）。片側はまっすぐな折り目、反対側（side）へふくらみ、両端はとがる"""
        from facetex import smooth
        c=np.array(smooth(pts),float); t=np.linspace(0,1,len(c)); lu=np.array([s.LU(v) for v in c[:,1]]); lv=np.array([s.LV(u) for u in c[:,0]%1.0001])
        d=np.gradient(c,axis=0)*np.stack([lu,lv],1); d/=np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-9); n=np.stack([-d[:,1]/lu,d[:,0]/lv],1)*side
        h=np.interp(t,[0,.22,.55,1],[0,1,.62,0])*w
        for x in ((-1,0,1) if wrap else (0,)):
            o=c+np.array([x,0])
            if len(cs)>2 and cs[2]: s.poly(np.vstack([o,(o-n*h[:,None]*.42)[::-1]]),cs[2])
            s.poly(np.vstack([o,(o+n*h[:,None])[::-1]]),cs[0]); k=t<.8; g=np.interp(t[k],[0,.2,.8],[0,.45,0])*w; s.poly(np.vstack([o[k],(o[k]+n[k]*g[:,None])[::-1]]),cs[1])
    def crush(s,u0,v0,n,reach,rise,w,cs,seed=0,tilt=0.):
        """曲がる所（ひじ・ひざ・腰）のしわ。押された点 (u0,v0) から左右へ扇状に走る。reach=横の長さ(u), rise=上下の開き(v)"""
        rg=np.random.default_rng(seed)
        for m in (1,-1):
            for i in range(n):
                k=(i+.5)/n*2-1; L=reach*rg.uniform(.6,1.); a=np.array([u0+m*rg.uniform(.0,.05),v0+k*rise*.38]); b=np.array([u0+m*L,v0+k*rise*rg.uniform(.85,1.15)+tilt*m]); c=(a+b)/2+np.array([0,rise*.10*(1 if k>0 else -1)])
                s.fold([a,c,b],w*rg.uniform(.65,1.),cs,side=m*(1 if k>0 else -1),wrap=True)
    def hang(s,us,v0,v1,w,cs,seed=0,lean=.0):
        """吊られた布の長いひだ。us=並べる位置、v0→v1 へ落ちる。長短と折り目の向きを交互に変える"""
        rg=np.random.default_rng(seed)
        for i,u in enumerate(us):
            e=v0+(v1-v0)*((1. if i%2 else .62)*rg.uniform(.9,1.)); d=lean*(u-.5)+rg.uniform(-.008,.008); s.fold([(u,v0),(u+d*.4+rg.uniform(-.006,.006),(v0+e)/2),(u+d,e)],w*rg.uniform(.75,1.),cs,side=1 if i%2 else -1)
    def bunch(s,v0,v1,n,w,cs,seed=0):
        """長さが余って溜まる所（袖口の上、すそ）のしわ。互いちがいに斜めへ走る短いしわ"""
        rg=np.random.default_rng(seed)
        for i in range(n):
            u=(i*.382+rg.uniform(-.04,.04))%1; v=v0+(v1-v0)*(i+.5)/n; m=1 if i%2 else -1; L=rg.uniform(.16,.27); r=(v1-v0)*rg.uniform(.10,.2); s.fold([(u,v),(u+m*L*.5,v+r*.75),(u+m*L,v+r*.8)],w*rg.uniform(.7,1.),cs,side=m,wrap=True)
    def line(s,p,w,c=GOLD,taper=False):
        p=np.array(p,float); L=[];R=[]; n=len(p)
        for i in range(n):
            a,b=p[max(0,i-1)],p[min(n-1,i+1)]; lu,lv=s.LU(p[i,1]),s.LV(p[i,0]); t=np.array([(b[0]-a[0])*lu,(b[1]-a[1])*lv]); t/=max(np.linalg.norm(t),1e-9)
            k=w/2*(1 if not taper else np.interp(i/(n-1),[0,0.5,1],[0.15,1,0.15] if taper=='both' else [1,0.8,0.05])); q=np.array([-t[1]*k/lu,t[0]*k/lv]); L.append(p[i]+q); R.append(p[i]-q)
        s.poly(L+R[::-1],c)
    def border(s,w,sides,c=GOLD,ink=0.9):
        vs=np.linspace(0,1,60)
        for ww,cc in ((w+ink,'#1a1424'),(w,c)):
            if 'l' in sides: s.poly([(0,v) for v in vs]+[(ww/s.LU(v),v) for v in vs[::-1]],cc)
            if 'r' in sides: s.poly([(1,v) for v in vs]+[(1-ww/s.LU(v),v) for v in vs[::-1]],cc)
            if 'b' in sides: s.poly([(u,1) for u in vs]+[(u,1-ww/s.LV(u)) for u in vs[::-1]],cc)
            if 't' in sides: s.poly([(u,0) for u in vs]+[(u,ww/s.LV(u)) for u in vs[::-1]],cc)
    def loc(s,o,q):   # o=(u,v) からの実寸ずれ q=(右,上)。格子の幅が場所で違っても、紋がゆがまないように道のりで測る
        nv,nu=s.G.shape[:2]; u,v=o; row=s.G[int(round(np.clip(v,0,1)*(nv-1)))]; col=s.G[:,int(round((u%1.0001)*(nu-1)))]
        def go(l,t,d,avg):
            c=np.r_[0,np.cumsum(np.linalg.norm(np.diff(l,axis=0),axis=1))]; k=np.linspace(0,1,len(c)); e=np.interp(t,k,c)+d
            return t+d/avg if c[-1]<1e-6 or not 0<=t<=1 or not 0<=e<=c[-1] else float(np.interp(e,c,k))
        return go(row,u,q[0],s.LU(v)),go(col,v,-q[1],s.LV(u))
    def fleur(s,o,k=1.0,c=GOLD,flip=1):
        """百合の紋：中央の槍と左右の巻き"""
        g=lambda l:[s.loc(o,(flip*x*k,y*k)) for x,y in l]
        s.poly(g([(0,34),(4,22),(2,15),(0,4),(-2,15),(-4,22)]),c)
        for m in (1,-1):
            from facetex import smooth
            s.line(g([(m*x,y) for x,y in smooth([(1,2),(7,6),(12,13),(9,18),(6,14)])]),2.4*k,c,True)
            s.line(g([(m*x,y) for x,y in smooth([(0,-2),(8,-1),(15,-6),(19,-12)])]),2.2*k,c,True)
            s.poly(g([(m*13,2),(m*16,6),(m*19,3),(m*16,0)]),c)
        s.poly(g([(0,-2),(2.6,-6),(0,-11),(-2.6,-6)]),c)
    def save(s,p): s.im.resize((s.W//s.ss,s.H//s.ss),Image.LANCZOS).save(p)
