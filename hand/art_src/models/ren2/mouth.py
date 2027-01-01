# 口。設定画の口の線をなぞり、顔の丸みの面へ写して、唇、輪郭線、歯、舌、口の奥を動かす（どの向きでも同じ形）
# 形の指定は2通り。front=正面の座標(x,z) / trace=設定画の画素と、その絵の向き(q)
import numpy as np; from PIL import Image
from scipy.interpolate import splprep,splev,RegularGridInterpolator,griddata
from scipy.ndimage import gaussian_filter
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import dijkstra
N=33; PARTS=dict(dark=(3.6,'#5c1a26'),mid=(2.7,'#b8483f'),tongue=(1.8,'#f0907a'),teeth=(1.0,'#fffaf2'))   # 奥から順に（面からの深さ、色）
OUT=.45   # 唇の線を、肌の面からどれだけ前へ出すか
LINE='#4a1f1c'; NAMES=('a','i','u','e','o','smile','grin','mangry','msad')
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def res(q,n=N,s=0.):
    """点の並びを、なめらかにつなぎ、長さで等分する"""
    q=np.array(q,float)
    if len(q)>2: t,_=splprep(q.T,s=s,k=min(3,len(q)-1)); q=np.array(splev(np.linspace(0,1,300),t)).T
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]; return np.stack([np.interp(np.linspace(0,d[-1],n),d,c) for c in q.T],1)
def jaw(p,J):
    """大きく口を開けた時に、あごが下がる量"""
    return J*ss(36,14,p[:,2])*ss(-5,50,p[:,1])
