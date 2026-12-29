# 敵(兵士・魔導師・砦の影)の形を作る道具。骨は Quaternius UAL の標準骨格(Tポーズ)。単位 m、+Z が前、+X が本人の左
# 板 = 式 f(u,v) の面。縁の金の線も飾りも同じ式の上に乗せるので、曲がった鎧にぴったり沿う
import numpy as np, struct, json, zlib
hx=lambda h:np.array([int(h[i:i+2],16)/255. for i in (1,3,5)])
NAVY,DARK,GOLD,RED,PUR,BRN,VOID,FUR=[hx(c) for c in ('#453d63','#262036','#f0ad52','#b02a3e','#743a96','#6b4232','#0d0a14','#ead3b4')]
GLOWP,GLOWR=hx('#c060ff'),hx('#ff3a30'); STEEL=hx('#8b86a6'); NAVYL=hx('#575078')
SN=lambda u,p=1.:np.clip(np.sin(np.pi*np.asarray(u,float)),0,1)**p
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
U=lambda a:a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
rg=np.random.default_rng(4)
SH,EL,WR=.1919,.4663,.7389; AY,AZ=1.4408,-.0675
# ---------- 重み
def torsoW(P):
    y=P[:,1]; a,b,c,d=ss(.97,1.05,y),ss(1.10,1.18,y),ss(1.24,1.34,y),ss(1.47,1.53,y); return {'Hips':1-a,'Spine':a*(1-b),'Chest':b*(1-c),'UpperChest':c*(1-d),'Neck':d}
def armW(s,cap=0.):
    n='Left' if s>0 else 'Right'
    def w(P):
        x=P[:,0]*s; a,b=ss(EL-.035,EL+.035,x),ss(WR-.02,WR+.02,x); c=ss(.13,.21,x); return {n+'Shoulder':(1-a)*(1-c),n+'UpperArm':(1-a)*c,n+'LowerArm':a*(1-b),n+'Hand':a*b}
    return w
def legW(s):
    n='Left' if s>0 else 'Right'
    def w(P):
        y=P[:,1]; h=ss(.88,.98,y); k=ss(.50,.57,y); f=ss(.07,.13,y); t=ss(.10,.14,P[:,2])*(1-ss(.10,.14,y)); lo=(1-h)*(1-k)
        return {'Hips':h,n+'UpperLeg':(1-h)*k,n+'LowerLeg':lo*f,n+'Foot':lo*(1-f)*(1-t),n+'Toes':lo*(1-f)*t}
    return w
def B(*q):   # 決まった割合。B('Head') / B('Chest',.6,'Hips',.4)
    d={q[0]:1.} if len(q)==1 else dict(zip(q[::2],q[1::2])); return lambda P:{k:np.full(len(P),v) for k,v in d.items()}
def skirtW(k=.8,low=.5,top=.97,ln=.36,c=.10):
    def w(P):
        t=np.clip((top-P[:,1])/ln,0,1)*k; s=ss(-c,c,P[:,0]); q=np.clip((.50-P[:,1])/.35,0,1)*low
        return {'Hips':1-t,'LeftUpperLeg':t*s*(1-q),'LeftLowerLeg':t*s*q,'RightUpperLeg':t*(1-s)*(1-q),'RightLowerLeg':t*(1-s)*q}
    return w
def capeW(P):
    y=P[:,1]; a=ss(1.25,1.45,y); b=ss(.85,1.25,y); return {'UpperChest':a,'Chest':(1-a)*b,'Hips':(1-a)*(1-b)}
