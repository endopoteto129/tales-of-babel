# 目。顔の面と同じ丸みの面に、白目と瞳の絵、まつ毛の絵を重ねて貼る（どの向きでも形は同じ。すき間、段差、はみ出しが出ない）
# 形は設定画の正面から測った（単位は頭。x=本人の左、あご先 z=0）
import numpy as np; from PIL import Image,ImageDraw
from scipy.interpolate import PchipInterpolator as PI, splprep, splev
BOX=(12.,76.,68.,126.)     # 絵の範囲 x0,x1,z0,z1
LASH=[(24.6,100.6,.6),(26.5,104.6,2.8),(31,109.0,4.6),(37,111.6,5.4),(43,111.9,5.6),(50,109.6,5.8),(56.5,105.0,6.2),(61.5,98.6,6.2),(63.0,94.2,4.8),(62.2,90.0,2.8),(60.6,86.0,.4)]   # まつ毛の中心線と太さ
OPEN=[(26.2,101),(26.6,92),(29.5,83.5),(34,79.2),(40,77.6),(47,78.6),(54,81.8),(59.5,87.2),(62.4,93),(61,99),(56,105),(50,109.5),(43,112),(37,111.6),(31,109),(27.5,105)]   # 開いた目の形
FOLD=[(24,113.6,.5),(29,117.4,1.1),(35,119.6,1.3),(42,120.2,1.1),(48,119.4,.4)]
IRIS=(39.8,93.9,10.6,15.0); HI=(-2.6,8.0,2.9,3.6)
CORE=[(24,92),(26,103),(33,111),(43,114),(53,110),(62,100),(65,92),(60,85),(50,78),(40,75.5),(30,79)]
COL=dict(base='#7a4128',lo='#c67a42',glow='#e0a05c',up='#33191a',pup='#1c0f10',rim='#2a1412',lash='#1a0f10',fold='#b0694c',shade='#b9a3b4')
XR=(24,63); LOP=[(24.6,98),(26.6,92),(29.5,83.5),(34,79.2),(40,77.6),(47,78.6),(54,81.8),(59.5,87.2),(63,94)]   # 目の横の範囲と、下まぶたの線
SHUT=(42,82.5); ARCH=(43,96); MID=(43,95); GRID=(8,78)   # 閉じた目の底、笑い目の頂点、目の中心、張り直す面の横の範囲
SHK=(.010,.010)   # 閉じた目の反り(目がしら側, 目じり側)
SPIKE={}   # 閉じた目や細めた目にだけ出る、まつ毛のとげ 名前:[三角形の3点(x,z)…]。ふだんは点につぶれていて見えない
FLICK=[]   # 目じりのはね（リリカなど。[(x,z,太さ)…] の並び）
RAD=26.   # 目のまわりを平らな丸みへ直す広さ
LID={}   # 表情ごとのまぶた 名前:(上まぶたの下げ量(x)->, 下まぶたの上げ量, まつ毛の太さの倍率)
IOFF={}   # 表情ごとの、瞳の上下のずれ 名前:(本人の左, 右)
UPN=(150,180)   # まつ毛の線(240点)のうち、上まぶたとして使う点の数
UNDER=False   # 下まぶたの線は、上まぶたの動きに付いていかせず、下まぶたと一緒に動かす
DEPTH=([0,14,25,40,55,62,70,80,95],[84,83.4,82,77.5,66,58.5,48,33,10])   # 目の面の前後（|x| -> y）
LOW=False   # ゲーム用に面を減らす
RISE=None   # 目の面に足す前後の直し (|x|,z)->y（ライガ: 眉の下を目より前に出す）
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def curve(q,n=160,close=False):
    q=np.array(q,float); q=np.vstack([q,q[:1]]) if close else q; t,_=splprep(q[:,:2].T,s=0,per=close); return np.array(splev(np.linspace(0,1,n),t)).T
def brush(q,n=240):
    q=np.array(q,float); t,u=splprep(q[:,:2].T,s=0); r=np.linspace(0,1,n); return np.array(splev(r,t)).T,np.maximum(PI(u,q[:,2])(r),.1)