class Face:
    J=0.
    def __init__(s,P):
        k=P['skin']; s.v=k['v']; v=s.v; _,ix,w=np.unique(np.round(v,4),axis=0,return_index=True,return_inverse=True); w=w.ravel(); s.w=w; s.ix=ix; f=w[k['f']]; E=np.sort(np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1); u,n=np.unique(E,axis=0,return_counts=True); p=v[ix]; s.p=p
        b=u[(n==1)&(u[:,0]!=u[:,1])]; ok=(np.abs(p[b][...,0])<34)&(p[b][...,2]>25)&(p[b][...,2]<55)&(p[b][...,1]>60); b=b[ok.all(1)]; nb={}
        for i,j in b: nb.setdefault(i,[]).append(j); nb.setdefault(j,[]).append(i)
        ks=np.array(list(nb)); L=ks[p[ks,0].argmin()]; R=ks[p[ks,0].argmax()]; ch=[]
        for st in nb[L]:
            c=[L,st]
            while c[-1]!=R: q=[i for i in nb[c[-1]] if i!=c[-2]]; c.append(q[0])
            ch.append(np.array(c))
        g=coo_matrix((np.linalg.norm(p[u[:,0]]-p[u[:,1]],axis=1)+1e-6,(u[:,0],u[:,1])),shape=(len(p),)*2); near=np.flatnonzero((p[:,1]>30)&(p[:,2]>-15)&(p[:,2]<156)); D=[]
        nose=near[np.argmin(np.linalg.norm(p[near]-[0,100,55],axis=1))]
        d=dijkstra(g,directed=False,indices=[nose]); mid=[c[len(c)//2] for c in ch]; ch=ch if d[0,mid[0]]<d[0,mid[1]] else ch[::-1]   # 鼻に近いほうが上唇
        for c in ch: D.append(dijkstra(g,directed=False,indices=c[1:-1],min_only=True))
        s.up=D[0]<=D[1]; s.ch=ch; a,b=(res(p[c],N) for c in ch); m=(a+b)/2; s.seam=m[:,[0,2]]; s.hw=(m[-1,0]-m[0,0])/2; s.cx=(m[-1,0]+m[0,0])/2
        q=p[near]; q=q[(np.abs(q[:,0])<64)]; far=np.minimum(D[0],D[1])[near][np.abs(p[near][:,0])<64]>2.5; gx=np.arange(-60,60.1,1.5); gz=np.arange(-2,150.1,1.5); X,Z=np.meshgrid(gx,gz,indexing='ij'); q=q[far&(q[:,1]>np.interp(np.abs(q[:,0]),[0,30,60],[70,62,30]))]
        G=griddata(q[:,[0,2]],q[:,1],(X,Z)); G2=griddata(q[:,[0,2]],q[:,1],(X,Z),'nearest'); G=np.where(np.isnan(G),G2,G); s.S=RegularGridInterpolator((gx,gz),gaussian_filter(G,1.6),bounds_error=False,fill_value=None)
    def y(s,q):
        q=np.asarray(q,float)[...,[0,1]]
        if s.J: q=q.copy(); t=np.linspace(-2,150,600); q[...,1]=np.interp(q[...,1],t-s.J*ss(36,14,t),t)
        return s.S(q)
    def onto(s,px,q,depth):
        """設定画の画素を、面(depth だけ奥)へ写す"""
        import sys; y,p,r,k,tx,ty=q; a,b=np.radians(y),np.radians(p); fw=np.array([np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)]); rt=np.array([np.cos(a),-np.sin(a),0]); up=np.cross(rt,fw); up*=np.sign(up[2]); c,z=np.cos(np.radians(r)),np.sin(np.radians(r)); px=np.array(px,float)-(tx,ty)
        X=(px[:,0]*c+px[:,1]*z)/k; Y=-(-px[:,0]*z+px[:,1]*c)/k; o=X[:,None]*rt+Y[:,None]*up; T=np.linspace(160,-30,381); g=np.array([(o+fw*t)[:,1]-(s.y((o+fw*t)[:,[0,2]])-depth) for t in T]); r_=np.array([(o+fw*t)[:,[0,2]] for t in T]); g=np.where((np.abs(r_[...,0])<63)&(r_[...,1]>-24)&(r_[...,1]<150),g,np.abs(g)+.1); i=np.argmax(g<0,0); j=np.arange(len(o)); g0,g1=g[np.maximum(i-1,0),j],g[i,j]; t=T[np.maximum(i-1,0)]+(T[i]-T[np.maximum(i-1,0)])*g0/np.where(g0==g1,1,g0-g1); return (o+fw*t[:,None])[:,[0,2]]
def shapes(F,spec):
    if spec.get('mirror'):   # 左前から見る場面用に、左右を入れ替える
        u,l,B=shapes(F,{**spec,'mirror':False}); f=lambda c:c[::-1]*[-1,1]; return f(u),f(l),{k:(f(a),f(b)) for k,(a,b) in B.items()}
    """1つの口の形 -> 上下の唇の線と、帯(上の線,下の線)。すべて (x,z)"""
    q=spec.get('q'); m=lambda c,d=0.,n=N:res(F.onto(res(c,60),q,d) if q is not None else c,n); fl=lambda a:a if a[0,0]<a[-1,0] else a[::-1]
    if q is not None and 'line' in spec: u=fl(m(spec['line'])); u=(u+u[::-1]*[-1,1])/2 if spec.get('even') else u; return u,u.copy(),{}   # even=左右をそろえる
    u,l=fl(m(spec['up'])),fl(m(spec['lo'])); c0,c1=(u[0]+l[0])/2,(u[-1]+l[-1])/2; u[0]=l[0]=c0; u[-1]=l[-1]=c1; B=dict(dark=(u,l))
    for k in list(PARTS)[1:]:
        if k in spec: a,b=spec[k]; dp=PARTS[k][0]; B[k]=(fl(m(a,dp)),fl(m(b,dp)))
    if 'h' in spec:   # 歯の高さだけ決める
        t=spec.get('t',(.16,.84)); i=np.linspace(t[0],t[1],N)*(N-1); a=np.stack([np.interp(i,np.arange(N),u[:,j]) for j in (0,1)],1); B['teeth']=(a+[0,1.5],a-np.c_[np.zeros(N),spec['h']*np.sin(np.pi*np.linspace(.12,.88,N))**.5])
    if 'tg' in spec:   # 舌の高さだけ決める（口の高さに対する割合）
        i=np.linspace(.10,.90,N)*(N-1); a=np.stack([np.interp(i,np.arange(N),l[:,j]) for j in (0,1)],1); top=np.stack([np.interp(i,np.arange(N),u[:,j]) for j in (0,1)],1); g=np.sin(np.pi*np.linspace(0,1,N))**.6; B['tongue']=(np.c_[a[:,0],a[:,1]+(top-a)[:,1]*spec['tg']*g],a-[0,2.])
    return u,l,B
def ribbon(F,u,l,wu,wl):
    """唇の線。上は上へ、下は下へ太らせる。u,l=(x,z)"""
    out=[]
    for c,sg,w in ((u,1,wu),(l,-1,wl)):
        t=np.gradient(c,axis=0); n=np.stack([-t[:,1],t[:,0]],1); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-6); a=c-n*sg*.7; b=c+n*sg*np.asarray(w)[:,None]; out+= [a,b]
    return out
