# 新しいレンの体と服。設定画 concept/02_ren.png の全身三面図を方眼にのせて読み取った輪郭（正面=左右、横=前後）から立体を起こし、しわや縫い目の絵も設定画から写す
# 単位：x=本人の左+, y=前+, z=靴底から上+。あご先は x=0, z=812（頭の単位を HS で割った大きさ）。設定画の立ち姿のまま作るので、胴の中心は CX
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); _3=os.path.abspath(_h+'/../../../../3d/art_src/models'); sys.path+=[p for p in (_3+'/ren56',_3) if p not in sys.path]
import numpy as np
from cloth import *
from facetex import smooth
from PIL import Image
from scipy import ndimage as N
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes
HS=2.01; HOFF=np.array([0,-8.,812.]); CX=11.5; T='/tmp/r2/t_'; K=2.11/HS
I=interp; SKIN='#ffd9b4'; GOLDC='#e0a04e'; st=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((np.asarray(x,float)-a)/(b-a),0,1)); hx=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)
GAME=False; REST=False; LOD=1.; BAKE=True   # REST=骨入れ用の、左右対称の基本姿勢で作る。LOD=面の細かさの倍率。BAKE=絵を描くか（絵は必ず立ち姿、細かさ1で描く）
_sheet=sheet; _n=lambda n,lo=4:max(int(round((n-1)*LOD))+1,min(n,lo))
def sheet(name,fn,nu,nv,*a,**k): return _sheet(name,fn,_n(nu,7),_n(nv),*a,**k)
def rec(rows,x):
    """輪切りの左右の中心を、x(高さ) へそろえる"""
    if not REST: return rows
    o=[]
    for r in rows: (a,za),(b,zb)=r[0],r[1]; d=x((za+zb)/2)-(a+b)/2; o.append(((a+d,za),(b+d,zb),*r[2:]))
    return o
def shift(P,dx):
    """基本姿勢では、胴の中心を 0 へ戻す"""
    if REST:
        for p in P: p.v=p.v+[dx,0,0]
    return P
LX=lambda m:(lambda z:m*np.interp(z,[150,342,553],[72,51,31]))   # 基本姿勢の脚の中心
# ---- 立体：輪切りの列 [(左端x,z),(右端x,z),後ろy,前y] を通る筒
def loft(name,rows,mat,nu=32,nv=30,p=2.2,ol=1.,back=None,th=1.8,off=None):
    nu,nv=_n(nu+1,9)-1,_n(nv)
    r=np.array([[a[0],a[1],b[0],b[1],y0,y1] for a,b,y0,y1 in rows],float); c=np.stack([(r[:,0]+r[:,2])/2,(r[:,4]+r[:,5])/2,(r[:,1]+r[:,3])/2],1); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1)+.01)]; t/=t[-1]
    q=PchipInterpolator(t,r)(np.linspace(0,1,nv)); pp=np.broadcast_to(p,(nv,)) if np.ndim(p)==0 else np.interp(np.linspace(0,1,nv),t,p)
    def f(u,v):
        i=int(round(v*(nv-1))); a=2*np.pi*u+np.pi; s,k=np.sin(a),np.cos(a); m=(abs(s)**pp[i]+abs(k)**pp[i])**(-1/pp[i]); s*=m; k*=m; xl,zl,xr,zr,yb,yf=q[i]
        o=np.array([(xl+xr)/2+s*(xr-xl)/2,(yb+yf)/2+k*(yf-yb)/2,(zl+zr)/2+s*(zr-zl)/2]); return o if off is None else o+np.array(off(a,v,o))
    cen=np.repeat(PchipInterpolator(t,c)(np.linspace(0,1,nv)),nu+1,0); return _sheet(name,f,nu+1,nv,mat,back,th,closed=True,ol=ol,out=lambda V:cen if len(V)==len(cen) else V*0)
# ---- 絵：設定画の色を「地、影、濃い影」に分け、面の向きに合う方向の絵から写す
ART=None; UP=4
PAL=dict(navy=[(62,50,72),(36,29,36)],gold=[(236,164,80),(176,110,50)],red=[(160,51,56),(80,27,33),(214,84,70)],cream=[(250,222,186),(188,144,120)],skin=[(255,208,156),(202,118,86)],brown=[(90,58,48),(47,31,31)],tan=[(138,89,65),(104,66,52)],paper=[(255,240,222),(255,255,255)],ink=[(18,13,15)],rim=[(178,122,106)])
FAM=dict(navy=('navy','gold'),red=('red',),cream=('cream',),brown=('brown',),boot=('brown','gold'),tan=('tan',))
def art():
    global ART
    if ART is None: im=Image.open(_h+'/../../concept/02_ren.png').convert('RGB').crop((0,140,1130,941)); ART=np.asarray(im.resize((im.width*UP,im.height*UP),Image.LANCZOS),np.int16)
    return ART
def tone(fam,box):
    """box の範囲の色分け。その布の色でない所（手前の腕や背景）は -1"""
    A=art()[box[1]:box[3],box[0]:box[2]].astype('f4'); best=np.full(A.shape[:2],1e9,'f4'); o=np.full(A.shape[:2],-1); own=FAM[fam]; k=0
    for n,cs in PAL.items():
        for i,c in enumerate(cs):
            d=((A-np.array(c,'f4'))**2*np.array([1,1.4,1.],'f4')).sum(-1); m=d<best; best[m]=d[m]
            o[m]=(own.index(n)*3+i if n in own else (0 if fam in('cream','tan') else 1) if n=='ink' else 0 if n=='rim' else -1)
    return o