def shown(P,expr,out,n=1024,size=(1.,1.)):
    """確認描画用。表情で動いたまぶたの中に、つぶれていない瞳を描き直す（ゲームではシェーダーが同じことをする）"""
    k=n/(BOX[1]-BOX[0]); h=int((BOX[3]-BOX[2])*k); a0=np.asarray(Image.open(out+'_feye.png').convert('RGBA').resize((n,h),Image.LANCZOS),float); ir=np.asarray(Image.open(out+'_firis.png').convert('RGBA'),float); from scipy.ndimage import map_coordinates as mc
    X,Z=np.meshgrid(BOX[0]+(np.arange(n)+.5)/k,BOX[3]-(np.arange(h)+.5)/k); g=(21,19) if LOW else (33,29); DZ=lambda n:sum(w*P[n]['m'][e][:,2] for e,w in expr.items() if e in P[n]['m']); fit=lambda d:np.zeros(g) if np.isscalar(d) else d.reshape(g[1],g[0]).T; ZN={q:Z+mc(fit(DZ('eye'+q)),[(X-BOX[0])/(BOX[1]-BOX[0])*(g[0]-1),(Z-BOX[2])/(BOX[3]-BOX[2])*(g[1]-1)],order=1) for q in 'LR'}
    for side,sg in (('L',1),('R',-1)):
        Zn=ZN[side]; x=sg*(X-IRIS[0])/IRIS[2]/size[0]; y=(Zn-IRIS[1]-sum(w*IOFF[e][0 if sg>0 else 1] for e,w in expr.items() if e in IOFF))/IRIS[3]/size[1]; c=np.stack([mc(ir[...,i],[(1.2-y)*160-.5,(x+1.2)*160-.5],order=1) for i in range(4)],-1); w=c[...,3:]/255; Image.fromarray(np.dstack([a0[...,:3]*(1-w)+c[...,:3]*w,a0[...,3]]).clip(0,255).astype('uint8')).save(out+'_feye%s_x.png'%side)