# ---------- 置き場
class Mesh:
    def __init__(s): s.V=[];s.N=[];s.C=[];s.K=[];s.W=[];s.F=[];s.n=0
    def add(s,V,N,F,col,kind,W,sway=None,ol=1.):   # kind 0:布 1:金属 2:光る 3:毛や髪 4:影で塗りつぶし
        V=np.asarray(V,float); n=len(V); col=np.broadcast_to(col,(n,3)); s.V.append(V); s.N.append(U(np.asarray(N,float))); s.C.append(np.c_[col,np.full(n,ol)]); s.K.append(np.c_[np.full(n,float(kind)),np.zeros(n) if sway is None else sway])
        s.W.append((n,W(V))); s.F.append(np.asarray(F)+s.n); s.n+=n
    def grid(s,P,col,kind,W,out=None,cl=False,sway=None,ol=1.,flat=False):   # P[nv,nu,3]。out=外向きを決める中心
        nv,nu=P.shape[:2]; du=(np.roll(P,-1,1)-np.roll(P,1,1)) if cl else np.gradient(P,axis=1); dv=np.gradient(P,axis=0); N=np.cross(du,dv); ln=np.linalg.norm(N,axis=2)
        if (ln<1e-12).any():   # 先のとがった所は隣の向きを使う
            m=U(N[ln>=1e-12]).mean(0); N[ln<1e-12]=m
        i=np.arange(nv*nu).reshape(nv,nu); j=np.roll(i,-1,1) if cl else None
        a,b,c,d=(i[:-1],j[:-1],j[1:],i[1:]) if cl else (i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]); F=np.concatenate([np.stack([a,b,c],-1).reshape(-1,3),np.stack([a,c,d],-1).reshape(-1,3)])
        N=U(N); C0=P.mean((0,1)) if out is None else np.asarray(out,float)
        if (N*(P-C0)).sum(2).mean()<0: N=-N; F=F[:,::-1]
        V=P.reshape(-1,3); C=col
        if callable(col): C=col(V)
        if flat:
            T=V[F]; n=U(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])); C=np.repeat(np.broadcast_to(C,(len(V),3))[F[:,0]],3,0); s.add(T.reshape(-1,3),np.repeat(n,3,0),np.arange(len(F)*3).reshape(-1,3),C,kind,W,None if sway is None else sway.reshape(-1)[F].reshape(-1),ol); return
        s.add(V,N.reshape(-1,3),F,C,kind,W,None if sway is None else np.asarray(sway).reshape(-1),ol)
    def pack(s,path):
        V,N,C,K,F=[np.concatenate(q) for q in (s.V,s.N,s.C,s.K,s.F)]; names=sorted({k for _,w in s.W for k in w}); W=np.zeros((len(V),len(names))); o=0
        for n,w in s.W:
            for k,a in w.items(): W[o:o+n,names.index(k)]=a
            o+=n
        T=V[F]; F=F[np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1)>1e-10]
        ix=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,ix,1); w/=w.sum(1,keepdims=True)
        h=json.dumps({'bones':names,'nv':len(V),'nf':len(F)}).encode(); b=b''
        for a,t in ((V.round(4),'<f4'),(N.round(2),'<f4'),(C.round(3),'<f4'),(K.round(3),'<f4'),(ix,'<i4'),(w.round(2),'<f4'),(F[:,::-1],'<i4')): b+=np.ascontiguousarray(a).astype(t).tobytes()
        z=zlib.compress(b,9); open(path,'wb').write(struct.pack('<II',len(h),len(b))+h+z); print(path,'verts',len(V),'tris',len(F),'KB',len(z)//1024)
# ---------- 面の式
def loft(tab,cz=0.,cx=0.,ex=2.):   # 縦の筒。tab=[(y, 横の半径, 前の半径, 後ろの半径, 中心z)]。f(角度,y)
    t=np.array(sorted(tab),float)
    from scipy.interpolate import PchipInterpolator as PC
    g=[PC(t[:,0],t[:,i]) for i in range(1,t.shape[1])]
    def f(a,y,o=0.):
        y=np.asarray(y,float); q=np.clip(y,t[0,0],t[-1,0]); s,c=np.sin(a),np.cos(a); rx=g[0](q)+o; rz=np.where(c>0,g[1](q),g[2](q))+o; k=(np.abs(s)**ex+np.abs(c)**ex)**(-1/ex); return np.stack([cx+s*k*rx,y+0*s,cz+g[3](q)+c*k*rz],-1)
    return f
def limb(s,tab,ex=2.):   # 腕の筒。軸は X。tab=[(x, 半径上下, 半径前後)]。角度0=上、+=前
    t=np.array(sorted(tab),float)
    def f(a,x,o=0.):
        r1=np.interp(x,t[:,0],t[:,1])+o; r2=np.interp(x,t[:,0],t[:,2])+o; return np.stack([s*np.asarray(x,float)+0*a,AY+np.cos(a)*r1,AZ+np.sin(a)*r2],-1)
    return f
def plate(m,f,a0,a1,t0,t1,col,W,kind=1,nu=20,nv=8,trim=.012,tcol=GOLD,sides='tblr',out=None,bulge=0.,sway=None,flat=False,ol=1.):
    """a0..a1 の範囲、t0(u)..t1(u) の高さの板。t0,t1 は数か u(0..1) の関数"""
    T=lambda t,u:t(u) if callable(t) else np.full_like(u,float(t))
    def g(u,v,o=0.): u=np.asarray(u,float); v=np.asarray(v,float); return f(a0+(a1-a0)*u,T(t0,u)*(1-v)+T(t1,u)*v,o+bulge*np.sin(np.pi*np.clip(u,0,1))*np.sin(np.pi*np.clip(v,0,1)))
    u,v=np.meshgrid(np.linspace(0,1,nu),np.linspace(0,1,nv)); P=g(u,v); cl=abs(a1-a0)>6.27; sw=None if sway is None else sway*v**1.5
    if cl: P=P[:,:-1]; sw=None if sw is None else sw[:,:-1]
    m.grid(P,col,kind,W,out,cl,sw,ol,flat); q=np.linspace(0,1,nu*2)
    if trim:
        k=1. if sway is None else sway
        for e in sides:
            uv={'t':(q,0*q),'b':(q,0*q+1),'l':(0*q,q),'r':(0*q+1,q)}[e]; line(m,g,np.stack(uv,1),trim,tcol,W,smooth=False,sway=sway,inset={'t':(0,1),'b':(0,-1),'l':(1,0),'r':(-1,0)}[e] if not cl else (0,0))
    return g
def line(m,g,uv,w,col,W,kind=1,h=.45,smooth=True,taper=False,n=None,sway=None,inset=(0,0),lift=None):
    """面 g の上を走る、山形の断面の線。taper=両端を細く。w は幅(m)"""
    uv=np.asarray(uv,float)
    if smooth and len(uv)>2:
        from scipy.interpolate import CubicSpline; t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(uv,axis=0),axis=1))]; uv=CubicSpline(t,uv)(np.linspace(0,t[-1],n or len(uv)*5))
    elif len(uv)<6: t=np.linspace(0,len(uv)-1,n or len(uv)*4); uv=np.stack([np.interp(t,np.arange(len(uv)),uv[:,i]) for i in (0,1)],1)
    e=1e-3; u,v=uv.T; P=g(u,v); du=g(u+e,v)-g(u-e,v); dv=g(u,v+e)-g(u,v-e); N=np.cross(du,dv); 
    bad=np.linalg.norm(N,axis=1)<1e-12; N[bad]=N[~bad].mean(0) if (~bad).any() else [0,0,1]; N=U(N); O=g(u,v,.01)-P
    if (N*O).sum()<0: N=-N
    d=U(np.gradient(P,axis=0)); S=U(np.cross(N,d)); k=np.linspace(0,1,len(P)); ww=w*(np.sin(np.pi*np.clip(k,.04,.96))**.7 if taper=='both' else (1-k)**.8+.04 if taper else 1.); ww=np.broadcast_to(ww,len(P))[:,None]
    ins=0
    if inset!=(0,0):
        q=U(du*inset[0]+dv*inset[1]); P=P+q*ww*.38
    P=P+N*(lift if lift is not None else (.0045 if sway is not None else .0015)); lo=P-N*w*.35; X=np.stack([lo+S*ww*.5,P+N*ww*h+0*S,lo-S*ww*.5],1)
    sw=None if sway is None else np.repeat((sway*np.clip(v,0,1)**1.5)[:,None],3,1)
    # 二つの面を別々にして、稜線をはっきりさせる
    for i,j in ((0,1),(1,2)): m.grid(X[:,[i,j]],col,kind,W,out=(P-N).mean(0),sway=None if sw is None else sw[:,[i,j]],ol=.6)
