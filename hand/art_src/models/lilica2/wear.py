# リリカの体と服。concept/04_lilica_v2.png の全身三面図（1画素=1単位）を方眼にのせて読み取った輪郭から立体を起こす。道具は ren2/wear.py のものを使う
# 単位：x=本人の左+, y=前+, z=靴底から上+（z=924-画素y）。あご先は (0,43,714)。左右対称の基本姿勢で作り、右(m=-1)を作って左へ写す。正面の絵のひねりは body.py の pose() が付ける
import os,sys,importlib.util as _u; _h=os.path.dirname(os.path.abspath(__file__)); _s=_u.spec_from_file_location('wear_core',_h+'/../ren2/wear.py'); W=_u.module_from_spec(_s); _s.loader.exec_module(W)
import numpy as np; from cloth import *; from facetex import smooth; from PIL import Image,ImageDraw; from scipy import ndimage as N; from scipy.interpolate import PchipInterpolator as PI,CubicSpline as CS; from core import interp as _i
st,hx=W.st,W.hx; HS=2.; HOFF=np.array([0,0,714.]); T='/tmp/l2/w_'; I=np.interp; W.HS=2.; W.K=1.; W.REST=True
NAVY,NAVD,GOLDC,GOLDD,RED,REDD,CREAM,CRSH,BROWN,BRD,SKIN,SKSH='#3b2e4a','#241c2c','#f5ab57','#c67c40','#a83244','#611f33','#ffe2c4','#d09c84','#563038','#38202a','#fedab8','#e8987a'
W.PAL.clear(); W.PAL.update(navy=[(59,45,73),(33,26,38)],gold=[(245,171,87),(196,122,64)],red=[(166,51,67),(82,28,44)],cream=[(254,226,200),(208,158,134)],skin=[(254,217,183),(232,152,120)],brown=[(76,46,54),(52,32,38)],paper=[(254,238,220),(255,255,255)],ink=[(16,11,16)],hair=[(140,82,140),(88,52,90)])
W.FAM.clear(); W.FAM.update(navy=('navy','gold'),red=('red','gold'),cream=('cream','gold'),skin=('skin',),boot=('navy','gold','brown'))
CN={0:NAVY,1:NAVD,3:GOLDC,4:GOLDD}; CR={0:RED,1:REDD,3:GOLDC,4:GOLDD}; CC={0:CREAM,1:CRSH,3:GOLDC,4:GOLDD}; CB={0:NAVY,1:NAVD,3:GOLDC,4:GOLDC,6:BROWN,7:BRD}
YAW=np.radians(12.)   # 正面の絵は、腰から下が本人の右へ少し回っている
def px(front=None): W.PX.update(front=front or (lambda x,y:236+x*np.cos(YAW)-y*np.sin(YAW)),side=lambda x,y:629.5+y,back=lambda x,y:989-x)
px()
def art():
    if W.ART is None:
        im=Image.open(_h+'/../../concept/04_lilica_v2.png').convert('RGB'); u=W.UP; W.ART=np.asarray(im.crop((0,100,1180,941)).resize((1180*u,841*u),Image.LANCZOS),np.int16)[2:]   # bake の縦の式 (963.5-z) に合わせる
    return W.ART
def bake(tex,G,fam,cols,**k): art(); W.T=T; k.setdefault('clean',500); k.setdefault('views',('side','back')); W.bake(tex,G,fam,cols,**k)
def rim(G,sides,w=8.,gold=3,wipe=1.5,then=None):
    """ふちの金を、端からの距離で引き直す"""
    def f(L,P,n):
        H,W_=L.shape; q=Paint(G,'#000000',(16,16),1); u=(np.arange(W_)+.5)/W_; v=(np.arange(H)+.5)/H; lu=np.array([q.LU(a) for a in v])[:,None]; lv=np.array([q.LV(a) for a in u])[None]; D=dict(l=u[None]*lu,r=(1-u)[None]*lu,b=(1-v)[:,None]*lv,t=v[:,None]*lv); d=np.min([np.broadcast_to(D[s],(H,W_)) for s in sides],0)
        L=L.copy(); L[(d<w*wipe)&(L>=3)]=0; L[(d<w*1.12)]=1; L[d<w]=gold; return then(L,P,n) if then else L
    return f
def mir(P):
    R=[]
    for p in P: g=getattr(p,'grid',None); R.append(Part(p.name.replace('-1','1'),p.v*[-1,1,1],[tuple(q[::-1]) for q in p.f],p.mat,p.uv,None if p.n is None else p.n*[-1,1,1],p.ol)); R[-1].grid=g
    return P+R
# ---- 大きな服の面：高さごとの半幅、前、後ろ
def body(tab,p=2.):
    t=np.array(tab,float)[::-1]; q=PI(t[:,0],t[:,1:],extrapolate=True)
    def f(a,z,g=0.):
        """a=方角（0=前、pi=後ろ。右側へ回る）"""
        w,b,y=q(z); s,c=np.sin(a),np.cos(a); m=(abs(s)**p+abs(c)**p)**(-1/p); return np.array([-(w+g)*s*m,(y+g)*c*m if c>0 else (g-b)*c*m,z],float)   # b は負
    return f