PX=dict(front=lambda x,y:275+x/K,side=lambda x,y:648+(y-35.3)/K,back=lambda x,y:978+x/K); DIR=dict(front=(0,1,0),side=(-1,0,0),sidel=(1,0,0),back=(0,-1,0))
def edge(P,ol=.8):
    '''布のふちにも線が出るように、ふちの帯の向きを外側へそろえる'''
    G=P[0].grid; L=[G[:,0]-G[:,1],G[:,-1]-G[:,-2],G[0]-G[1],G[-1]-G[-2]]; R=[p for p in P if p.name.endswith('_rim')]
    for p,l in zip(R,L[-len(R):]): p.n=np.tile(U(l),(2,1)); p.ol=ol
    return P
def bake(tex,G,fam,cols,size=(512,512),views=('front','side','sidel','back'),sh={},keep=None,blur=1.8,clean=260,fix=None):
    """G=格子(縦,横,3)。sh=方向ごとの絵のずらし(x,z)。cols=色分けの番号ごとの塗り色"""
    if not BAKE: return
    W,H=size; nv,nu=G.shape[:2]; vv,uu=np.meshgrid((np.arange(H)+.5)/H*(nv-1),(np.arange(W)+.5)/W*(nu-1),indexing='ij'); Pp=np.stack([N.map_coordinates(G[...,k],[vv,uu],order=1) for k in range(3)],-1)
    n=np.cross(np.gradient(G,axis=1),np.gradient(G,axis=0)); n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9); c=G.mean((0,1)) if keep is None else np.array(keep)
    if ((G-G.mean(1,keepdims=True))*n).sum()<0: n=-n
    if keep is not None and n.reshape(-1,3).mean(0)@c<0: n=-n
    n=np.stack([N.map_coordinates(n[...,k],[vv,uu],order=1) for k in range(3)],-1); S=np.zeros((9,H,W),'f4'); S[0]=.02
    for v in views:
        a='side' if v=='sidel' else v; dx,dz=sh.get(v,(0,0)); X=(PX[a](Pp[...,0]+(dx if a!='side' else 0),Pp[...,1]+(dx if a=='side' else 0)))*UP; Y=(151.5-140+(812-Pp[...,2]-dz)/K)*UP; b=[int(max(X.min()-9,0)),int(max(Y.min()-9,0)),int(X.max()+9),int(Y.max()+9)]; L=tone(fam,b); w=np.clip(n@np.array(DIR[v],float),0,1)**3
        for k in np.unique(L[L>=0]): S[k]+=N.map_coordinates(N.gaussian_filter((L==k).astype('f4'),blur),[Y-b[1],X-b[0]],order=1)*w
    S=np.stack([N.gaussian_filter(q,1.2,mode=('nearest','wrap')) for q in S]); L=S.argmax(0)
    for k in range(9):   # 細かなごみを消す
        l,m=N.label(L==k); z=np.bincount(l.ravel()); bad=np.isin(l,np.nonzero(z<clean)[0])&(l>0); L[bad]=0 if k else L[bad]
    if fix: L=fix(L,Pp,n)
    C=np.zeros((9,3)); [C.__setitem__(k,hx(c)) for k,c in cols.items()]; I=np.stack([N.gaussian_filter((L==k).astype('f4'),.7) for k in range(9)],-1)@C; Image.fromarray(I.clip(0,255).astype('uint8')).save(T+tex+'.png')
CN={0:'#3e3450',1:'#28202f',3:GOLDC,4:'#b5783a'}; CR={0:'#a8343c',1:'#651f2a',2:'#c2493f'}; CC={2:'#2c1d1a',0:'#f6dcba',1:'#cba184'}; CP={0:'#5e3e33',1:'#38241f'}; CB={0:'#674234',2:'#875540',1:'#3b2622',3:GOLDC,4:'#b5783a'}; CT={0:'#8d5e47',1:'#6c4637'}
# ---- 首
def neck():
    P=[(12,-14,735,27,25),(10,-12,765,21,22),(5,-11,790,19,20),(2,-10,808,18.5,20),(1,-7.4,819,17.5,22.6),(0,-4.5,831,15.5,24),(0,-4,846,14,23)]; return tube('neck',[(0,)+p[1:] for p in P] if REST else P,'neck',22,9,cap=False,ol=.8)
def skins():
    '''首とひじ下の影（あごの影、折り返した袖の影）'''
    P=neck()
    if not BAKE: return P
    G=P[0].grid; H,W=256,512; v,u=np.meshgrid(np.linspace(0,1,H)*(G.shape[0]-1),np.linspace(0,1,W)*(G.shape[1]-1),indexing='ij'); X,Y,Z=[N.map_coordinates(G[...,k],[v,u],order=1) for k in range(3)]; m=(Z>793+abs(X-1)*.75)|(Y<-9); c=N.gaussian_filter(m.astype(float),1.5)[...,None]; Image.fromarray((hx(SKIN)*(1-c)+hx('#dd9c78')*c).astype('uint8')).save(T+'neck.png')
    v=np.linspace(0,1,H)[:,None]*np.ones((1,W)); u=np.linspace(0,1,W)[None]; m=v<.44+.05*np.cos((u-.3)*6.283); c=N.gaussian_filter(m.astype(float),1.5)[...,None]; Image.fromarray((hx(SKIN)*(1-c)+hx('#dd9c78')*c).astype('uint8')).save(T+'fore.png'); return P