def tube(m,pts,col,kind,W,nu=12,ex=2.,cap=True,up=(0,0,1),sway=None,ol=1.):   # pts=[(x,y,z,r1,r2)]
    q=np.asarray(pts,float); C=q[:,:3]; d=U(np.gradient(C,axis=0)); a=U(np.cross(np.asarray(up,float),d)); b=np.cross(d,a); t=np.linspace(0,2*np.pi,nu,endpoint=False); s,c=np.sin(t),np.cos(t); k=(np.abs(s)**ex+np.abs(c)**ex)**(-1/ex)
    P=C[:,None]+a[:,None]*(s*k)[None,:,None]*q[:,3][:,None,None]+b[:,None]*(c*k)[None,:,None]*q[:,-1][:,None,None]
    if cap: P=np.concatenate([np.repeat(C[:1,None],nu,1)-d[0]*q[0,3]*.3,P,np.repeat(C[-1:,None],nu,1)+d[-1]*q[-1,3]*.3])
    nv=len(P); du=np.roll(P,-1,1)-np.roll(P,1,1); N=P-np.concatenate([C[:1],C,C[-1:]])[:,None] if cap else P-C[:,None]
    if cap: N[0]=-d[0]; N[-1]=d[-1]
    i=np.arange(nv*nu).reshape(nv,nu); j=np.roll(i,-1,1); F=np.concatenate([np.stack([i[:-1],j[:-1],j[1:]],-1).reshape(-1,3),np.stack([i[:-1],j[1:],i[1:]],-1).reshape(-1,3)])
    V=P.reshape(-1,3); T=V[F]; fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); N=N.reshape(-1,3)
    if (fn*N[F].mean(1)).sum()<0: F=F[:,::-1]
    sw=None if sway is None else np.repeat(np.interp(np.arange(nv),np.linspace(0,nv-1,len(sway)),sway)[:,None],nu,1).reshape(-1)
    m.add(V,N,F,col,kind,W,sw,ol)