COAT=body([(548,45,-44,40),(536,47,-46,42),(520,55,-52,48),(500,66,-62,57),(480,74,-73,65),(460,85,-83,71),(440,98,-93,81),(420,112,-103,86),(400,127,-113,91),(380,141,-124,99),(360,152,-134,104),(340,162,-143,108),(320,171,-151,112),(300,178,-158,115),(280,184,-164,117),(260,188,-169,119),(230,192,-172,121),(200,195,-174,122)])
TORS=body([(706,24,-26,22),(696,46,-34,28),(684,66,-42,33),(665,72,-46,42),(640,68,-48,52),(615,62,-46,58),(595,57,-44,57),(570,49,-42,50),(548,43,-40,41),(530,46,-42,40),(505,54,-46,42),(480,56,-46,42)],2.2)
CAPE=body([(712,22,-28,18),(704,40,-38,30),(694,62,-46,38),(680,80,-53,45),(664,85,-57,50),(640,91,-60,54),(615,103,-62,57),(586,114,-62,60),(560,120,-60,61),(540,126,-58,61)],2.15)
def panel(nm,f,a0,a1,ztop,hem,mat,back,nu,nv,g=0.,wave=(0,0,0),pw=1.,th=1.6,ol=1.):
    """a0,a1=高さ z -> 方角、hem=横の割合 u -> すその高さ。wave=(山の数,深さ,位相) は下ほど深いひだ"""
    def F(u,v): zt=ztop(u) if callable(ztop) else ztop; h=hem(u); z=zt+(h-zt)*v**pw; a=a0(z)+(a1(z)-a0(z))*u; k=st(.12,1,v); return f(a,z,(g(u,v) if callable(g) else g)+wave[1]*k*np.sin(2*np.pi*(wave[0]*u+wave[2])))
    return edge(W.sheet(nm,F,nu,nv,mat,back,th,ol=ol,out=lambda V:V*[0,0,1]))
edge=W.edge; HEM=lambda *k:PI([a for a,_ in k],[b for _,b in k]); D=np.radians
# 上着の前の開き（半幅）と方角
OPEN=PI([200,280,320,360,424,480,548],[74,72,67,64,54,40,20])
def azx(z,x):
    """その高さで x=-x になる前側の方角"""
    a=np.linspace(0,np.pi/2,60); return float(I(x,[-COAT(t,z)[0] for t in a],a))
_Z=np.linspace(200,560,37); _tab=lambda fx:PI(_Z,[azx(z,fx(z)) for z in _Z]); AO=_tab(OPEN); AS=_tab(lambda z:OPEN(z)+I(z,[280,320,380,424,548],[36,32,23,17,5])); BX=PI([200,250,290,364,424,500,548],[80,72,57,50,42,26,12])   # 後ろの中央の布の半幅
def azb(z,x): a=np.linspace(np.pi/2,np.pi,60)[::-1]; return float(I(x,[-COAT(t,z)[0] for t in a],a))
AB=PI(_Z,[azb(z,BX(z)) for z in _Z])
def coat():
    P=[]; c=lambda d:(lambda z:D(d))
    # 中央の後ろ
    s=panel('coatc',COAT,lambda z:2*np.pi-azb(z,BX(z)+I(z,[250,548],[8,2]))+0*z,lambda z:azb(z,BX(z)+I(z,[250,548],[8,2])),541,(lambda u:float(I(abs(2*u-1),[0,.45,1],[251,267,265]))),'coatc','lining',25,30,g=-2.)
    bake('coatc',s[0].grid,'navy',CN,size=(768,1024),views=('back',),fix=rim(s[0].grid,'b',14.,wipe=1.6)); P+=s
    R=[]
    # 後ろ寄りの布（前の布の下から、背中の中央の金の縁まで）
    s=panel('coatd-1',COAT,lambda z:D(105)+0*z,AB,541,HEM((0,296),(.12,284),(.32,280),(.54,297),(.76,300),(1,287)),'coatd','lining',29,34,g=lambda u,v:3-3*st(.5,0,u)*v,wave=(1.5,4.,.1)); bake('coatd',s[0].grid,'navy',CN,size=(1024,1024),views=('back',),fix=rim(s[0].grid,'br',12.,wipe=2.,then=lambda L,Q,n:np.where((L>=3)&(Q[...,2]>374)&(Q[...,0]<I(Q[...,2],[374,398,548],[-68,-58,-26]))|(L==1)&(Q[...,2]>325)&(Q[...,0]<-76),0,L))); R+=s
    # 前寄りの布：前のかどに金の飾り
    s=panel('coata-1',COAT,AS,lambda z:D(I(z,[290,420,548],[116,112,100])),541,HEM((0,311),(.3,323),(.55,320),(.85,302),(1,289)),'coata','lining',27,34,g=lambda u,v:6.5-1.5*u,wave=(1.2,3.,.0)); px(lambda x,y:236-x*np.cos(YAW)-y*np.sin(YAW)); bake('coata',s[0].grid,'navy',CN,size=(1024,1024),views=('front',),fix=rim(s[0].grid,'bl',11.,wipe=1.15,then=lambda L,Q,n:np.where(abs(Q[...,1]+22)<4.2,np.where((Q[...,0]<-60),3,np.where((Q[...,1]<-28)&(Q[...,2]>332),0,L)),L))); px(); R+=s
    # 前の開きに沿う生成りの帯
    s=panel('coats-1',COAT,AO,lambda z:AS(z)+D(7),541,HEM((0,280),(.6,283),(1,288)),'coats','lining',11,30,g=3.); q=Paint(s[0].grid,CREAM,(256,1024)); vs=np.linspace(0,.93,60); q.poly([(0,0),(1,0),(1,.09),(.5,.13),(0,.10)],CRSH); q.line([(.46,v) for v in vs]+[(.62,.945),(1,.925)],3.2,'#ee9a48'); W.BAKE and q.save(T+'coats.png'); R+=s
    # 赤い裏の布：横から斜め後ろで、かどが下がる
    s=panel('lin-1',COAT,lambda z:D(106)+0*z,lambda z:D(141)+0*z,420,(lambda u:float(I(u,[0,.3,.70,.78,1],[276,246,198,222,232]))),'lin','lin',29,16,g=lambda u,v:-3-float(I(u,[0,.25,.6,1],[27,27,28,34]))*min(1,v*1.6),wave=(2.5,4.,.2)); q=Paint(s[0].grid,REDD,(512,256)); [q.poly([(u,.45),(u-w,1),(u+w*1.2,1)],'#7c2438') for u,w in ((.45,.16),(.86,.08))]; W.BAKE and q.save(T+'lin.png'); R+=s
    return P+mir(R)