def build(P,specs,closed=(.55,.55),opened=(1.05,.85),jawline=((0,0),(8,20),(16,34),(24,45),(36,57),(60,66),(80,70))):
    F=Face(P); s=P['skin']; v=s['v']; w=F.w; up=F.up[w]; se=F.seam; hw=F.hw
    def field(p,U,L,S0=se,J=0.):
        """唇の線を S0 から U,L へ動かした時の、まわりの肌の動き(x,z)"""
        tx=np.clip((p[:,0]-S0[0,0])/(S0[-1,0]-S0[0,0]),0,1); i=np.interp(tx,(S0[:,0]-S0[0,0])/(S0[-1,0]-S0[0,0]),np.arange(N)); g=lambda C:np.stack([np.interp(i,np.arange(N),C[:,j]) for j in (0,1)],1); s0=g(S0); d=np.where(up[:,None],g(U),g(L))-s0; h=np.where(up,p[:,2]-s0[:,1],s0[:,1]-p[:,2]); out=np.maximum(np.abs(p[:,0]-F.cx)-hw,0); R=np.where(up,24.,np.maximum(s0[:,1]-7.,12.)); dc=np.where(p[:,0]<F.cx,abs(U[0,0]-S0[0,0]),abs(U[-1,0]-S0[-1,0])); r=np.hypot(out/np.maximum(22.,2.4*dc if J else 0.),np.maximum(h,0)/(np.where(up,30.,s0[:,1]-2.) if J else R)); r_=np.clip(r,0,1); g=(1-(.75*r_+.25*ss(0,1,r) if J else ss(0,1,r)))*(ss(38,68,p[:,1]) if J else p[:,1]>45)*(1. if J else ss(3.,11.,p[:,2]-np.interp(np.abs(p[:,0]),JAW[1],JAW[0]))); o_=d*g[:,None]; o_[:,1]-=jaw(p,J)*np.where(up,ss(1,0,g),1-g); return o_,(np.maximum(g,(1-ss(.25,1.05,r))*ss(38,68,p[:,1])) if J else g)
    JAW=np.array(jawline,float).T
    # もとの形：上下の唇のふちを、同じ1本の線へそろえる
    b=v.copy(); D=np.full(len(F.p),99.); 
    for c,sg in zip(F.ch,(1,-1)):
        t=res(F.p[c],N); q=F.p[:,[0,2]]; j=np.clip(np.interp(q[:,0],t[:,0],np.arange(N)),0,N-1); zc=np.interp(j,np.arange(N),t[:,2]); zs=np.interp(j,np.arange(N),se[:,1]); m=(F.up if sg>0 else ~F.up)&(F.p[:,1]>60)&(np.abs(F.p[:,0]-F.cx)<hw+4); k=np.exp(-(np.maximum((F.p[:,2]-zc)*sg,0)/3.)**2)*ss(hw+4,hw-1,np.abs(F.p[:,0]-F.cx)); dz=(zs-zc)*k; e=np.where(m,dz,0)[w]; b[:,2]+=e
        zz=np.interp(np.interp(b[:,0],t[:,0],np.arange(N)),np.arange(N),se[:,1]); bad=m[w]&((b[:,2]-zz)*sg<0)&(np.abs(b[:,0]-F.cx)<hw); b[bad,2]=zz[bad]
        rim=m[w]&(np.abs(b[:,2]-zz)<4)&(np.abs(b[:,0]-F.cx)<hw+2); b[rim,1]=F.y(b[rim][:,[0,2]])
    s['v']=b; O={}; sk={}
    for k,sp in specs.items():
        J=sp.get('jaw',0.); F.J=J; U,L,B=shapes(F,sp); d,g=field(b,U,L,J=J); n=b.copy(); n[:,0]+=d[:,0]; n[:,2]+=d[:,1]; m=(np.abs(d).max(1)>1e-4); dy=np.zeros(len(b)); y1=F.y(n[m][:,[0,2]]); F.J=0.; dy[m]=(y1-b[m][:,1])*g[m] if J else y1-F.y(b[m][:,[0,2]]); e=np.zeros_like(b); e[:,0]=d[:,0]; e[:,2]=d[:,1]; e[:,1]=dy; sk[k]=e; O[k]=(U,L,B,sp)
    for k in NAMES: s['m'].pop(k,None)
    s['m'].update(sk); mp=[k for k in s['m']]
    # 口の中と線
    V=[];T=[];UV=[];M={k:[] for k in mp}; o=0; cell=list(PARTS)+['line']; p3=lambda q,d:np.c_[q[:,0],F.y(q)-d+(1. if F.J and d<0 else 0),q[:,1]]
    def band(name,rest,get,depth,rev):
        nonlocal o
        R=7 if name!='line' else 2; fill=lambda c:np.vstack([p3(c[0]*(1-t)+c[1]*t,depth) for t in np.linspace(0,1,R)]); r=fill(rest); V.append(r); n=N; f=np.array([t for j in range(R-1) for i in range(n-1) for t in ((j*n+i,j*n+i+1,j*n+n+i+1),(j*n+i,j*n+n+i+1,j*n+n+i))]); 
        fl=np.cross(np.array([0,0,0.]),[0,0,1.]); T.append((f[:,::-1] if rev else f)+o); o+=len(r); UV.append(np.tile([(cell.index(name)+.5)/8,.5],(len(r),1)))
        for k in mp: (setattr(F,'J',O[k][3].get('jaw',0.)) if k in O else None); M[k].append(fill(get(k))-r if k in O else np.zeros_like(r)); F.J=0.
    for k,(dep,_) in PARTS.items():
        shut=(se,se-[0,.01])
        def get(e,k=k):
            U,L,B,_=O[e]
            if k=='dark':   # 奥の面は、斜めから穴の縁が見えないよう一回り広げる
                c=(U.mean(0)+L.mean(0))/2; g=float(np.clip(np.abs(U-L).max()/6,0,1)); wd=lambda C:C+g*np.c_[np.sign(C[:,0]-c[0])*np.minimum(np.abs(C[:,0]-c[0])*.6,5.),np.sign(C[:,1]-c[1])*np.minimum(np.abs(C[:,1]-c[1])*.4,2.5)]; return wd(U),wd(L)
            if k in B: return B[k]
            return U*.5+L*.5,U*.5+L*.5-[0,.01]
        band(k,shut,get,dep,False)
    tp=np.linspace(0,1,N); fat=lambda w0:w0*(.55+.45*np.sin(np.pi*tp)); cw=closed[0]*(1.0+.5*np.abs(2*tp-1)**3)*ss(0,.03,tp)*ss(1,.97,tp)
    def rib(e):
        if e is None: return ribbon(F,se,se,cw,cw*.6)
        U,L,B,sp=O[e]; a=float(np.clip(np.abs(U-L).max()/6,0,1)); return ribbon(F,U,L,cw*(1-a)+a*opened[0],cw*.6*(1-a)+a*opened[1])
    r=rib(None)
    for i,rev in ((0,True),(2,False)): band('line',r[i:i+2],lambda e,i=i:rib(e)[i:i+2],-OUT,rev)
    im=np.zeros((16,128,3),'uint8')
    for i,c in enumerate([PARTS[k][1] for k in PARTS]+[LINE]): im[:,i*16:(i+1)*16]=[int(c[j:j+2],16) for j in (1,3,5)]
    v=np.vstack(V); f=np.vstack(T); 
    P['mouth']=dict(v=v,f=f,uv=np.vstack(UV),m={k:np.vstack(M[k]) for k in mp},tex=Image.fromarray(im)); P['mouth']['own']=True; P['mface']=F; return F