# ---- 胴。輪郭の表 z:(左端, 右端, 後ろ, 前)
def rows(tab,g=0): return [((a-g,z),(b+g,z),c-g,d+g) for z,a,b,c,d in tab]
TOR=[(800,-8,28,-28,8),(785,-24,48,-38,14),(768,-56,78,-52,25),(752,-60,84,-58,33),(735,-58,82,-60,39),(705,-55,77,-60,46),(680,-54,76,-59,50),(650,-54,76,-56,53),(625,-56,78,-53,56),(600,-59,80,-51,58)]
def coat():
    """紺の短い上着：前を開け、すそと前に金の縁どり"""
    t=np.array(TOR); f=PchipInterpolator(t[::-1,0],t[::-1,1:]); R=lambda z:np.interp(z,[600,614,690,733,800],[-11,-10,-4,-1,4]); L=lambda z:np.interp(z,[600,616,690,740,800],[53,52,42,34,24])
    def ang(z,x):
        a,b,_,_=f(z); s=np.clip((x-(a+b)/2)/((b-a)/2),-.97,.97); return np.arcsin(s)
    def g(u,v):
        fr=abs(u-.5)*2; zb=np.interp(fr,[0,.5,.8,1],[600,599,606,615]); z=776+(zb-776)*v; a0,a1=ang(z,L(z)),ang(z,R(z))+2*np.pi; a=a0+(a1-a0)*u; xl,xr,yb,yf=f(z); s,c=np.sin(a),np.cos(a); m=(abs(s)**2.4+abs(c)**2.4)**(-1/2.4); return ((xl+xr)/2+s*m*(xr-xl)/2,(yb+yf)/2+c*m*(yf-yb)/2,z)
    s=sheet('coat',g,65,28,'coat','coatin',2.,ol=1.,out=lambda V:V*[0,0,1]+[CX,-5,0]); bake('coat',s[0].grid,'navy',CN,(1536,768),sh=dict(back=(-9,3)),fix=trim(s[0].grid) if BAKE else None); return shift(edge(s),-CX)
def trim(G):
    """金の縁どりは端からの距離で引き直す（絵から写すと向きの境目で切れるため）"""
    def fix(L,P,n):
        if GAME:   # ゲームではマフラーが動くので、背中に写った影（つながった大きな面と上の方）は消し、しわだけ残す
            b=P[...,1]<-10; l,_=N.label((L==1)&b); z=np.bincount(l.ravel()); L=np.where(b&(L==1)&((P[...,2]>704)|(z[l]>6000)),0,L)
        H,W=L.shape; q=Paint(G,'#000000',(16,16),1); u=(np.arange(W)+.5)/W; v=(np.arange(H)+.5)/H; du=np.minimum(u,1-u)[None]*np.array([q.LU(a) for a in v])[:,None]; dv=(1-v)[:,None]*np.array([q.LV(a) for a in u])[None]; d=np.minimum(du,dv)
        L=np.where((L==3)|(L==4)|((abs(n[...,0])>.6)&(P[...,1]<18)),0,L); L[(d<13.2)&(d>6.8)]=1; L[(d<12.4)&(d>7.6)]=3; L[d<6.8]=np.where(L[d<6.8]==1,1,0); i=np.abs(u-.5)*q.LU(.5); L[:, (i<.55)]=np.where(L[:,(i<.55)]==3,3,1); return L
    return fix
def shirt():
    """生成りのシャツ：帯の上でふくらみ、後ろは外へ出る"""
    t=[(768,-48,70,-47,18),(740,-52,75,-54,34),(705,-50,72,-54,42),(680,-49,71,-53,46),(650,-49,71,-50,49),(618,-48,71,-46,50),(600,-47,71,-44,50),(590,-52,75,-44,55),(581,-55,76,-45,57),(575,-51,73,-46,52)]
    def off(a,v,o): b=float(st(-.12,.30,-np.cos(a))); k=st(588,574,o[2]); return (6*b*k*np.sin(a),-7*b*k*max(-np.cos(a),0)**.4,-27*k*b)
    s=loft('shirt',rows(t),'shirt',56,30,2.4,.9,off=off); bake('shirt',s[0].grid,'cream',CC,(1024,768),sh=dict(back=(-9,0)),fix=lambda L,P,n:np.where(np.arange(len(L))[:,None]>len(L)*.996,2,np.where(P[...,2]>738,0,L))); return shift(edge(s),-CX)
def front(x,z,g=0): # 胴の前の面
    t=np.array(TOR)[::-1]; a,b,c,d=PchipInterpolator(t[:,0],t[:,1:])(z); s=np.clip((x-(a+b)/2)/((b-a)/2),-1,1); return (c+d)/2+(d-c)/2*(1-abs(s)**2.4)**(1/2.4)+g
def lace():
    P=[]; V=np.array([(8,740),(14,724),(20.5,684),(27,724),(31,740)],float)
    v=np.array([(x,front(x,z,-2.6),z) for x,z in V]); P.append(Part('chest',v,[(4,3,1,0),(3,2,1)],'skin',None,np.tile([0,1.,0],(5,1)),0.))
    def cord(l,w,m='lace'): p=np.array(smooth([(x,front(x,z,-2.),z) for x,z in l],5)); P.extend(ribbon('lace',p,np.tile([0,1,.15],(len(p),1)),w,1.6,m,.4))
    cord([(7,738),(12,724),(16.5,707),(20.5,684)],1.1); cord([(32,738),(28.5,724),(24,707),(20.5,684)],1.1)
    cord([(9,716),(20,704),(29,694)],3.); cord([(30,715),(20,704),(12,694)],3.); cord([(8,738),(14,718),(17,712),(22,711.5),(26,716),(30,738)],1.4); return shift(P,-CX)