def frill(nm,f,a0,a1,ztop,hem,n,dep,mat='frill',nu=121,nv=9,g=0.,lift=4.,flare=8.):
    """ひだ飾り：山と谷を交互に折った布。山は丸く、谷は細い"""
    ph=lambda u:2*np.pi*n*u; w=lambda u:np.sin(ph(u)+.7*np.sin(ph(u)))
    def F(u,v): h=hem(u)+lift*np.sin(ph(u)+1.1); zt=ztop(u) if callable(ztop) else ztop; z=zt+(h-zt)*v; a=a0+(a1-a0)*(u+.010*v*np.cos(ph(u))*12/n); return f(a,z,(g(u)-20*(1-v)*max(np.cos(a),0) if callable(g) else g)+flare*v**2+dep*w(u)*(.25+.75*v))
    s=edge(W.sheet(nm,F,nu,nv,mat,mat,1.4,ol=.9,out=lambda V:V*[0,0,1]),.9)
    if W.BAKE:
        H,Q=256,2048; u=(np.arange(Q)+.5)/Q; v=((np.arange(H)+.5)/H)[:,None]; m=(w(u)[None]<-.86+.35*(1-v))|(v<.20+.10*np.cos(ph(u))[None]); m=N.gaussian_filter(m.astype(float),2.)[...,None]; ln=(abs(((ph(u)/(2*np.pi)+.80)%1)-.5)<.012)[None]&(v>.18); C=hx(CREAM)*(1-m)+hx(CRSH)*m; C[np.broadcast_to(ln,(H,Q))]=hx('#8a5a50'); Image.fromarray(C.clip(0,255).astype('uint8')).save(T+mat+'.png')
    return s
FULL=lambda t:lambda u:t(1-abs(2*u-1))
def skirt():
    P=[]; a=D(62)
    s=panel('apron',COAT,lambda z:-a+0*z,lambda z:a+0*z,546,HEM((0,366),(.22,372),(.5,392),(.78,372),(1,366)),'apron','frill',33,24,g=lambda u,v:-7+7*v,wave=(3.,2.,.25)); q=Paint(s[0].grid,CREAM,(1024,768)); us=np.linspace(0,1,60); h=lambda u,k:1-k+.05*(np.exp(-((u-.5)/.05)**2)*0)
    q.poly([(0,0),(1,0),(1,.25),(.7,.30),(.5,.26),(.3,.31),(0,.25)],CRSH); q.fold([(.33,.3),(.35,.6),(.34,.8)],7,tones(CREAM,(.84,.76,1.)),1); q.fold([(.66,.3),(.64,.55),(.66,.82)],7,tones(CREAM,(.84,.76,1.)),-1)
    q.poly([(0,.945),(1,.945),(1,1),(0,1)],'#4a3454'); q.line([(0,.945),(1,.945)],1.6,'#1d1524'); q.line([(0,.84),(.3,.835),(.42,.79),(.5,.745),(.58,.79),(.7,.835),(1,.84)],4.6,'#ee9f4e'); W.BAKE and q.save(T+'apron.png'); P+=s
    t=PI([0,.14,.30,.5,.72,.88,1],[350,344,310,284,250,232,224]); P+=frill('frill',COAT,-np.pi,np.pi,lambda u:t(abs(2*u-1))+float(I(abs(2*u-1),[0,.2,.4],[52,48,64])),lambda u:t(abs(2*u-1)),21,5.,nu=211,g=lambda u:float(I(abs(2*u-1),[0,.10,.2,.45,.62,.76,1],[4,0,-16,-24,-16,-9,-12]))); return P
# ---- 胴、首まわり
def torso():
    s=panel('torso',TORS,lambda z:-np.pi+0*z,lambda z:np.pi+0*z,704,lambda u:500,'torso',None,41,30); G=s[0].grid; q=Paint(G,NAVY,(1024,768)); q.poly([(.36,0),(.64,0),(.64,1),(.36,1)],CREAM)
    for k in range(6): v=.18+k*.115; q.line([(.44,v-.05),(.5,v),(.56,v-.05)],2.,CRSH)
    for m in (-1,1): q.poly([(.5+m*.14,0),(.5+m*.10,.3),(.5+m*.115,.7),(.5+m*.14,1)],CRSH)
    W.BAKE and q.save(T+'torso.png'); P=s
    P+=tube('neck',[(0,-16,676,26,24),(0,-14,694,22,21),(0,-9,708,20,20),(0,-6,722,19,21)],'neck',22,8,cap=False,ol=.6); return P