def gem(m,c,w,h,d,col,W,kind=2,n=(0,0,1),frame=0.):   # 菱形の宝石。金の枠つき
    n=U(np.asarray(n,float)); r=U(np.cross([0,1.,0],n)); up=np.cross(n,r); c=np.asarray(c,float)
    def dia(k,dz,colr,kd,z0):
        v=[c+up*h*k,c+r*w*k,c-up*h*k,c-r*w*k]; v=[q+n*z0 for q in v]; t=c+n*(z0+dz); V=[];F=[]
        for i in range(4): F.append([len(V),len(V)+1,len(V)+2]); V+=[v[(i+1)%4],v[i],t]
        V=np.array(V); N=np.repeat(U(np.cross(V[1::3]-V[0::3],V[2::3]-V[0::3])),3,0); F=np.array(F)
        if (N@n).mean()<0: N=-N; F=F[:,::-1]
        m.add(V,N,F,colr,kd,W)
    if frame: dia(1+frame,d*.8,GOLD,1,0.)
    dia(1,d,col,kind,d*.25 if frame else 0.)
def blade(m,pts,w,th,col,kind,W,up=(0,1,0),sway=None):   # 毛の房・羽根。両端の細い、断面が菱形の帯
    from scipy.interpolate import CubicSpline; q=np.asarray(pts,float); k=np.linspace(0,1,12); C=CubicSpline(np.linspace(0,1,len(q)),q)(k); d=U(np.gradient(C,axis=0)); s=U(np.cross(d,np.asarray(up,float))); n=np.cross(s,d); ww=(w*np.interp(k,[0,.15,.5,1],[.45,.85,1,.0]))[:,None]; tt=(th*np.interp(k,[0,.3,1],[.7,1,.0]))[:,None]
    X=np.stack([C+s*ww,C+n*tt,C-s*ww,C-n*tt],1); m.grid(X,col,kind,W,cl=True,sway=None if sway is None else np.repeat((sway*k**1.5)[:,None],4,1),out=None)
def lathe_out(P): return P
# 飾り模様（設定画の百合の紋）を、板の式の上に描く
def crest(m,g,W,c=(.5,.72),s=(.5,.25),w=.011,col=GOLD,sway=None):
    L=lambda q,ww,t: line(m,g,[(c[0]+x*s[0],c[1]-y*s[1]) for x,y in q],ww,col,W,taper=t,sway=sway,h=.25)
    L([(0,-.62),(0,-.1),(0,.40)],w*1.5,'both'); L([(0,.30),(0,.62),(0,1.05)],w*3.2,'both')
    for k in (1,-1): L([(k*.02,-.30),(k*.24,.06),(k*.56,.04),(k*.62,-.26)],w*2.0,True); L([(k*.04,.36),(k*.18,.42),(k*.32,.30)],w*1.6,True)