def collar():
    """マフラーの内側にのぞく、金の縁の立ち襟"""
    def f(u,v): a=.46+(2*np.pi-1.0)*u; c=np.cos(a); w=29+15*v; return (np.sin(a)*w+8,-12+c*(w*.86),772-15*st(.3,.95,c)+(29+15*st(.3,.95,c)+7*st(-.2,.7,-c)+3*st(.2,.9,c))*v)
    s=sheet('collar',f,40,8,'collar','coatin',2.2,ol=.8); q=Paint(s[0].grid,CN[0],(512,128)); q.border(4.6,'blr',GOLDC); BAKE and q.save(T+'collar.png'); return shift(s,-8)
def belt():
    P=[]; a=np.linspace(-1.80,1.80,37); c=lambda t,g=0:np.array([CX+(-9*st(1.45,1.8,abs(t)) if REST else 0)*np.sin(t)+(63.5+g)*np.sin(t)*(abs(np.sin(t))**2.4+abs(np.cos(t))**2.4)**(-1/2.4),2.5+(48+g)*np.cos(t)*(abs(np.sin(t))**2.4+abs(np.cos(t))**2.4)**(-1/2.4),566+1.5*np.cos(t)]); p=np.array([c(t) for t in a]); n=np.stack([np.sin(a)/63,np.cos(a)/48,0*a],1); P+=ribbon('belt',p,n,25,3.,'strap',.9)
    y=c(.25,3.)[1]; ax=U(np.array([1,-.10,0])); an=U(np.array([.10,1,0])); P+=[p for p in boxframe((26,y,571.5),ax,(0,0,1),an,34,30,4.8,3.2,'gold')[:4]]; P+=ribbon('prong',np.array([np.array([26,y,571.5])+ax*k+an*2 for k in (-15,-9,-4.5)]),np.tile(an,(3,1)),[3.6,3.6,2.2],2.,'gold',.5)
    for t in (-.42,.86): q=c(t,3.4); n_=U(np.array([np.sin(t)/63,np.cos(t)/48,0])); P+=ribbon('loop',np.array([q+[0,0,k] for k in (15,0,-15)]),np.tile(n_,(3,1)),7.,1.8,'strap',.6)
    return shift(P,-CX)
# ---- マフラー：向きごとの断面（前、横、後ろ）を結ぶ。前と後ろはV字に下がる
SF=dict(f=[(26,770),(36,781),(44,783),(43,773),(36,763),(43,757),(45,750),(38,735),(24,744)],s=[(44,786),(53,805),(60,805.5),(56,797),(52,789),(68,788),(80,773),(74,767),(54,764)],b=[(-46,794),(-54,814),(-66,810),(-66,800),(-62,790),(-76,788),(-90,768),(-78,736),(-56,748)])
def scarf():
    t=np.r_[0,np.cumsum([1.2,.7,.9,.9,1.,1.4,2.,1.2])]; t/=t[-1]; C={k:PchipInterpolator(t,np.array(v,float)) for k,v in SF.items()}
    def f(u,v):
        a=2*np.pi*u+np.pi; s,c=np.sin(a),np.cos(a); S,F=C['s'](v),C['f' if c>0 else 'b'](v); w=max(np.sqrt((1-abs(s))**2+.006)-.0775,0)**(.86 if c>0 else .8)*.76+.24*abs(c); lo=st(.45,.7,v); X=(-1.5+(1-lo)*0)*(abs(s)) +(11*c if c>0 else -4*c)*0; m=(abs(s)**2.15+abs(c)**2.15)**(-1/2.15); y0=-10
        fo=(1.3*np.sin(a*3+v*8+.6)+.9*np.sin(a*5-v*10+2))*st(.15,.4,v)*st(1.02,.8,v)
        x=s*m*(S[0]+fo)+(0 if REST else -1.5+12*(1-abs(s))*(c>0)*1.); y=y0+(F[0]-y0+np.sign(c)*fo)*abs(c)*m; return (x,y,S[1]+(F[1]-S[1])*w+fo*.8)
    s=sheet('scarf_w',f,81,44,'scarfw',closed=True,out=lambda V:V*[0,0,1]+[0,-12,0]); bake('scarfw',s[0].grid,'red',CR,(1536,640),fix=lambda L,P,n:np.where(L==2,0,L)); P=s
    P+=tail('scarf_a',[(-46,-72,756),(-92,-84,738),(-130,-100,700),(-158,-114,650),(-192,-132,624),(-218,-146,598),(-236,-152,562),(-247,-140,523)],[(-20,-66,742),(-55,-68,690),(-88,-68,650),(-122,-70,619),(-150,-92,600),(-175,-116,572),(-186,-130,548),(-192,-137,518)],1.,13)
    P+=tail('scarf_c',[(-44,-76,748),(-78,-86,680),(-104,-102,625),(-126,-118,598),(-160,-142,550),(-200,-158,500),(-226,-162,440),(-240,-150,400),(-222,-140,363),(-190,-122,322)],[(-12,-68,738),(-38,-60,678),(-68,-62,646),(-92,-65,605),(-102,-67,565),(-124,-99,505),(-139,-100,480),(-146,-94,457),(-166,-95,425),(-184,-113,370),(-189,-121,320)],-1.,0)
    return P