def collar():
    """生成りの立ち襟のひだと、赤いリボン"""
    f=body([(724,31,-34,30),(712,29,-32,30),(700,28,-30,30),(686,32,-32,36)]); P=frill('neckfr',f,D(-168),D(168),lambda u:690,lambda u:float(I(1-abs(2*u-1),[0,.5,.86,1],[719,716,708,702])),9,2.2,'neckfr',73,7,flare=2.5,lift=1.6)
    k=np.array([0,42,692.]); red=[]
    for m in (1,-1):   # 輪
        c=np.array([k+[m*x,y,z] for x,y,z in ((2,4,0),(9,6,2.),(16,4,1.),(21,-1,-1.))]); w=[4,8.5,10.5,10]; p=path3(np.c_[c,w],12); red+=ribbon('bow%d'%m,p[:,:3],np.tile([.25*m,1,.1],(12,1)),p[:,3]*2.,5.,'redc',.8); red+=ribbon('bowc%d'%m,p[:8,:3]+[0,5.2,0],np.tile([.25*m,1,.1],(8,1)),np.linspace(5,.6,8),.5,'redd',0.)
        red+=stream('bowt%d'%m,[(m*3,42,690),(m*9,54,664),(m*14,63,630),(m*17,70,596),(m*19,74,562)],[8,12,15,17,19],(.55*m,1,.1),'redc',5)
    red+=ball('bowk',k+[0,8,0],(5.,5,6.5),'redc'); return P+red
def ball(nm,c,r,mat): return [p for p in W._sheet(nm,lambda u,v:(c[0]+r[0]*np.sin(np.pi*v)*np.sin(2*np.pi*u),c[1]+r[1]*np.sin(np.pi*v)*np.cos(2*np.pi*u),c[2]+r[2]*np.cos(np.pi*v)),13,8,mat,None,closed=True,ol=.8,out=lambda V:V*0+c)]
def stream(nm,pts,w,nrm,mat,notch=0,n=18,ol=.8,point=0,side=0.):
    """リボンの尾。notch=先のV字の切れ込み、point=とがり"""
    p=path3(np.c_[np.array(pts,float),w],n); c=p[:,:3]; t=U(np.gradient(c,axis=0)); nr=np.asarray(nrm,float); nr=np.tile(nr,(n,1)) if nr.ndim==1 else np.stack([np.interp(np.linspace(0,1,n),np.linspace(0,1,len(nr)),nr[:,k]) for k in range(3)],1); s=U(np.cross(t,nr)); nr=U(np.cross(s,t))
    if s[0]@np.array([1,0,0])<0: s=-s
    def F(u,v): i=v*(n-1); a=int(min(i,n-2)); k=i-a; q=lambda A:A[a]*(1-k)+A[a+1]*k; e=(1-abs(2*u-1)); return q(c)+q(s)*(u-.5)*q(p[:,3:4])[0]*1.+q(nr)*(1.6*np.sin(np.pi*u)+1.2*np.sin(2*np.pi*u+v*4))+q(t)*((-notch*e+point*e+side*(u-.5))*v**3)
    q=np.array([F(.5,.5)]); return edge(W.sheet(nm,F,7,n,mat,mat,1.2,ol=ol,out=lambda V:V-np.tile(nr.mean(0),(len(V),1))),ol)
# ---- ケープとフード
HK=[(0,(0,33,683),(0,38,680),(0,45,676),(0,48,668),(0,49,660),(0,50,652)),(40,(-24,26,694),(-30,31,690),(-40,42,689),(-49,46,681),(-54,48,670),(-54,49,658)),(68,(-35,9,706),(-48,9,700),(-69,18,706),(-82,22,697),(-86,23,686),(-82,23,674)),(98,(-38,-10,711),(-54,-15,700),(-85,-12,706),(-94,-12,698),(-96,-12,690),(-89,-13,678)),(135,(-45,-30,705),(-52,-46,692),(-80,-52,695),(-94,-57,672),(-92,-61,640),(-80,-58,614)),(160,(-25,-41,713),(-27,-64,676),(-44,-82,672),(-55,-90,640),(-52,-94,602),(-40,-66,580)),(180,(0,-42,714),(0,-68,668),(0,-90,653),(0,-94,628),(0,-94,606),(0,-62,566))]
_a=np.array([k[0] for k in HK],float); _k=np.array([k[1:] for k in HK],float); _kk=np.concatenate([(_k*[-1,1,1])[:0:-1],_k,(_k*[-1,1,1])[-2::-1]]); _aa=np.r_[-_a[:0:-1],_a,360-_a[-2::-1]]
def cape():
    kv=np.array([0,.16,.33,.52,.76,1.]); sp=PI(_aa,_kk)
    def F(u,v): return PI(kv,sp(6+348*u))(v)
    # u=0..1 で 右前→右→後ろ→左前
    s=edge(W.sheet('hood',F,65,30,'hood','navyin',1.6,ol=1.,out=lambda V:V*[0,0,1]+[0,-10,0])); G=s[0].grid
    def fx(L,P,n):
        H,Q=L.shape; v=((np.arange(H)+.5)/H)[:,None]; u=((np.arange(Q)+.5)/Q)[None]; q=Paint(G,'#000000',(16,16),1); lv=np.array([q.LV(a) for a in u[0]])[None]; L=np.where(((v<.42)|(P[...,1]>-60)|(P[...,2]>645))&(L>=3),0,L); L=np.where((L==1)&(v<.6)&(P[...,1]>-30),0,L); L=np.where((v<.30),1,L); L=np.where((v>.10)&(v<.30)&(P[...,1]<-40),0,L)
        d=(v-.33)*lv; L=np.where((d<9.)&(d>-1.),1,L); L=np.where((d<8.)&(d>-1.),3,L); L=np.where((v*lv<8.)&(P[...,1]<0),3,L); return L
    bake('hood',G,'navy',CN,size=(2048,1024),views=('back',),fix=fx); P=s
    R=[]; hem=HEM((0,590),(.10,562),(.22,584),(.45,613),(.66,586),(.82,570),(.94,556),(1,560))
    s=panel('cape-1',CAPE,lambda z:I(z,[560,590,690],[D(36),D(27),D(20)]),lambda z:D(180)+0*z,700,hem,'cape','navyin',37,24,g=lambda u,v:0.,wave=(1.5,1.5,.1)); bake('cape',s[0].grid,'navy',CN,size=(1280,768),views=('side','back'),fix=rim(s[0].grid,'bl',8.5)); return P+mir(s)