def brows(P,specs,shape):
    """眉の絵と面ができたあと(paint)に呼ぶ"""
    F=P['mface']; b=P['brow']
    bv=P['brow']['v']; q=bv[:,[0,2]]   # 眉：設定画でなぞった線（本人の右 R、左 L）へ、今の眉の中心線を動かす
    for k,sp in specs.items():
        if 'brow' not in sp: continue
        e=np.zeros_like(bv)
        c0,c1=sp['brow'],sp.get('brow_l',sp['brow'])
        for sg,c in ((-1,c1),(1,c0)) if sp.get('mirror') else ((-1,c0),(1,c1)):   # brow=本人の右の眉。左は brow_l があればなぞり、なければ左右対称
            on=lambda c:(lambda t:t[np.abs(t[:,0])<64])(F.onto(res(c,40),sp.get('q_brow',sp.get('q')),-1.)); t=res(c,40) if np.abs(np.array(c)).max()<200 else on(c)   # 絵の画素でなく、頭の座標で書いた線はそのまま使う
            if len(t)<5: print('眉の線が面に当たらない',k,sg,c); continue
            t=t[np.argsort(np.abs(t[:,0]))]; m=np.flatnonzero(bv[:,0]*sg>0); a=np.abs(q[m,0]); at,az=np.abs(t[:,0]),t[:,1]; n=np.array(shape,float); a_=np.clip(a,n[0,0],n[-1,0]); cz=np.interp(a_,n[:,0],n[:,1])
            c2=np.polyfit(at,az,2 if at[-1]-at[0]>16 else 1); u_=np.clip((a_-n[0,0])/(n[-1,0]-n[0,0]),0,1); to=at[0]+u_*(at[-1]-at[0]); tz=np.polyval(c2,to); print('眉',k,sg,at[[0,-1]].round(),az[[0,len(az)//2,-1]].round())   # 眉頭と眉尻も、設定画の位置へ動かす
            wd=sp.get('brow_w',1.); e[m,0]=sg*(to-a_); e[m,2]=tz-cz+(q[m,1]-cz)*(np.interp(u_,[0,.15,.4,1.],[.55*wd,wd,wd,sp['brow_t']] if 'brow_t' in sp else [wd,wd,wd+(1-wd)/7,1.])-1); nq=q[m]+e[m][:,[0,2]]; e[m,1]=F.y(nq)-F.y(q[m])
        P['brow']['m'][k]=e

FXBOX=(-66.,66.,0.,104.)
def fx(P,out,slash=1.,blush=(58.,84.,50.),marks=(),n=768):
    """顔の上に重ねる絵：赤面(R=下地,G=斜線)、涙や汗(B=白,A=輪郭)。marks=[(種類,点,太さ,q)] は設定画の画素"""
    from PIL import ImageDraw; F=P['mface']; x0,x1,z0,z1=FXBOX; k=n/(x1-x0); h=int((z1-z0)*k); ss_=3; X,Z=np.meshgrid(x0+(np.arange(n)+.5)/k,z1-(np.arange(h)+.5)/k); lo,hi,w=blush; mid=(lo+hi)/2; a=np.abs(X)
    zc=mid-5.*np.exp(-(X/9)**2); band=np.exp(-((Z-zc)/((hi-lo)*.42))**4)*ss(w+12,w-8,a); R=band*(.55+.45*np.exp(-((a-36)/20)**2)); u=(X*slash*.75+Z*.66)/3.1; G=np.clip((np.abs(u-np.round(u))*-1+.17)*9,0,1)*band*ss(lo+1,lo+5,Z)*ss(hi+2,hi-4,Z)*(.35+.65*np.exp(-((a-34)/17)**2))
    def lay_(grow):
        m=Image.new('L',(n*ss_,h*ss_)); d=ImageDraw.Draw(m); px=lambda q:[((x-x0)*k*ss_,(z1-z)*k*ss_) for x,z in q]
        for kind,pts,wd,q in marks:
            c=res(F.onto(res(pts,40) if kind!='fill' else np.array(pts,float),q,-1.),60) if kind!='fill' else F.onto(np.array(pts,float),q,-1.)
            if kind=='fill': d.polygon(px(res(np.vstack([c,c[:1]]),60)),fill=255); r=grow*k*ss_; [d.ellipse([x-r,y-r,x+r,y+r],fill=255) for x,y in px(res(np.vstack([c,c[:1]]),200))] if grow>0 else None
            else: r=(wd/2+grow)*k*ss_; [d.ellipse([x-r,y-r,x+r,y+r],fill=255) for x,y in px(res(c,300))]
        return np.asarray(m.resize((n,h),Image.LANCZOS),float)/255
    B,A=lay_(0.),lay_(.75); im=np.dstack([R,G,B,np.maximum(A,.004)])*255; Image.fromarray(im.clip(0,255).astype('uint8'),'RGBA').save(out+'_ffx.png')
    gx,gz=np.meshgrid(np.linspace(x0,x1,45),np.linspace(z0,z1,37)); q=np.stack([gx.ravel(),gz.ravel()],1); y=F.y(np.c_[np.clip(q[:,0],-60,60),np.clip(q[:,1],0,150)])-np.maximum(np.abs(q[:,0])-60,0)*2.2; v=np.c_[q[:,0],y+.9,q[:,1]]; f=np.array([t for i in range(36) for j in range(44) for s in (i*45+j,) for t in ((s,s+46,s+1),(s,s+45,s+46))]); P['fx']=dict(v=v,f=f,uv=np.stack([(q[:,0]-x0)/(x1-x0),(z1-q[:,1])/(z1-z0)],1),m={k_:np.zeros_like(v) for k_ in P['skin']['m']})
def fx_show(out,b,t):
    """確認描画用。ゲームでは char_face_fx.gdshader が同じ重ね方をする"""
    a=np.asarray(Image.open(out+'_ffx.png').convert('RGBA'),float)/255; R,G,B,A=np.moveaxis(a,-1,0); A=np.where(A<.01,0,A)
    al=b*R*.34; col=np.ones(a.shape[:2]+(3,))*np.array([240,110,84.]); g=b*G*.55; al2=al+g*(1-al); col=np.where((al2>0)[...,None],(col*al[...,None]+np.array([222,92,74.])*(g*(1-al))[...,None])/np.maximum(al2,1e-4)[...,None],col)
    for m,c in ((A*t*.55,(120,96,110)),(B*t,(255,255,255))): n=m+al2*(1-m); col=(np.array(c,float)*m[...,None]+col*(al2*(1-m))[...,None])/np.maximum(n,1e-4)[...,None]; al2=n
    Image.fromarray(np.dstack([col,al2*255]).clip(0,255).astype('uint8')).save(out+'_ffx_x.png')