def tail(nm,A,B,sg,notch):
    """二本の端の線（正面と横の絵から読んだ立体の線）の間に張る布"""
    def cur(p): p=np.array(p,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; return PchipInterpolator(t/t[-1],p)
    a,b=cur(A),cur(B); nv=44
    def f(u,v):
        p,q=a(v),b(v); d=q-p; w=np.linalg.norm(d)+1e-6; t=U(a(min(v+.02,1))+b(min(v+.02,1))-a(max(v-.02,0))-b(max(v-.02,0))); n=np.cross(d/w,t); return p+d*u+n*sg*(np.sin(np.pi*u)*w*.10+np.sin(2*np.pi*u+v*5)*w*.06)+np.array([0,0,notch*np.sin(np.pi*u)*st(.8,1,v)])
    g_=f
    if REST: f=lambda u,v:g_(u,v)+np.array([1.5,-20*st(.05,.4,v),0])   # 腕を後ろへ引いても当たらないように離す
    s=sheet(nm,f,17,nv,nm,nm+'_i',1.6,out=lambda V:V*[1,0,1]+[0,60,0],ol=.9); G=s[0].grid
    bake(nm,G,'red',CR,(384,768),('back','side') if nm=='scarf_c' else ('side',),keep=(-.3,-1,0),clean=900,fix=lambda L,P,n:np.where(L==2,0,L)); bake(nm+'_i',G,'red',CR,(384,768),('front',),keep=(0,1,0),clean=900,fix=lambda L,P,n:np.where(L==2,0,L)); return edge(s,.9)
# ---- 脚
LR=[(553,-53,22),(540,-56,22),(520,-61,21),(500,-66,20),(485,-68,17),(470,-70,14),(450,-73,9),(420,-76,3),(400,-78,-2),(370,-80,-9),(342,-81,-16),(332,-86,-18),(322,-91,-20),(310,-90,-21),(300,-89,-21),(290,-91,-25),(272,-98,-35),(258,-103,-36),(240,-105,-39),(215,-106,-38),(203,-116,-40),(197,-117,-45),(184,-113,-54),(172,-109,-48),(162,-106,-56),(150,-104,-60)]
LL=[(553,16,75),(540,16,78),(520,17,81),(500,16,83),(485,14,84),(470,12,85),(450,11,86),(430,13,87),(400,17,86),(370,20,84),(350,23,83),(335,21,87),(322,20,89),(300,27,86),(280,20,82),(272,21,81),(255,25,85),(235,23,89),(217,20,92),(208,21,91),(198,26,88),(186,32,85),(177,28,92),(170,27,89),(162,34,85),(150,38,82)]
SD=[(553,-45,50),(540,-47,52),(515,-53,53),(495,-53,50),(472,-44,47),(456,-50,44),(440,-46,41),(425,-49,39),(400,-50,35),(370,-50,29),(345,-51,25),(323,-63,25),(312,-61,24),(298,-59,19),(278,-62,8),(265,-68,7),(250,-73,6),(238,-71,5),(222,-69,-2),(209,-68,-8),(200,-74,-3),(188,-79,1),(175,-71,-9),(162,-69,-10),(150,-67,-11)]
def leg(m):
    t=LR if m<0 else LL; q=PchipInterpolator([r[0] for r in SD[::-1]],[r[1:] for r in SD[::-1]]); s=loft('leg%d'%m,rec([((a,z),(b,z),*q(z)) for z,a,b in t],LX(m)),'pants%s'%'lr'[m<0],28,64,2.15)
    bake('pants%s'%'lr'[m<0],s[0].grid,'brown',CP,(640,1280),('front','side' if m<0 else 'sidel','back'),sh=dict(back=(-12 if m<0 else -7,0)),fix=lambda L,P,n:np.where((n[...,0]*m>.22)&(P[...,2]>424)&(P[...,1]<30),0,L)); return s
def shoe(L,P,n): return np.where(((L==3)|(L==4))&((P[...,2]<44)&(P[...,1]>14)),2,L)
BX={-1:-86,1:61}
def boot(m):
    P=[]; X=BX[m]; n='lr'[m<0]; al=-.20 if m<0 else .48; XF=X-5.5 if m<0 else X+1
    if REST: X=74*m; XF=77*m; al=.16*m
    a=[(-107,-60),(-114,-51),(-116,-51),(-115,-53),(-116,-55),(-117,-57),(-113,-60),(-107,-64)] if m<0 else [(33,86),(28,90),(26,91),(27,91),(28,91),(28,91),(32,88),(37,84)]; y=[(-68,-11),(-74,-6),(-77,-4),(-76,-5),(-75,-6),(-75,-6),(-71,-9),(-66,-13)]; z=[(165,160),(166,160),(162,155),(150,146),(139,135),(133,128),(130,125),(134,130)]
    if m>0: z=[(q,p+1) for p,q in z]
    s=loft('bcuff%d'%m,rec([((x0,z0),(x1,z1),*yy) for (x0,x1),(z0,z1),yy in zip(a,z,y)],lambda q:72*m),'bcuff'+n,28,14,2.2,off=lambda a,v,o:(0,0,4*np.cos(a)*np.sin(np.pi*min(v*1.2,1)))); P+=s; bake('bcuff'+n,s[0].grid,'tan',CT,(512,256),('front','side' if m<0 else 'sidel','back'),sh=dict(back=(-12 if m<0 else -7,0)))
    f=[(145,-107,-63),(130,-108,-62),(115,-108,-64),(100,-109,-67),(90,-111,-67),(83,-112,-66),(74,-110,-66),(64,-113,-68),(50,-112,-70),(34,-106,-74)] if m<0 else [(145,37,84),(130,36,84),(115,37,84),(100,39,82),(90,37,84),(82,34,85),(72,39,87),(62,36,90),(50,35,89),(34,40,84)]; sd=[(-66,-13),(-67,-12),(-66,-12),(-66,-12),(-69,-11),(-72,-9),(-69,-5),(-74,2),(-75,6),(-68,0)]
    s=loft('shaft%d'%m,rec([((x0,z),(x1,z),*yy) for (z,x0,x1),yy in zip(f,sd)],lambda q:m*np.interp(q,[34,150],[75,72])),'boot'+n,28,34,2.2); P+=s; bake('boot'+n,s[0].grid,'boot',CB,(512,768),('front','side' if m<0 else 'sidel','back'),sh=dict(back=(-12 if m<0 else -7,0)),clean=130,blur=1.1,fix=shoe)
    R=lambda p:(XF+p[0]*np.cos(al)+(p[1]+42)*np.sin(al),-42+(p[1]+42)*np.cos(al)*1.03-p[0]*np.sin(al),p[2])
    W=I([(-80,.4),(-77,14),(-70,21.5),(-50,25),(-20,27),(10,29.5),(32,32),(48,30.5),(58,25),(64,16),(67,7)]); Hh=I([(-80,34),(-77,48),(-70,60),(-40,68),(-12,69),(0,63),(10,56.5),(20,50),(34,43.5),(48,41),(56,37.5),(62,31),(67,20)]); B=lambda y:np.interp(y,[-80,-40,-10,20,50,68],[21,19,12,10,12,16])
    def up(u,v): y=-80+147*(.5-.5*np.cos(np.pi*v)); a=np.pi*(u-.5); k=np.sign(np.sin(a))*abs(np.sin(a))**.75; h=max(np.cos(a),0)**.62; return R((k*W(y),y,B(y)+(Hh(y)-B(y))*h))
    s=sheet('foot%d'%m,up,28,36,'foot'+n,out=lambda V:np.stack([V[:,0]*0+X+np.sin(al)*(V[:,1]+42),V[:,1],V[:,2]*0+14],1)); P+=s; bake('foot'+n,s[0].grid,'boot',CB,(640,1024),('front','side') if m<0 else ('front','sidel'),keep=(0,0,1),clean=130,blur=1.1,fix=shoe)
    ys=np.r_[-80.5,-79.5,-76,-70,-55,np.linspace(-40,-24,5),-10,10,30,46,57,64,68.5,70.5]; w=np.array([W(np.clip(y,-79.5,66.5)) for y in ys])+3.2; w[0]=5; w[-1]=8; ring=[(a,y) for a,y in zip(w,ys)]+[(-a,y) for a,y in zip(w[::-1],ys[::-1])]; k=len(ring); bt=lambda y:np.interp(y,[-81,-38,-36,-27,-14,0,55,70],[2,2,13,13,3,0,0,4]); V=[R((x,y,bt(y))) for x,y in ring]+[R((x,y,B(y)+3.5)) for x,y in ring]
    F=[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)]; h=k//2; F+=[(i,i+1,k-2-i,k-1-i) for i in range(h-1)]; F+=[(k+i,k+i+1,2*k-2-i,2*k-1-i)[::-1] for i in range(h-1)]; V=np.array(V); c=V.mean(0)
    if ((V[:k]-c)*[1,1,0]*normals(V,F[:k])[:k]).sum()<0: F=[f[::-1] for f in F]
    P.append(Part('sole%d'%m,V,F,'sole',None,U((V-c)*[1,1,0]+[0,0,.01]),1.)); return P