# ---- 帯と結び
def star(nm,c,ax,ay,w,h,mat='gold',t=3.,k=.27):
    c,ax,ay=[np.asarray(q,float) for q in (c,ax,ay)]; n=np.cross(ax,ay); n=n if n@(c*[1,1,0])>0 else -n; V=[c+n*t]; 
    for i in range(8): a=i*np.pi/4; r=1 if i%2==0 else k; V.append(c+ax*w*np.sin(a)*r+ay*h*np.cos(a)*r)
    V=np.array(V); F=[(0,1+i,1+(i+1)%8) for i in range(8)]; F=F if (normals(V,F)[0]@n)>0 else [f[::-1] for f in F]; return [Part(nm,V,F,mat,None,None,.8)]
def sash():
    a=np.linspace(-np.pi,np.pi,49); z=lambda t:537-2*np.cos(t); p=np.array([COAT(t,z(t),2.5) for t in a]); n=p*[1,1,0]; P=ribbon('sash',p,n,18,3.,'redc',.8,closed=True); P+=ribbon('sashg',np.array([COAT(t,z(t)-7.5,3.2) for t in a]),n,3.2,3.2,'gold',0.,closed=True)
    R=stream('tailb-1',[(-6,-54,532),(-14,-70,508),(-26,-104,474),(-37,-126,449)],[10,24,42,54],(-.55,-1,.3),'tailb',0,ol=.9,point=6,side=30)
    q=Paint(R[0].grid,RED,(256,768)); q.poly([(.35,0),(.75,0),(.55,.42)],REDD); q.border(4.2,'lrb'); W.BAKE and q.save(T+'tailb.png')
    P+=mir(R); P+=ball('knotb',np.array([0,-53,540.]),(9,10,10),'redc'); P+=star('knot',(0,-63,547),(1,0,0),(0,0,1),21,24.5); P+=star('knot2',(0,-66.4,547),(1,0,0),(0,0,1),9,14,'goldl',1.,.2)
    # 前の結び
    R=stream('tailf-1',[(-4,46,534),(-13,62,506),(-22,80,466),(-29,92,428)],[8,18,28,34],(-.5,1,.3),'redc',6,ol=.9); b=np.array([-4,48,536.]); c=np.array([b+[-x,y,z] for x,y,z in ((0,0,0),(8,7,-3),(18,13,-14),(26,14,-28))]); p=path3(np.c_[c,[6,13,18,17]],10); R+=ribbon('loopf-1',p[:,:3],np.tile([-.3,1,.4],(10,1)),p[:,3],5.,'redc',.8); P+=mir(R)+ball('knotf',np.array([0,49,537.]),(7,6,8),'redc'); return P