def sword(m,B_,s=-1,ln=1.05,w=.042,big=1.,crack=None,blade_=STEEL):   # 右手に握る剣。T ポーズの手から前(+Z)へのびる
    y,z,x=1.425,-.066,s*.845; L=lambda q,_,col,kd:tube(m,[(x,y,z+a,r1,r2) for a,r1,r2 in q],col,kd,B_,8,up=(1,0,0))
    L([(-.13*big,.014*big,.014*big),(.09*big,.014*big,.014*big)],0,BRN,0); L([(-.17*big,.012,.012),(-.15*big,.026*big,.026*big),(-.125*big,.012,.012)],0,GOLD,1)
    for k in (1,-1): blade(m,[(x,y,z+.10*big),(x,y+k*.07*big,z+.11*big),(x,y+k*.14*big,z+.17*big)],.022*big,.018*big,GOLD,1,B_,up=(1,0,0))
    gem(m,(x-.0,y,z+.105*big),.026*big,.026*big,.030*big,crack if crack is not None else GLOWP,B_,n=(1,0,0)); gem(m,(x,y,z+.105*big),.026*big,.026*big,.030*big,crack if crack is not None else GLOWP,B_,n=(-1,0,0))
    t=np.r_[np.linspace(0,.86,14),.93,1.]; ww=w*np.interp(t,[0,.05,.12,.80,.90,1],[.8,1.15,1.,1.06,.75,.0]); zz=z+.11*big+t*ln; o=np.ones_like(t); th=.010*big*np.interp(t,[0,.9,1],[1,.8,0])
    for k in (1,-1):   # 刃(明るい)と樋(暗い)を分ける
        for a,b_,ca,cb,c in ((1.,.55,0.,1.,blade_),(.55,-.55,1.,1.,NAVY),(-.55,-1.,1.,0.,blade_)):
            P=np.stack([np.stack([x+k*th*ca,y+ww*a,zz],-1),np.stack([x+k*th*cb,y+ww*b_,zz],-1)],1); m.grid(P,c,1,B_,out=(x-k*.2,y,z+ln*.5))
        if crack is not None:
            g=lambda u,v,o=0.,k=k:np.stack([x+k*(.010*big+.001+o)+0*np.asarray(u,float),y+(np.asarray(u,float)-.5)*w*1.1,z+.15*big+np.asarray(v,float)*ln*.72],-1); r=np.random.default_rng(3); q=[(.5+.34*(-1)**i*r.uniform(.4,1),i/9) for i in range(10)]; line(m,g,q,.011*big,crack,B_,kind=2,h=.1,smooth=False)
            for i in (2,4,7): line(m,g,[q[i],(q[i][0]+(.4 if q[i][0]<.5 else -.4),q[i][1]+.05)],.007*big,crack,B_,kind=2,h=.1,taper=True,smooth=False)
# ---------- 体の共通部分(k=体格の倍率)
def hands(m,k=1.,col=DARK,W=None,sides=(1,-1),plate_=True,big=1.):
    for s in sides:
        n='Left' if s>0 else 'Right'; y=1.4395; wr=np.array([.7389*s,1.4408,-.0654])
        tube(m,[(s*.735,y,AZ,.028*k,.030*k),(s*.775,y,-.064,.019*k,.040*k),(s*.82,y,-.066,.018*k,.047*k),(s*.858,y,-.069,.014*k,.045*k)],col,0,B(n+'Hand'),12,2.6,up=(0,0,1))
        for f,x0,x1,x2,z in (('Index',.8588,.8995,.9343,-.0345),('Middle',.8605,.9028,.9367,-.0612),('Ring',.858,.8973,.9282,-.0838),('Little',.8466,.8868,.9144,-.1082)):
            r=(.0125 if f!='Little' else .0108)*k; e=x2+(.03 if f!='Little' else .024)
            for q,a,b in (('Proximal',x0-.012,x1),('Intermediate',x1-.004,x2),('Distal',x2-.004,e)):
                tube(m,[(s*a,y,z,r,r),(s*(a+b)/2,y,z,r*1.02,r*1.02),(s*b,y,z,r*(.8 if q=='Distal' else .98),r*(.8 if q=='Distal' else .98))],col,0,B(n+f+q),8,ol=.7)
                if plate_: tube(m,[(s*(a+.006),y+r*.45,z,r*.75,r*1.08),(s*(b-.004),y+r*.45,z,r*.7,r*1.0)],NAVYL if q!='Distal' else GOLD,1,B(n+f+q),6,ol=.6)
        T=[(.7662,1.418,-.0318),(.8004,1.3988,-.0141),(.8394,1.3769,.0061),(.866,1.362,.020)]
        for i,q in enumerate(('Metacarpal','Proximal','Distal')):
            a,b=np.array(T[i]),np.array(T[i+1]); r=(.017,.0145,.013)[i]*k; mm=lambda p:(s*p[0],p[1],p[2]); tube(m,[(*mm(a-(b-a)*.12),r,r),(*mm(b),r*.88,r*.88)],col,0,B(n+'Thumb'+q),8,ol=.7)
        if plate_:
            f=lambda a,x,o=0.:np.stack([s*np.asarray(x,float)+0*a,y+.020*k*np.cos(a)**.5+o,-.068+np.sin(a)*.047*k],-1); plate(m,f,-1.25,1.25,.765,.862,NAVY,B(n+'Hand'),nu=10,nv=4,trim=.006*k,out=(s*.8,1.40,-.068))