# ---- 腕
SLR=[((-74,774),(-60,772),-26,-6),((-85,767),(-54,766),-38,2),((-92,752),(-50,752),-47,8),((-97,728),(-51,728),-51,13),((-101,700),(-52,698),-51,13),((-107,675),(-53,670),-54,9),((-109,664),(-54,655),-57,11),((-119,649),(-58,641),-53,9),((-118,640),(-58,628),-60,10),((-112,631),(-64,616),-52,7)]
SLL=[((74,770),(86,769),-26,-6),((71,765),(92,763),-38,2),((72,752),(96,751),-47,8),((73,728),(98,728),-51,13),((75,698),(101,700),-51,13),((76,672),(114,676),-54,9),((77,655),(109,660),-57,11),((79,640),(120,645),-53,9),((80,627),(116,632),-60,10),((84,614),(113,624),-52,7)]
CUR=[((-112,634),(-66,618),-45,2),((-121,634),(-64,618),-53,8),((-121,618),(-62,611),-54,9),((-125,606),(-69,600),-49,7),((-123,596),(-69,588),-50,8),((-117,591),(-77,583),-44,2),((-108,598),(-88,590),-32,-8)]
CUL=[((86,617),(114,628),-45,2),((82,614),(120,629),-53,8),((79,606),(125,620),-54,9),((73,596),(124,606),-49,7),((77,583),(127,596),-50,8),((83,578),(121,585),-44,2),((92,586),(112,594),-32,-8)]
FOR=[((-117,612),(-79,606),-38,-1),((-117,585),(-85,580),-37,-2),((-117,560),(-92,557),-32,-1),((-119,530),(-97,528),-23,0)]
FOL=[((83,600),(116,606),-38,-1),((85,582),(117,586),-37,-2),((92,556),(118,560),-32,-1),((99,526),(119,528),-23,0)]
def arm(m):
    P=[]; n='lr'[m<0]; v=('front','side' if m<0 else 'sidel','back'); back={-1:(-4,-2),1:(-9,0)}[m]
    if REST:   # 正面で全部見えている右腕の形を、左右で使う
        P=arm_r('r'); 
        for p in P: p.v=p.v+[-CX,0,0]
        if m<0: return P
        for p in P: p.v=p.v*[-1,1,1]; p.f=[q[::-1] for q in p.f]; p.n=None if p.n is None else p.n*[-1,1,1]; p.name=p.name.replace('-1','1')
        return P
    s=loft('sleeve%d'%m,SLR if m<0 else SLL,'sleeve'+n,28,36,2.15); P+=s; bake('sleeve'+n,s[0].grid,'navy',{**CN,3:CN[0],4:CN[1]},(640,896),v,sh=dict(back=back))
    s=loft('cuff%d'%m,CUR if m<0 else CUL,'cuff'+n,28,18,2.2); P+=s; bake('cuff'+n,s[0].grid,'cream',CC,(640,384),v,sh=dict(back=back))
    P+=loft('fore%d'%m,FOR if m<0 else FOL,'fore',20,10,2.1)+hand(m); return P