# ---- 腕
def arm():
    P=[]; S=[((-70,672),(-44,664),-22,22),((-83,648),(-48,640),-24,25),((-92,615),(-51,606),-25,28),((-103,575),(-53,566),-25,31),((-113,546),(-55,538),-24,32),((-122,527),(-57,519),-24,33),((-136,503),(-59,494),-33,42),((-152,481),(-67,458),-47,58),((-168,457),(-77,396),-61,68)]
    s=W.loft('sleeve-1',S,'sleeve',36,34,2.15,back='navyin'); G=s[0].grid; bake('sleeve',G,'navy',CN,size=(896,896),views=('back','side'),fix=rim(G,'b',12.,wipe=99,then=lambda L,Q,n:np.where((abs(Q[...,1]-(6+(523-Q[...,2])*.06))<.8+(516-Q[...,2])*.055)&(Q[...,0]<-100)&(Q[...,2]<516),3,L))); P+=edge(s,.9)
    a=np.linspace(-.25,np.pi+.25,27); r=lambda t,g,dz:np.array([-90.5-(32.5+g)*np.sin(t),4.5+(30.+g)*np.cos(t),523+4.2*np.sin(t)+dz]); q=np.array([r(t,.5,0) for t in a]); n=np.stack([-np.sin(a),np.cos(a),.12+.40*np.maximum(np.sin(a),0)],1); P+=ribbon('strap',q,n,20,3.,'strap',.8); [P.extend(ribbon('strapg',np.array([r(t,1.0-k*(.12+.40*max(np.sin(t),0)),k) for t in a]),n,2.4,3.1,'gold',0.)) for k in (8.6,-8.6)]
    t=D(82); ax=U(np.array([-np.cos(t),-np.sin(t),0])); nn=U(np.array([-np.sin(t),np.cos(t),.5])); P+=boxframe(r(t,3.8,1),ax,np.cross(ax,nn)*np.sign(np.cross(ax,nn)[2]),nn,28,28,4.,3.,'gold')[:4]; P+=ribbon('prong',np.array([r(t,5.-k*.5,k)-ax*3 for k in (9,0,-9)]),np.tile(nn,(3,1)),3.,2.,'gold',.4)
    f=lambda ang,z,g=0.:np.array([0,0,0.])
    ZC=lambda v:v
    def cuff(ang,v,g):   # 袖口からのぞく、ひだの袖。傾いた輪にそって広がる
        o,zo,i,zi,b,y=[I(v,[0,.45,1],k) for k in ((-148,-158,-172),(474,452,428),(-86,-84,-86),(441,414,385),(-22,-26,-30),(48,52,57))]; s,c=np.sin(ang),np.cos(ang); return np.array([(o+i)/2-(i-o)/2*s-g*s,(b+y)/2+(y-b)/2*c+g*c,(zo+zi)/2+(zo-zi)/2*s])
    n=9; ph=lambda u:2*np.pi*n*u; w=lambda u:np.sin(ph(u)+.7*np.sin(ph(u))); s=edge(W._sheet('cuff-1',lambda u,v:cuff(2*np.pi*u,v,3.4*w(u)*(.2+.8*v))+np.array([0,0,2.2*np.sin(ph(u)+1.1)*v]),W._n(100),9,'cufff','cufff',1.3,closed=True,ol=.9,out=lambda V:np.stack([V[:,0]*0-122,V[:,1]*0+13,V[:,2]],1)),.9); P+=s
    if W.BAKE: H,Q=192,1536; u=(np.arange(Q)+.5)/Q; v=((np.arange(H)+.5)/H)[:,None]; m=N.gaussian_filter(((w(u)[None]<-.86+.3*(1-v))|(v<.34+.08*np.cos(ph(u))[None])).astype(float),2.)[...,None]; C=hx(CREAM)*(1-m)+hx(CRSH)*m; ln=(abs(((ph(u)/(2*np.pi)+.80)%1)-.5)<.012)[None]&(v>.3); C[np.broadcast_to(ln,(H,Q))]=hx('#8a5a50'); Image.fromarray(C.astype('uint8')).save(T+'cufff.png')
    P+=W.loft('fore-1',[((-113,512),(-79,506),-10,22),((-133,470),(-101,462),-4,28),((-141,440),(-115,434),2,29),((-143,424),(-120,419),4,28)],'fore',18,10,2.1); P+=hand(); return mir(P)
def joints():
    '''右手の関節。手首は (-131,16,424)。手のひらは内側（+x）を向く'''
    F=[]; k=.80; c=np.array([-109,-8,500.]); O=np.array([-131.5,16,424.]); FJ,TH=W.finger_joints(); m=lambda p:O+(np.asarray(p)-c)*k*np.array([1,1.08,.92]); return [[m(p) for p in f] for f in FJ],[m(p) for p in TH]
def hand():
    FJ,TH=joints(); q=.8; lo=np.array([-160,-14,340.]); g=np.meshgrid(*[np.arange(a,b,q) for a,b in zip(lo,(-92,62,440))],indexing='ij'); Q=np.stack(g,-1).astype('f4')
    def cap(a,b,r0,r1): a,b=np.array(a,float),np.array(b,float); h=np.clip(((Q-a)@(b-a))/((b-a)@(b-a)),0,1); return np.linalg.norm(Q-a-h[...,None]*(b-a),axis=-1)-(r0+(r1-r0)*h)
    un=lambda l,k:-k*np.log(sum(np.exp(-np.clip(d/k,-30,30)) for d in l)); wr=np.array([-131.5,16,424]); L=[]
    fs=[]
    for f,r in zip(FJ,(3.9,4.,3.8,3.3)): L.append(cap(wr*[1,.5,1]+[0,f[0][1]*.5,-6],f[0],6.6,r+.7))
    L+=[cap(wr+[0,0,8],wr+[0,0,-6],9.4,9.),cap(wr+[2,4,-6],TH[0]*.4+TH[1]*.6,7.6,5.6),cap(TH[0],TH[1],5.8,5.)]; pal=un(L,1.8); th=un([cap(TH[1],TH[2],5.,4.4),cap(TH[2],TH[3],4.4,3.4)],.6); G=un([pal,th],.9)
    v,f,_,_=W.marching_cubes(N.gaussian_filter(G,.6),0); gr=np.stack(np.gradient(N.gaussian_filter(G,.8)),-1); n=U(np.stack([N.map_coordinates(gr[...,k],v.T,order=1) for k in range(3)],1)); v=v*q+lo; fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f[:,::-1] if (fn*n[f[:,0]]).sum()<0 else f; a,b,c=W.thin(v,f,n,int(1500*W.LOD)); return [Part('hand-1',a,b,'skin',None,c,.6)]+[W.digit('finger-1_%d'%i,q_,[k*r_ for k in (1.,.95,.88,.8)]) for i,(q_,r_) in enumerate(zip(FJ,(3.9,4.,3.8,3.3)))]