def paint(out,n=1024):
    """左右それぞれの絵。光は左右とも画面の同じ側に入る"""
    k=n/(BOX[1]-BOX[0]); h=int((BOX[3]-BOX[2])*k); ssn=3; px=lambda q:[((x-BOX[0])*k*ssn,(BOX[3]-z)*k*ssn) for x,z in q]
    def poly(q): m=Image.new('L',(n*ssn,h*ssn)); ImageDraw.Draw(m).polygon(px(q),fill=255); return np.asarray(m.resize((n,h),Image.LANCZOS),float)/255
    def stroke(Q): m=Image.new('L',(n*ssn,h*ssn)); d=ImageDraw.Draw(m); c,w=brush(Q); [d.ellipse([x-r,y-r,x+r,y+r],fill=255) for (x,y),r in zip(px(c),w*k*ssn/2)]; return np.asarray(m.resize((n,h),Image.LANCZOS),float)/255
    X,Z=np.meshgrid(BOX[0]+(np.arange(n)+.5)/k,BOX[3]-(np.arange(h)+.5)/k); rgb=lambda s:np.array([int(s[i:i+2],16) for i in (1,3,5)],float); op=poly(curve(OPEN,300,True)); la=np.maximum.reduce([stroke(q) for q in [LASH]+FLICK]); fo=stroke(FOLD); c,w=brush(LASH); up=np.interp(X,c[:UPN[1],0],c[:UPN[1],1])
    for side,sg in (('L',1),('R',-1)):
        a=np.empty((h,n,3)); a[:]=rgb('#fffaf5'); mix=lambda a,q,t:a+(rgb(q)-a)*np.clip(t,0,1)[...,None]; a=mix(a,COL['shade'],.75*ss(9.5,3.5,up-Z))
        x=(X-IRIS[0])/IRIS[2]; y=(Z-IRIS[1])/IRIS[3]; r=np.hypot(x,y); i=np.empty_like(a); i[:]=rgb(COL['base']); i=mix(i,COL['lo'],ss(.0,-.75,y)); i=mix(i,COL['glow'],.75*np.exp(-(x/.5)**2-((y+.62)/.2)**2)); i=mix(i,COL['up'],ss(-.02,.42,y)); i=mix(i,COL['pup'],ss(.44,.38,np.hypot(x,(y-.02)/.95))); i=mix(i,COL['rim'],ss(.76,.90,r))
        a=a+(i-a)*np.clip((1-r)*IRIS[2]*k/2+.5,0,1)[...,None]; a=mix(a,'#ffffff',np.clip((1-np.hypot((X-IRIS[0]-sg*HI[0])/HI[2],(Z-IRIS[1]-HI[1])/HI[3]))*HI[2]*k/2+.5,0,1)); Image.fromarray(np.dstack([a,op*255]).clip(0,255).astype('uint8')).save(out+'_feye%s.png'%side)
    # ゲーム用：白目（開いた形は透明度）と、瞳だけの絵。瞳は位置で貼るので、まぶたを閉じても、視線を動かしてもつぶれない
    a=np.empty((h,n,3)); a[:]=rgb('#fffaf5'); a=mix(a,COL['shade'],.75*ss(9.5,3.5,up-Z)); Image.fromarray(np.dstack([a,op*255]).clip(0,255).astype('uint8')).resize((512,h//2),Image.LANCZOS).save(out+'_feye.png')
    x,y=np.meshgrid((np.arange(384)+.5)/160-1.2,1.2-(np.arange(384)+.5)/160); r=np.hypot(x,y); i=np.empty((384,384,3)); i[:]=rgb(COL['base']); i=mix(i,COL['lo'],ss(.0,-.75,y)); i=mix(i,COL['glow'],.75*np.exp(-(x/.5)**2-((y+.62)/.2)**2)); i=mix(i,COL['up'],ss(-.02,.42,y)); i=mix(i,COL['pup'],ss(.44,.38,np.hypot(x,(y-.02)/.95))); i=mix(i,COL['rim'],ss(.76,.90,r))
    i=mix(i,'#ffffff',np.clip((1-np.hypot((x*IRIS[2]-HI[0])/HI[2],(y*IRIS[3]-HI[1])/HI[3]))*22+.5,0,1)); Image.fromarray(np.dstack([i,np.clip((1-r)*80+.5,0,1)*255]).clip(0,255).astype('uint8')).save(out+'_firis.png')
    g=np.empty((h,n,3)); g[:]=rgb(COL['fold']); g=g+(rgb(COL['lash'])-g)*np.clip(la*4,0,1)[...,None]; Image.fromarray(np.dstack([g,np.maximum(la,fo*.8)*255]).clip(0,255).astype('uint8')).save(out+'_flash.png')
def surface(v):
    """目のまわりの、くぼみのない丸み y(|x|,z)"""
    x=np.abs(v[:,0]); r=np.hypot((x-MID[0])/26,(v[:,2]-MID[1])/26); k=(r>.92)&(r<1.35)&(v[:,1]>25); F=lambda x,z:np.stack([np.ones_like(x),x,z,x*x,x*z,z*z],-1); q=np.linalg.lstsq(F(x[k],v[k,2]),v[k,1],rcond=None)[0]; c=MID[0]*np.ones(1)
    G=PI(*DEPTH); return lambda x,z:G(np.clip(np.abs(x),0,95))+F(np.full(np.shape(z),float(MID[0])),np.asarray(z,float))@q-F(c,np.array([float(MID[1])]))@q+(RISE(np.abs(x),np.asarray(z,float)) if RISE else 0.)   # 左右の丸みは、設定画の横顔で見える目の前後に合わせる
def inside(q,p):
    a,b=q,np.roll(q,-1,0); x,z=p[:,:1],p[:,1:]; c=(a[None,:,1]>z)!=(b[None,:,1]>z); return ((c&(x<(b[None,:,0]-a[None,:,0])*(z-a[None,:,1])/np.where(a[:,1]==b[:,1],1e-9,b[:,1]-a[:,1])[None]+a[None,:,0])).sum(1)%2)==1
PUSH={}   # 表情の時だけ、目の外側の面を前へ起こす 名前:量、または (本人の左,右)（斜めから見た奥の目が、設定画のようにつぶれず見える。正面の見た目は変わらない）
def pushed(k,x,z): p=PUSH[k] if np.isscalar(PUSH[k]) else np.where(x>0,*PUSH[k]); x=np.abs(x); return p*(ss(38,62,x)*ss(88,70,x)-.25*ss(34,20,x)*ss(8,20,x))*ss(52,74,z)*ss(142,122,z)
def push(P,parts=('skin','eyeL','eyeR','lash')):
    for n in parts:
        d=P[n]
        for k in PUSH:
            if k in d['m']: m=d['m'][k]=d['m'][k].copy(); q=d['v']+m; m[:,1]+=pushed(k,q[:,0],q[:,2])*ss(18,36,d['v'][:,1])
def build(P,nrm):
    """まぶたの穴をふさいで一枚の丸い面にし、目とまつ毛の面を重ねる"""
    s=P['skin']; v=s['v'].copy(); x=np.abs(v[:,0]); S=surface(v); core=curve(CORE,120,True); c=core.mean(0); r=np.hypot((x-MID[0])/RAD,(v[:,2]-MID[1])/(RAD-1)); w=ss(1.3,.9,r)*(v[:,1]>25); v[:,1]+=(S(x,v[:,2])-v[:,1])*w; s['m']={k:m*0. if k in ('blink','joy','eangry','esad','wide') else m for k,m in s['m'].items()}
    hit=(inside(core,np.stack([x,v[:,2]],1)))&(v[:,1]>25); f=s['f'][~hit[s['f']].any(1)]; big=c+(core-c)*1.28; gx,gz=np.meshgrid(np.linspace(*GRID,57),np.linspace(62,126,53)); g=np.stack([gx.ravel(),gz.ravel()],1); n0=57; q=np.array([(i*n0+j,i*n0+j+1,(i+1)*n0+j+1) for i in range(52) for j in range(56)]+[(i*n0+j,(i+1)*n0+j+1,(i+1)*n0+j) for i in range(52) for j in range(56)]); ok=inside(big,g); q=q[ok[q].all(1)]; use=np.unique(q); mp=np.full(len(g),-1); mp[use]=np.arange(len(use)); q=mp[q]; g=g[use]
    V=[v];F=[f];U=[s['uv']]; u=s['uv'][np.argmin(np.hypot(s['v'][:,0]-44,s['v'][:,2]-70)+(s['v'][:,1]<40)*99)]; o=len(v)
    for sg in (1,-1):
        p=np.stack([sg*g[:,0],S(g[:,0],g[:,1])-.5,g[:,1]],1); t=q; cr=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])[:,1].sum(); V.append(p); F.append((t if cr>0 else t[:,::-1])+o); U.append(np.repeat(u[None],len(p),0)); o+=len(p)
    N=len(np.vstack(V))-len(v); s.update(v=np.vstack(V),f=np.vstack(F),uv=np.vstack(U),m={k:np.vstack([m,np.zeros((N,3))]) for k,m in s['m'].items()})
    lc,_=brush(LASH); up=lambda a:np.interp(a,lc[:UPN[0],0],lc[:UPN[0],1]); low=lambda a:SHUT[1]+np.where(a<SHUT[0],*SHK)*(a-SHUT[0])**2; arch=lambda a:ARCH[1]-.022*(a-ARCH[0])**2
    n,m=(21,19) if LOW else (33,29); gx,gz=np.meshgrid(np.linspace(BOX[0],BOX[1],n),np.linspace(BOX[2],BOX[3],m)); gx,gz=gx.ravel(),gz.ravel(); T=np.array([t for i in range(m-1) for j in range(n-1) for a in (i*n+j,) for t in ((a,a+1,a+n+1),(a,a+n+1,a+n))]); uv=np.stack([(gx-BOX[0])/(BOX[1]-BOX[0]),(BOX[3]-gz)/(BOX[3]-BOX[2])],1); z={k:np.zeros((len(gx),3)) for k in s['m']}
    def patch(sg,lift,mv):
        p=np.stack([sg*gx,S(gx,gz)+lift,gz],1); e={k:a.copy() for k,a in z.items()}
        for k,f in mv.items(): nz=f(gx,gz); e[k]=np.stack([gx*0,S(gx,nz)-S(gx,gz),nz-gz],1)
        cr=np.cross(p[T[:,1]]-p[T[:,0]],p[T[:,2]]-p[T[:,0]])[:,1].sum(); return dict(v=p,f=T if cr>0 else T[:,::-1],uv=uv,m=e)
    cl=lambda a:np.clip(a,*XR); LO=lambda a:np.interp(a,*np.array(LOP,float).T)   # 下まぶた
    lid=lambda U,L=LO:(lambda a,b:L(a)+(b-LO(a))*np.maximum(U(a)-L(a),.02)/np.maximum(up(a)-LO(a),4.))   # 上まぶた U と下まぶた L の間へ絵を縮める
    UP=dict(blink=low,joy=arch,wide=lambda a:up(a)+2.6,eangry=lambda a:up(a)-13*ss(56,26,a)-2.,esad=lambda a:up(a)-11*ss(32,62,a)-1.5); DN=dict(wide=lambda a:LO(a)-1.,eangry=lambda a:LO(a)+2.5,esad=lambda a:LO(a)+1.)
    shut=lambda t:lambda a,b:t(a)+(b-t(a))*.03
    E={k:shut(f) if k in ('blink','joy') else lid(f,DN[k]) for k,f in UP.items()}; thin=lambda t:np.where(t<0,np.maximum(t,-4.)*.55,t*.8); M={k:((lambda a,b,f=f:f(cl(a))+thin(b-up(cl(a)))) if k in ('blink','joy') else (lambda a,b,f=f:b+f(cl(a))-up(cl(a)))) for k,f in UP.items()}   # 閉じた目は、目じりの縦の線をたたんで細くする
    for k,(dn,lw,th) in LID.items():
        if lw is None: E[k]=shut(dn); M[k]=(lambda a,b,f=dn,th=th:f(cl(a))+thin(b-up(cl(a)))*(th(cl(a)) if callable(th) else th)); z[k]=np.zeros((len(gx),3)); s['m'].setdefault(k,np.zeros_like(s['v'])); continue   # 閉じた目
        f=(lambda a,dn=dn:up(a)-(dn(a) if callable(dn) else dn*(up(a)-low(a)))); E[k]=lid(f,lambda a,lw=lw:LO(a)+(lw(a) if callable(lw) else lw)); M[k]=(lambda a,b,f=f,th=th:f(cl(a))+(b-up(cl(a)))*np.where(b>up(cl(a)),th,1.)); z[k]=np.zeros((len(gx),3)); s['m'].setdefault(k,np.zeros_like(s['v']))
    if UNDER:
        kt=lambda a,b:np.clip((b-LO(cl(a))-.5)/np.maximum(up(cl(a))-LO(cl(a))-2.,2.),0,1)
        for k in M:
            lo=DN[k] if k in DN else (lambda a,lw=(LID[k][1] if k in LID else None):LO(a)+(lw(a) if callable(lw) else lw)) if k in LID and LID[k][1] is not None else None
            if lo is not None: M[k]=(lambda a,b,f=M[k],lo=lo:b+(f(a,b)-b)*kt(a,b)+(lo(cl(a))-LO(cl(a)))*(1-kt(a,b)))
    P['eyeL']=patch(1,.45,E); P['eyeR']=patch(-1,.45,E); A,B=patch(1,.9,M),patch(-1,.9,M); k=len(A['v']); P['lash']=dict(v=np.vstack([A['v'],B['v']]),f=np.vstack([A['f'],B['f']+k]),uv=np.vstack([uv,uv]),m={a:np.vstack([A['m'][a],B['m'][a]]) for a in s['m']})
    L=P['lash']; u0=brush(LASH)[0][130]; u0=[(u0[0]-BOX[0])/(BOX[1]-BOX[0]),(BOX[3]-u0[1])/(BOX[3]-BOX[2])]
    for e,tr in SPIKE.items():
        for sg in (1,-1):
            for t in tr:
                t=np.array(t,float); at=lambda q:np.stack([sg*q[:,0],S(q[:,0],q[:,1])+2.2,q[:,1]],1); o=len(L['v']); b=np.repeat(at(t[:1]),3,0); c=at(t); d=np.cross(c[1]-c[0],c[2]-c[0])[1]; L['v']=np.vstack([L['v'],b]); L['uv']=np.vstack([L['uv'],[u0]*3]); L['f']=np.vstack([L['f'],[(o,o+1,o+2) if d>0 else (o,o+2,o+1)]])
                for k in L['m']: L['m'][k]=np.vstack([L['m'][k],c-b if k==e else b*0])
    for k in ('line','white','iris','high'): P.pop(k,None)
    print('目の面の前後',[(a,round(float(S(np.array([a*1.]),np.array([95.]))[0]),1)) for a in (15,25,40,55,65)]); return P