def arm_r(n):
    return loft('sleeve-1',SLR,'sleeve'+n,28,36,2.15)+loft('cuff-1',CUR,'cuff'+n,28,18,2.2)+loft('fore-1',FOR,'fore',20,10,2.1)+hand(-1)
HT=dict(skin=1500,thumb=420,black=1500)   # 骨入れ用の手の面の数
def finger_joints():
    '''骨入れ用に、指を軽く伸ばした右手の関節（指4本と親指。どれも4点）。握る形は動きの側で作る'''
    F=[]
    for y,(l1,l2,l3),dy in zip((12.5,3.5,-6,-14.8),((23,15,12),(25,16.5,13),(23.5,15.5,12),(19,12.5,11)),(.07,.02,-.04,-.10)):
        p=np.array([-116.5,y*.96,467.]); q=[p]
        for l,a in zip((l1,l2,l3),(.16,.42,.62)): p=p+l*U(np.array([np.sin(a),dy,-np.cos(a)])); q.append(p)
        F.append(q)
    return F,[np.array(p,float) for p in ((-101,3,496),(-92.5,15,480),(-87.5,21,467),(-84.5,24.5,455.5))]
def digit(name,q,r):
    '''一本の指：先の丸い筒'''
    q=[np.array(p,float) for p in q]; d=U(q[3]-q[2]); L=[(q[0]-U(q[1]-q[0])*3,r[0]),(q[0],r[0]),(q[0]*.5+q[1]*.5,r[0]*.97),(q[1]-U(q[1]-q[0])*3,r[1]),(q[1],r[1]*1.02),(q[1]+U(q[2]-q[1])*3,r[1]),(q[1]*.5+q[2]*.5,r[1]*.97),(q[2]-U(q[2]-q[1])*2.5,r[2]),(q[2],r[2]*1.02),(q[2]+d*3,r[2])]
    e=np.linalg.norm(q[3]-q[2]); L+=[(q[2]+d*(e-r[3]*(1-np.sin(t))),r[3]*np.cos(t)) for t in (0,.55,1.0,1.4)]
    C=np.array([p for p,_ in L]); R=np.array([k for _,k in L]); T=U(np.gradient(C,axis=0)); S=U(np.cross(T,[0,1.,.0])); B=np.cross(S,T); n=9; a=np.arange(n)*2*np.pi/n; V=[C[i]+(S[i]*np.cos(t)+B[i]*np.sin(t))*R[i] for i in range(len(C)) for t in a]+[C[-1]+T[-1]*.3]; V=np.array(V); k=len(C)
    F=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(k-1) for j in range(n)]+[((k-1)*n+j,(k-1)*n+(j+1)%n,k*n) for j in range(n)]; N_=normals(V,F)
    if ((V[:-1]-np.repeat(C,n,0))*N_[:-1]).sum()<0: F=[f[::-1] for f in F]; N_=-N_
    return Part(name,V,F,'skin',None,N_,.55)
def thin(v,f,n,k):
    '''面を減らし、向きは元の細かい形から取り直す'''
    import fast_simplification as Q; from scipy.spatial import cKDTree as KD
    a,g=Q.simplify(v.astype('f4'),np.ascontiguousarray(f).astype('i4'),target_count=k); i=KD(v).query(a)[1]; return a.astype(float),g,n[i]