# ---- 脚とブーツ
LT=[(470,2,60,-32,40),(430,3,58,-28,38),(400,4,56,-25,36),(360,5,54,-21,36),(334,6,52,-20,38),(304,10,49,-21,36),(284,12,50,-22,34),(264,18,56,-26,28),(244,26,64,-31,23),(224,30,70,-36,18),(204,34,73,-37,13),(179,38,72,-34,5),(150,38,71,-32,4)]
AL=.09   # つま先を少し内へ
def leg():
    s=W.loft('leg-1',[((-b,z),(-a,z),c,d) for z,a,b,c,d in LT],'leg',26,40,2.1)
    if W.BAKE: H,Q=512,256; G=s[0].grid; z=np.interp(np.linspace(0,1,H),np.linspace(0,1,len(G)),G[...,2].mean(1))[:,None]; u=np.linspace(0,1,Q)[None]; m=N.gaussian_filter((z>322+7*np.cos(u*2*np.pi*2)).astype(float),1.5)[...,None]; Image.fromarray((hx(SKIN)*(1-m)+hx(SKSH)*m).astype('uint8')).save(T+'leg.png')
    return s
def boot():
    P=[]; f=[(168,83,42,-33,5),(134,84.5,36,-40,9),(114,83.5,39.5,-39.5,7.5),(100,83,42,-38,5),(88,82.5,43,-36.5,3.5),(66,82.5,44,-37.5,6.5),(56,82.5,43,-39,12),(44,81,44,-41,15),(30,78,47,-37,8)]
    s=W.loft('shaft-1',[((-a,z),(-b,z),c,d) for z,a,b,c,d in f],'shaft',30,34,2.2); px(lambda x,y:234+x); bake('shaft',s[0].grid,'boot',CB,size=(640,768),views=('front','side','back'),clean=150,blur=1.1,fix=lambda L,Q,n:np.where((L>=3),0,L)); P+=s
    # 折り返し：前と後ろで割れる
    z0,z1=176,133.5; prof=PI([0,.18,.45,1],[0,-1.2,.5,6.]); xo,xi,yb,yf=-87,-29,-49.,22.
    def F(u,v):
        a=2*np.pi*u+np.pi; s_,c=np.sin(a),np.cos(a); sp=max(0,1-np.arccos(min(abs(c),1))/(.62 if c>0 else .9)); m=(abs(s_)**2.2+abs(c)**2.2)**(-1/2.2); g=prof(v); zz=z0-2*s_+((z1+(24 if c>0 else 11)*sp)-z0)*v; return ((xo+xi)/2+s_*m*((xi-xo)/2+g),(yb+yf)/2+c*m*((yf-yb)/2+g-(6.*v if c>0 else 0)),zz)
    s=edge(W._sheet('bcuff-1',F,W._n(57),12,'bcuff','creamsh',2.,closed=True,ol=.9,out=lambda V:np.stack([V[:,0]*0-58,V[:,1]*0-13,V[:,2]],1)),.9); q=Paint(s[0].grid,NAVY,(1024,256)); us=np.linspace(0,1,201); top=lambda u:.17+.40*np.maximum(0,1-np.minimum(u,1-u)/.17)+.56*np.maximum(0,1-abs(u-.5)/.17); q.poly([(0,0)]+[(u,top(u)) for u in us]+[(1,0)],CREAM)
    q.line([(u,top(u)) for u in us],1.6,'#2a1a24'); q.border(5.,'b'); [q.line([(.5+m*.012,.80),(.5+m*.030,1.)],5.,GOLDC) for m in (-1,1)]; q.line([(.5,.28),(.5,.74)],4.6,GOLDC,'both'); [q.line([(.5+m*.055,.34),(.5+m*.03,.62),(.5,.82)],3.2,GOLDC,'both') for m in (-1,1)]; [q.line([((m*.02)%1,.22),((m*.004)%1,.6)],3.,GOLDC,'both') for m in (-1,1)]; W.BAKE and q.save(T+'bcuff.png'); P+=s
    P+=star('bstar-1',(-61,8.9,121),(1,0,0),(0,.10,1),11.5,20.,t=.6,k=.33); P+=star('bstarn-1',(-61,9.6,120),(1,0,0),(0,.10,1),5.,9.,'navy',.2,.4)
    a=np.linspace(-np.pi,np.pi,37); r=lambda t,g,dz:np.array([-63.2-(21.5+g)*np.sin(t),-16+(21.5+g)*np.cos(t),78+dz]); n=np.stack([-np.sin(a),np.cos(a),0*a],1); P+=ribbon('bstrap',np.array([r(t,0,0) for t in a]),n,18,3.6,'strap',.8,closed=True); [P.extend(ribbon('bstrapg',np.array([r(t,.8,k) for t in a]),n,2.2,3.6,'gold',0.,closed=True)) for k in (8.,-8.)]
    t=D(58); ax=U(np.array([-np.cos(t),-np.sin(t),0])); nn=np.array([-np.sin(t),np.cos(t),0]); P+=boxframe(r(t,3.6,0),ax,(0,0,1),nn,25,26,3.8,3.,'gold')[:4]; P+=ribbon('prong',np.array([r(t,4.5,0)+ax*k for k in (-9,0,6)]),np.tile(nn,(3,1)),3.,2.,'gold',.4)
    # 足
    X=-59.; R=lambda p:(X+p[0]*np.cos(AL)+(p[1]+15)*np.sin(AL),-15+(p[1]+15)*np.cos(AL)-p[0]*np.sin(AL),p[2])
    Wd=lambda y:I(y,[-46.5,-44,-36,-15,10,30,48,60,66,68.5],[.4,11,17.5,22,23.5,25.5,26,22.5,16,7]); Hh=lambda y:I(y,[-46.5,-44,-38,-20,2,12,20,30,40,52,60,66,68.5],[34,52,62,67,66,58,50,41.5,36.5,33.5,30,23,16]); B=lambda y:I(y,[-47,-18,-4,10,24,69],[27.5,26,22,15,12,14.5])
    def up(u,v): y=-46.5+115*(.5-.5*np.cos(np.pi*v)); a=np.pi*(u-.5); k=np.sign(np.sin(a))*abs(np.sin(a))**.72; h=max(np.cos(a),0)**.58; return R((k*Wd(y),y,B(y)+(Hh(y)-B(y))*h))
    s=W.sheet('foot-1',up,28,34,'foot',out=lambda V:np.stack([V[:,0]*0+X+np.sin(AL)*(V[:,1]+15),V[:,1],V[:,2]*0+14],1)); px(lambda x,y:236+x); bake('foot',s[0].grid,'boot',CB,size=(640,1024),views=('front',),keep=(0,0,1),clean=150,blur=1.1,fix=lambda L,Q,n:np.where(L>=6,0,L)); px(); P+=s
    ys=np.r_[-47.5,-46.5,-43,-37,-25,[-15,-11.2,-9.8,-4],4,14,30,46,57,64,69,71]; w=np.array([Wd(np.clip(y,-45.5,67.5)) for y in ys])+2.6; w[0]=7; w[-1]=8; ring=[(a_,y) for a_,y in zip(w,ys)]+[(-a_,y) for a_,y in zip(w[::-1],ys[::-1])]; k=len(ring); bt=lambda y:I(y,[-48,-11.2,-9.8,-4,4,20,60,71],[1.5,2,15,13,6,0,0,2.5]); tp=lambda y:B(y)+2.2
    V=[R((x,y,bt(y))) for x,y in ring]+[R((x,y,tp(y))) for x,y in ring]; FF=[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)]; h=k//2; FF+=[(i,i+1,k-2-i,k-1-i) for i in range(h-1)]; FF+=[(k+i,k+i+1,2*k-2-i,2*k-1-i)[::-1] for i in range(h-1)]; V=np.array(V); c=V.mean(0)
    if ((V[:k]-c)*[1,1,0]*normals(V,FF[:k])[:k]).sum()<0: FF=[z[::-1] for z in FF]
    P.append(Part('sole-1',V,FF,'sole',None,U((V-c)*[1,1,0]+[0,0,.01]),1.)); g=np.array([V[k+i%k]+[0,0,-1.2] for i in range(k+1)]); P+=ribbon('soleg',g,(g-c)*[1,1,0],2.4,1.2,'gold',0.,closed=True)
    # 外側の後ろで結ぶ赤いリボン
    b=np.array([-78,-36,127.]); P+=stream('btail-1',[b,b+[-10,-9,-20],b+[-22,-20,-46],b+[-30,-27,-66]],[8,12,18,22],(-.6,.75,.2),'redc',8,ol=.9); P+=stream('bloop-1',[b,b+[-14,-13,-4],b+[-30,-28,-14]],[9,16,20],(-.4,.7,1.),'redc',0,n=10,ol=.9); return P