def suit(m,k=1.,col=DARK,arms=True,legs=True,kl=1.):   # 鎧の下の黒い服
    f=loft([(.86,.150*k,.105*k,.115*k,-.02),(.95,.158*k,.112*k,.120*k,-.015),(1.05,.140*k,.105*k,.105*k,-.01),(1.2,.160*k,.118*k,.110*k,-.01),(1.38,.180*k,.112*k,.112*k,-.02),(1.46,.125*k,.085*k,.090*k,-.025),(1.50,.066*k,.062*k,.066*k,-.015),(1.60,.060*k,.060*k,.062*k,0.)])
    u,v=np.meshgrid(np.linspace(0,2*np.pi,29)[:-1],np.linspace(.86,1.6,20)); m.grid(f(u,v),col,0,torsoW,(0,1.2,-.01),True)
    for s in (1,-1):
        if legs: tube(m,[(s*.089*x,y,z,r*kl,r*1.08*kl) for x,y,z,r in ((.86,.93,-.005,.100),(.95,.84,0.,.098),(1,.72,.002,.086),(1,.60,.002,.070),(1,.53,.004,.062),(1,.44,-.008,.066),(1,.34,-.014,.062),(1,.22,-.024,.048),(1,.12,-.030,.042))],col,0,legW(s),16)
        if arms: tube(m,[(s*x,AY,AZ,r*k,r*k) for x,r in ((.13,.075),(.20,.074),(.28,.062),(.38,.053),(.4663,.049),(.53,.052),(.62,.044),(.73,.034))],col,0,armW(s),14,up=(0,0,1))
def boots(m,k=1.,col=NAVY,sole=BRN,trim=GOLD):
    for s in (1,-1):
        n='Left' if s>0 else 'Right'; x0=s*.089; W=legW(s)
        def f(a,z,o=0.):   # 足の甲から靴底まで
            z=np.asarray(z,float); w=np.interp(z,[-.095,-.06,.0,.08,.14,.185],[.030,.043,.045,.052,.048,.020])*k+o; h=np.interp(z,[-.095,-.05,0.,.06,.12,.185],[.10,.115,.115,.085,.062,.038])+o; c,q=np.cos(a),np.sin(a); return np.stack([x0+q*w,np.maximum(.018,.018+np.abs(np.clip(c,0,1))**.7*h),z+0*a],-1)
        plate(m,f,-1.57,1.57,-.095,.185,col,W,nu=14,nv=12,trim=.009,sides='lr',out=(x0,.02,.04))
        for z in (.045,.105): line(m,lambda u,v,o=0.:f(-1.5+3*np.asarray(u),v,o),[(u,z+.035*np.sin(np.pi*u)) for u in np.linspace(0,1,9)],.009*k,trim,W)
        t=np.linspace(0,2*np.pi,25)[:-1]; ring=lambda y,o:np.stack([x0+np.sin(t)*(.053+o)*k,0*t+y,.045+np.cos(t)*(.148+o)],-1); m.grid(np.stack([ring(.024,.004),ring(.0,.006),ring(0.,-.045)]),sole,0,W,(x0,.03,.045),True)