def hand(m):
    """軽く握った手と、指先の出る手袋。右手の形を作り、左は鏡写し"""
    q=1.1; g=np.meshgrid(np.arange(-136,-68,q),np.arange(-34,30,q),np.arange(432,540,q),indexing='ij'); Q=np.stack(g,-1).astype('f4')
    def cap(a,b,r0,r1): a,b=np.array(a,float),np.array(b,float); h=np.clip(((Q-a)@(b-a))/((b-a)@(b-a)),0,1); return np.linalg.norm(Q-a-h[...,None]*(b-a),axis=-1)-(r0+(r1-r0)*h)
    def un(l,k): return -k*np.log(sum(np.exp(-np.clip(d/k,-30,30)) for d in l))
    Y=[12.5,3.5,-6,-14.8]; R0=[5.7,5.9,5.5,4.8]; D=[1.5,-1,2.5,7]; skin=[]; gl=[]
    for y,r,d in zip(Y,R0,D):
        kn=np.array([-117.5,y,466.]); a=np.array([-101,y*.97,447.5+d]); b=np.array([-86,y*.93,454+d*.6]); c=np.array([-91,y*.9,464.]); skin.append(np.minimum.reduce([cap(kn,a,r,r*.98),cap(a,b,r*.98,r*.92),cap(b,c,r*.92,r*.85)])); gl.append(cap(kn,kn+(a-kn)*.42,r+1.1,r+1.)); gl.append(cap((-109,-8+(y+1)*.55,507),kn,9.,r+1.))
    th=un([cap((-86.5,13,481),(-82.5,14.5,468),5.7,5.4),cap((-82.5,14.5,468),(-83.5,11,460),5.4,4.6)],.6); gl+=[cap((-100,-2,500),(-101,1,474),10,8),cap((-98,5,500),(-86.5,13,480),9,6.9)]; G=un(gl,1.7); P=[]
    def mesh(F,mat):
        v,f,_,_=marching_cubes(N.gaussian_filter(F,.7),0); v=v*q+[-136,-34,432]; gr=np.stack(np.gradient(N.gaussian_filter(F,.9)),-1); i=((v-[-136,-34,432])/q).T; n=U(np.stack([N.map_coordinates(gr[...,k],i,order=1) for k in range(3)],1)); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f[:,::-1] if (fn*n[f[:,0]]).sum()<0 else f; return v,f,n
    if REST:   # 指を伸ばした手
        FJ,TH=finger_joints(); gl=[]
        for y,r_,q_ in zip(Y,R0,FJ): d=q_[1]-q_[0]; gl+=[cap(q_[0],q_[0]+d*.42,r_*.93+1.1,r_*.93+.9),cap((-109,-8+(y+1)*.55,507),q_[0],9.,r_+.8)]
        gl+=[cap((-100,-2,500),(-103,1,474),10,8),cap((-99,5,500),TH[0]*.35+TH[1]*.65,9,7.2),cap(TH[0],TH[1]+(TH[2]-TH[1])*.15,7.2,6.3)]; G=un(gl,1.4)
        P+=[digit('hand%d_%d'%(m,i),q_,[r_*k for k in (.93,.88,.82,.76)]) for i,(q_,r_) in enumerate(zip(FJ,R0))]+[digit('hand%d_t'%m,TH,(6.,5.6,5.2,4.6))]
        o=mesh(G,'black'); P.append(Part('glove%d'%m,*thin(*o,1500)[:2],'black',None,None,.6)); P[-1].n=thin(*o,1500)[2]; mv=lambda v:v
    else: out=[(mesh(np.minimum.reduce(skin),'skin'),'skin'),(mesh(th,'skin'),'skin'),(mesh(G,'black'),'black')]; 
    if not REST: mv=lambda v:v if m<0 else v*[-1,1,1]+[4,0,0]
    for (v,f,n),mat in ([] if REST else out): P.append(Part('glove%d'%m if mat=='black' else 'hand%d'%m,mv(v),f if m<0 else f[:,::-1],mat,None,n*[1 if m<0 else -1,1,1],.6))
    def mark(l,w):   # 手の甲の金の模様
        p=[];nn=[]
        for y,z in smooth(l,4):
            j,k=int(round((y+34)/q)),int(round((z-432)/q)); c=G[:,j,k]; i=np.argmax(c<0); x=-136+q*(i-1+c[i-1]/(c[i-1]-c[i])); d=np.array([G[i+1,j,k]-G[i-1,j,k],G[i,j+1,k]-G[i,j-1,k],G[i,j,k+1]-G[i,j,k-1]]); p.append((x,y,z)); nn.append(U(d))
        P.extend(ribbon('mark',mv(np.array(p)),np.array(nn)*[1 if m<0 else -1,1,1],w,.7,'gold',.25))
    mark([(-14,495),(-3,487),(3,481),(14,476)],1.5); mark([(-14,495),(-12,488),(-3,481),(7,472)],1.5); mark([(9,498),(8,490),(3,481)],1.4); mark([(9,498),(12,490),(9,481),(7,472)],1.4)
    a=[((-120,530),(-97,530),-20,2),((-124,533),(-92,533),-28,6),((-124,528),(-92,528),-28.5,7),((-122.5,516),(-94,516),-25,8),((-123.5,509),(-93.5,509),-24,8),((-119,506),(-99,506),-18,4)]; a=a if m<0 else [((4-r[0],rz),(4-l[0],lz),y0,y1) for l,r,y0,y1 in a for lz,rz in [(l[1],r[1])]]
    if REST: a=[((-111,531.5),(-106,531.5),-11.5,-6.5),((-119,531.5),(-98,531.5),-21,1)]+a[1:]   # 手首が曲がっても筒の中が見えないよう、口をふさぐ
    P+=loft('band%d'%m,a,'black',24,12,2.2,off=lambda a,v,o:(0,0,3.5*np.cos(a))); return P
def build():
    G=[('neck',skins()),('torso',shirt()+lace()),('coat',coat()),('collar',collar()),('belts',belt()),('scarf',scarf())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boot(m)),('arm%d'%m,arm(m))]
    for n,ps in G:
        for p in ps: p.grp=n
    return [p for _,ps in G for p in ps]
def specs():
    M={}; t=lambda mul,*ns:M.update({n:{'tex':T+n+'.png','mul':mul,'th':-.12} for n in ns})
    t('#e0a084','neck','fore'); t('#a8a0bc','coat','collar','sleevel','sleever'); t('#d2b2a0','shirt','cuffl','cuffr'); t('#a08088','scarfw','scarf_a','scarf_c','scarf_a_i','scarf_c_i'); t('#a89098','pantsl','pantsr','bootl','bootr','footl','footr','bcuffl','bcuffr')
    for n,b,s in (('coatin','#28202f','#1c1622'),('lace','#6a4028','#4a2c1e'),('strap','#54382c','#38241e'),('gold',GOLDC,'#a86a34'),('gold_flat','#3a2630','#281a24'),('sole','#50352c','#34221e'),('black','#40343a','#2a2127'),('skin',SKIN,'#e0956c'),('creamsh','#d8c8a8','#a8957c')): M[n]={'base':b,'shade':s,'th':.0}
    return M
def scene(P):
    """view.py で見るための部品（頭の単位へ直す）"""
    from core import tri; M=specs(); O=[]
    for p in P:
        s=M[p.mat]; O.append(dict(v=(p.v-HOFF)*HS,f=tri(p.f),uv=None if p.uv is None else np.stack([p.uv[:,0],1-p.uv[:,1]],1),n=p.n,tex=s['tex'] if 'tex' in s else tuple(hx(s['base'])),sh=tuple(hx(s['mul'])/255 if 'tex' in s else hx(s['shade'])/np.maximum(hx(s['base']),1)),th=s['th'],soft=.02,ol=p.ol*2.6))
    return O