def build():
    P=[]
    for n,ps in (('torso',torso()),('collar',collar()),('skirt',skirt()),('coat',coat()),('cape',cape()),('sash',sash()),('arm',arm()),('leg',mir(leg()+boot()))):
        for p in ps: p.grp=n
        P+=ps
    return P
def specs():
    M={}; t=lambda mul,*ns:M.update({n:{'tex':T+n+'.png','mul':mul} for n in ns}); t('#a496b8','coatc','coatd','coata','hood','cape','sleeve','shaft','foot','bcuff'); t('#dcb4a2','coats','apron','frill','neckfr','cufff','torso'); t('#b06070','lin','tailb'); t('#e8a48a','leg')
    for n,b,s in (('navy',NAVY,NAVD),('navyin','#241c2c','#1d1624'),('lining','#4f1c2c','#3c1624'),('gold',GOLDC,'#c67c40'),('goldl','#ffd27c','#f0a850'),('gold_flat','#2a1a24','#20141c'),('redc',RED,'#74243a'),('redd',REDD,REDD),('strap',BROWN,BRD),('sole','#5a3a3e','#40282e'),('skin',SKIN,'#ec9f80'),('neck','#f0b090','#d88a70'),('fore',SKSH,'#d88a70'),('creamsh','#f3cfae',CRSH),('black','#2a2127','#1a1418')): M[n]={'base':b,'shade':s}
    return M
def scene(P,pose=None):
    from core import tri; M=specs(); O=[]
    for p in P:
        s=M[p.mat]; v=np.asarray(p.v,float); n=p.n
        if pose: v,n=pose(p,v,n)
        O.append(dict(v=(v-HOFF)*HS,f=tri(p.f),uv=None if p.uv is None else np.stack([p.uv[:,0],1-p.uv[:,1]],1),n=n,tex=s['tex'] if 'tex' in s else tuple(hx(s['base'])),sh=tuple(hx(s['mul'])/255 if 'tex' in s else hx(s['shade'])/np.maximum(hx(s['base']),1)),th=-.10,soft=.02,ol=p.ol*2.6,ink=(.09,.055,.08)))
    return O
