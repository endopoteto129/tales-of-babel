# ジョンの頭：設定画02の画素×1.2（あご先 z=0、目 z=121、正面の中心 px=200、横の基準 px=815）
import numpy as np, faceshade as FS, hair as HB, head as H
from core import *; from cloth import U; from cloth import path3 as curve3; from facetex import P as PX, smooth, S, WPX, HPX
from PIL import Image, ImageDraw
INK='#1c1216'; SKIN='#fbc9a4'; LN='#8a4a34'
def setup():
    H.SOCK=(-38,119,25,11,4.0); H.M_FACE=15.0; H.EARK=1.14
    HB.C=np.array([0,-10,160.]); HB.E=np.array([78,108,98.]); HB.WH=np.array([12,70,240.]); H.NECK=(58,54); H.NCY=-32.; H.NR=(66,120); H.SCALP=178.; H.EAR=(77,-12,102)
    H.P_FACE=1.95; H.P_JAW=1.72; H.NTOP=92.; H.CHIN=8.0; H.NBD=(-16,22,4); H.NMAT='neckd'
    H.W=interp([(-2,14),(0,20),(4,26),(12,37),(22,49),(32,59),(40,64),(52,67.5),(66,69.5),(90,72),(120,73.5),(150,73),(170,71),(200,66),(222,52),(238,36),(246,20),(250,6)])
    H.F=interp([(-2,83),(0,88),(7,94),(20,95),(33,95.5),(46,97),(57,98.5),(66,99),(76,98.5),(90,97),(110,94),(120,94.5),(131,101),(141,102),(160,97),(184,91),(205,79),(225,58),(238,38),(246,18),(250,0)])
    H.W=interp([(-2,11),(0,15),(4,20),(10,28.5),(18,39),(30,52),(40,60.5),(52,66),(66,69.5),(90,72),(120,73.5),(150,73),(170,71),(200,66),(222,52),(238,36),(246,20),(250,6)]); H.LOWM=.56; H.UY=13.; H.JAWK=0.; H.LIPS=(49,16,6.,2.2); H.DENT=(33,14,5.,-1.6); H.CHINB=(10,17,8.,1.8)
    H.S45=[(3,68),(8,71),(14,74),(20,77.5),(28,81.5),(36,86),(44,90),(52,92),(60,92.5),(70,92),(80,91),(90,90.5),(100,90.5),(112,91),(125,92.5),(140,94),(155,93),(170,90),(184,86),(205,73),(225,55),(238,37),(246,19),(250,5)]   # 斜め45度の輪郭（ナインと同じ作り方）
    H.B=interp([(-2,74),(0,68),(8,53),(20,34),(33,14),(42,-2),(55,-18),(66,-32),(80,-56),(100,-90),(120,-106),(150,-110),(190,-102),(215,-84),(232,-60),(244,-38),(250,-10)])
    H.NOSE=[(66,103),(71,109),(78,120),(83,122.5),(90,117.5),(106,106.5),(118,98)]
FACES=[('open',0,0,'line'),('shut',0,0,'line'),('open',-3,3,'shout'),('squeeze',-2,2,'grit'),('happy',4,-3,'smile'),('open',2,-1,'talk'),('wide',7,-3,'o'),('open',0,1,'smirk')]
def sheet(path,w=800,h=1280):
    im=Image.new('RGB',(w*4,h*2))
    for i,f in enumerate(FACES): im.paste(draw(None,*f).resize((w,h),Image.LANCZOS),((i%4)*w,(i//4)*h))
    for i in range(8): b=((i%4)*w,(i//4)*h,(i%4+1)*w,(i//4+1)*h); im.paste(FS.on(im.crop(b)),b[:2])   # 前髪の影
    im.save(path)
def draw(path,mode='open',bup=0,btilt=0,mouth='line'):
    im=Image.new('RGB',(WPX,HPX),SKIN)
    def eye(mir):
        lay=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(lay); G=lambda a,b,c=INK:d.polygon(PX(smooth(a)+smooth(b)),fill=c)
        if mode in('open','wide'):
            k=3 if mode=='wide' else -1.3; wh=smooth([(-59,122),(-51,126.5+k),(-40,128+k),(-28,125+k),(-19,118.5)])+smooth([(-19,118.5),(-27,113),(-38,111),(-50,114.5),(-59,122)])
            m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(PX(wh),fill=255); e=Image.new('RGBA',im.size,'#fffaf5'); ed=ImageDraw.Draw(e)
            cx,cz=-37.5,118.6; el=lambda x,z,a,b,c:ed.ellipse([(x-a+100)*S,(260-z-b)*S,(x+a+100)*S,(260-z+b)*S],fill=c); el(cx,cz,8.6,9.6,'#1d3f30'); el(cx,cz-.6,7.4,8.3,'#4d9a5c'); el(cx,cz-4.6,5.6,3.6,'#86c987'); el(cx,cz+.3,3.4,4.3,'#12281f')
            lid=Image.new('L',im.size,0); ImageDraw.Draw(lid).polygon(PX([(-64,134),(-14,134),(-16,117),(-28,121.5+k),(-40,124+k),(-52,122.5+k),(-62,118)]),fill=105); e=Image.composite(Image.new('RGBA',im.size,'#2a2438'),e,lid); ed=ImageDraw.Draw(e); el(cx+(2.4 if mir else -2.4),cz+3.4,1.7,1.9,'#ffffff'); lay.paste(e,(0,0),m); d=ImageDraw.Draw(lay)
            G([(-65,123.5),(-53,129.5+k),(-40,131.4+k),(-27,128+k),(-16,118)],[(-16,118),(-28,124.6+k),(-40,127.2+k),(-51,125.6+k),(-57,121),(-65,123.5)]); d.line(PX(smooth([(-54,115.5),(-46,111.6),(-36,109.8),(-26,111.6)])),fill='#6b3a2c',width=int(1.5*S))
        elif mode=='shut': G([(-62,120),(-50,114.5),(-39,113),(-28,114.5),(-18,118)],[(-18,118),(-28,111),(-39,109),(-51,111),(-62,120)])
        elif mode=='happy': G([(-62,114),(-51,122),(-40,125),(-28,122),(-18,114)],[(-18,114),(-28,118),(-40,120.7),(-51,118),(-62,114)])
        else: G([(-62,127),(-44,121.5),(-20,117.5)],[(-20,117.5),(-42,112),(-60,109),(-42,115.5),(-31,117.7),(-44,118),(-62,127)])
        b=lambda l:[(x,z+bup+btilt*(abs(x)-32)/26) for x,z in l]; d.polygon(PX(b([(-64,140),(-54,146.5),(-49,147)]+smooth([(-49,147),(-34,141),(-20,135),(-10,132)])+[(-11,125.5)]+smooth([(-11,125.5),(-22,127.5),(-36,132.5),(-50,138)])+[(-64,140)])),fill='#3a221e')
        if mir: lay=lay.transpose(Image.FLIP_LEFT_RIGHT)
        im.paste(lay,(0,0),lay)
    eye(False); eye(True); d=ImageDraw.Draw(im); L=lambda l,w,c=LN:d.line(PX(smooth(l)),fill=c,width=int(w*S),joint='curve')
    # 鼻筋の線と、その脇の影
    d.polygon(PX(smooth([(-7.5,122),(-5,108),(-4,92),(-3,80),(.5,71)])+smooth([(.5,71),(-4.5,74),(-7.6,82),(-6.6,96),(-7.5,122)])),fill='#dd9468'); L([(-9.5,130),(-7.2,120),(-5,106),(-4,92),(-3,80),(.8,71)],1.3,'#7a3f2c'); L([(8,74.5),(10,76.5),(13,76)],1.3,'#7a3f2c')
    if mouth=='line': L([(-28,51),(-12,50),(12,50),(29,51)],2.2,'#5a2a24')
    elif mouth=='smirk': L([(-24,49),(-4,48),(14,50),(30,57)],2.0,'#5a2a24')
    elif mouth=='smile': L([(-28,56),(-14,49),(0,47),(14,49),(28,56)],2.0,'#5a2a24')
    else:
        w,t,b_={'shout':(24,60,26),'grit':(24,57,40),'talk':(18,54,38),'o':(12,56,34)}[mouth]; q=smooth([(-w,(t+b_)/2+4),(-w*.6,t),(w*.6,t),(w,(t+b_)/2+4)])+smooth([(w,(t+b_)/2+4),(w*.6,b_),(-w*.6,b_),(-w,(t+b_)/2+4)]); d.polygon(PX(q),fill='#5e1f24')
        d.polygon(PX([(-w*.62,t-.5),(w*.62,t-.5),(w*.6,t-5 if mouth!='grit' else b_+1),(-w*.6,t-5 if mouth!='grit' else b_+1)]),fill='#fff6ee'); d.line(PX(q+q[:1]),fill='#5a2a24',width=int(1.4*S))
    L([(-8,37.5),(9,37.5)],1.4,'#9a5438')
    if path: im.save(path)
    return im
LK=[]; KIT=None
def A(w,line,mat='hair',**k): LK.extend(HB.blade(w*1.1,line,mat=mat,**{**dict(ink=(.0,.3),mass=.4),**k}))
def cap():   # 生え際から後ろを覆う下地
    na,nb=48,16; V=[];F=[]
    for i in range(nb+1):
        for j in range(na):
            a=2*np.pi*j/na; b=abs((a+np.pi)%(2*np.pi)-np.pi); zl=np.interp(b,[0,.5,.9,1.25,2.05,2.35,2.7,np.pi],[190,188,176,146,122,90,44,30]); lo=np.arcsin(np.clip((zl-160)/98,-.999,1)); ph=np.pi/2+(lo-np.pi/2)*i/nb; r=np.cos(ph); V.append(HB.C+HB.E*1.0*np.array([np.sin(a)*max(r,.62 if ph<-.5 else 0),np.cos(a)*max(r,.72 if ph<-.5 else 0),np.sin(ph)*(1 if ph>-.98 else 1)]))
    V=np.array(V); V[:,2]=np.maximum(V[:,2],20)
    for i in range(nb):
        for j in range(na): F.append((i*na+j,i*na+(j+1)%na,(i+1)*na+(j+1)%na,(i+1)*na+j))
    if (normals(V,F)*(V-HB.C)).sum()<0: F=[f[::-1] for f in F]
    g=U((V-HB.C)/HB.E**2); back=V[:,2]<70
    for nm,mt,k in (('cap','hair',False),('capd','hairdark',True)): LK.append(Part(nm,V,[f for f in F if back[list(f)].all()==k],mt,HB.skyuv(V),g,.8))
def gl(T,w,l=1.06,O=None,bend=0.,hook=12,mat='hair',lead=.30,**k):
    """頭の面に沿って、額の生え際 O から毛先 T まで一続きに流れる太い房。先だけが面を離れて跳ねる"""
    T=np.array(T,float); O=np.array(O if O is not None else (9*np.sign(T[0]),80,204),float); dn=lambda v:U((v-HB.C)/HB.E); d0,d1=dn(O),dn(T); om=np.arccos(np.clip(d0@d1,-1,1)); sd=U(np.cross(d0,d1)); P=[]
    for t in (0,.24,.5,.74): d=(np.sin((1-t)*om)*d0+np.sin(t*om)*d1)/np.sin(om)+sd*bend*np.sin(np.pi*t); P.append(HB.C+HB.E*U(d)*np.interp(t,[0,lead,1],[.95,l,l+.03]))
    Q=P[-1]*.46+T*.54; Q[2]-=hook*1.25; Q[0]*=.96; Q2=P[-1]*.14+T*.86; Q2[2]-=hook*.95; Q2[0]*=.985   # 毛先は鎌のように反る
    LK.extend(HB.blade(w,P+[Q,Q2,T],mat=mat,**{**dict(ink=(.0,.14),mass=.6,wide=.5,root=.5,tp=1.4,th=.4,n=22,ku=.5,horn=.6),**k}))
def jaw(p):   # あご先の裏で輪郭線が重なって黒い点になるのを防ぐ
    p.olw=p.olw*np.clip((p.v[:,2]-1.5)/5,.06,1); return [p]
def polar(a,z,rx,ry,s): r=np.radians(a); return np.array([s*np.sin(r)*rx,-18-np.cos(r)*(ry-18),z])
def build():
    setup(); LK.clear(); cap(); rj=np.random.default_rng(7); j=lambda q:rj.uniform(-q,q)
    # 襟足：暗い短い房を2段、首に沿わせて下へ
    for T,O,w in (((60,-34,34),(70,-30,108),26),((72,-66,30),(66,-42,110),40),((74,-78,14),(74,-46,100),40)):
        for s in (1,-1):
            T_=np.array([T[0]*s+j(3),T[1],T[2]+j(4)]); O_=np.array([O[0]*s,O[1],O[2]],float); M=(O_*.45+T_*.55)*[1.0,1.0,1]+[0,0,-9]; A(w,[O_,O_*.72+T_*.28+[s*3,-3,-4],M,T_*.82+O_*.18+[0,2,-9],T_],'hairsh',under=None,mass=.75,ink=(.05,.4),ku=.1,horn=.2,wide=.35,tp=1.0,th=.24)
    # 横と後ろの大きな房：設定画の真横(g03)と真後ろ(g05)の房を1本ずつなぞった線。画素×0.4 が長さ
    K=dict(ink=(.0,.16),mass=.6,wide=.42,root=.38,tp=1.1,th=.34,n=34,dn_=.85,ku=.22,horn=.5)
    def side(P,w,xt,l,ss=(1,-1),mat='hair',**k):   # P=(px,py), w=幅(画素), xt=毛先の横への張り出し
        q=np.array(P,float); y=-10-(q[:,0]-500)*.4; z=115+(500-q[:,1])*.4; t=np.r_[0,np.cumsum(np.hypot(np.diff(y),np.diff(z)))]; t/=t[-1]
        xs=78*np.sqrt(np.maximum(np.interp(z,[60,95,150,175],[1.0,.98,.4,.03]),1-((y+10)/108)**2-((z-160)/98)**2))*l; e=np.clip((t-.1)/.9,0,1)**1.15; x=xs*(1-e)+xt*e
        for s in ss: LK.extend(HB.blade(w*.4*1.12,np.stack([x*s,y,z],1),mat=mat,**{**K,**(dict(under='hairb') if mat=='hair' else {}),**k}))
    def rear(P,w,l,lt,ss=(1,-1),yt=None,**k):   # yt=毛先の奥行き（横へ大きく跳ねる房）
        q=np.array(P,float); x=(q[:,0]-500)*.4; z=115+(500-q[:,1])*.4; t=np.linspace(0,1,len(q)); y=-10-108*np.sqrt(np.maximum(.03,1-(x/78)**2*.72-((z-160)/98)**2))*(l+(lt-l)*t**2.6)
        if yt is not None: e=np.clip((t-.2)/.8,0,1)**1.2; y=y*(1-e)+yt*e
        for s in ss: LK.extend(HB.blade(w*.4*1.12,np.stack([x*s,y,z],1),mat='hair',**{**K,**k}))
    side([(520,470),(556,590),(582,655),(545,698)],58,72,1.0,mat='hairsh',under=None); side([(700,440),(800,525),(880,552),(917,522)],64,78,1.0,mat='hairsh',under=None)
    # 横と後ろ：額の生え際から頭の面に沿って流れ、えり足へ集まる向きの房を、下の段から順に重ねる。毛先は流れの向きのまま面を離れて外へ跳ねる
    D0=U(np.array([0,.74,.62])); D1=U(np.array([0,-.62,.74])); X_=np.array([1.,0,0])
    def flow(a,ph,w,l,kick,out_=None,up=15,a0=74,**k):   # a=毛先が面を離れる角度, ph=頭頂から左右への角度, kick=離れてからの長さ
        r=np.radians; f=r(ph); c_=abs(np.sin(f)); out_=out_ or .26+.36*c_; up=up*c_-6*(1-c_); m=lambda g:D0*np.cos(r(g))+(D1*np.cos(f)+X_*np.sin(f))*np.sin(r(g)); g=np.linspace(a-a0,a,5); S=[HB.C+HB.E*m(x)*np.interp(x,[g[0],g[2],a],[.97,l-.02,l]) for x in g]
        tn=U(S[-1]-S[-2]); n_=U((S[-1]-HB.C)/HB.E); d=U(tn*(1-out_)+n_*out_); LK.extend(HB.blade(w,S+[S[-1]+d*kick*.55+[0,0,-up*.35],S[-1]+d*kick+[0,0,up]],mat='hair',**{**K,**dict(under='hairb',wide=.5,tp=1.05,root=.16,th=.32,ku=.12,horn=.35,n=30),**k}))
    # 真後ろ：設定画(heads_v5/john/d.png)の後ろ姿の房を1本ずつなぞった線。中央から左右へ流れ、先が外へ反る。下の段から順に重ねる
    def bk(P,w,l,yt=None,ss=(1,-1),lt=None,**k):
        q=np.array(P,float); q=np.stack([500+(q[:,0]-320)/1.6/.4,500-((865-q[:,1])/1.6-115)/.4],1); rear(q,w*1.55,l,lt or l+.26,ss,yt,**{**dict(under='hairsh',th=.26,root=.3,wide=.5,ku=.0,horn=.2,mass=.95),**k})
    def rs(px,py,l):
        x,z=px*.88,(370-py)*.88; zz=max(z,96.); lo,hi=0.,260.
        for _ in range(30):
            y=(lo+hi)/2; q=np.array([x*.96,-y,zz],float)-HB.C; lo,hi=(y,hi) if np.linalg.norm(q)<HB.rad(U(q),l) else (lo,y)
        return np.array([x,-lo+max(0,96-z)*.36,z])
    def tr(P_,w,l,out=0.,mat='hair',**k):   # d.png を480画素に縮めた図の房。左右で少し変え、先を面から起こす
        for n_,s_ in enumerate((1,-1)):
            if abs(P_[-1][0])<4 and n_: continue
            g=[rs(s_*a+(4 if n_ else 0)*c,b+(6 if n_ else 0)*(c==len(P_)-1),(l-.09,l-.01,l+.01,l)[min(c,3)]) for c,(a,b) in enumerate(P_)]; g[-1]=g[-1]+np.array([s_*out*.6,-out,0]); LK.extend(HB.blade(w*1.12*(1 if s_>0 else .93),g,mat=mat,**{**K,**dict(under='hairsh',th=.46,root=.35,wide=.48,tp=1.3,ku=.0,horn=.3,mass=.9,n=28,dn_=1.),**k}))
    D=dict(mat='hairsh',under=None)
    for d,y,o,w in ((74,350,8,36),(60,358,8,34),(46,346,10,38),(22,362,6,34),(0,352,8,30)): tr([(d*.80,225),(d*1.06,272),(d*1.10,y-30),(d,y)],w,1.0,o,**D)
    for d,y,o,w in ((82,350,6,30),(58,368,4,30),(34,362,6,32),(11,374,3,30)): tr([(d*.86,262),(d*1.06,300),(d*1.08,y-26),(d*.97,y)],w,1.02,o,**D)
    bk=lambda P,w,l,yt=None,ss=(1,-1),**k:rear(np.stack([500+(np.array(P,float)[:,0]-320)/.64,500-((865-np.array(P,float)[:,1])/1.6-115)/.4],1),w*1.55,l,l+.26,ss,yt,**{**dict(under='hairsh',th=.30,root=.3,wide=.5,ku=.0,horn=.2,mass=.95),**k})   # 横へ跳ねる房（d.png の元の画素）
    bk([(344,600),(372,690),(392,752),(456,752)],56,1.09,-104)
    for d,y,o,w in ((62,280,20,48),(36,302,20,48),(10,328,14,46)): tr([(d*.28,110),(d*.80,170),(d*1.02,y-54),(d*1.02,y)],w,1.06,o)
    bk([(328,520),(348,600),(384,668),(462,656)],64,1.15,-112)
    for d,y,o,w in ((64,232,24,54),(36,250,24,56),(8,268,18,54)): tr([(d*.12+2,82),(d*.62,122),(d*.98,y-54),(d*1.06,y)],w,1.115,o)
    bk([(326,490),(350,560),(394,618),(486,584)],72,1.21,-104)
    for d,y,o,w in ((60,172,26,56),(30,192,26,58),(0,206,20,52)): tr([(d*.10+2,78),(d*.60,100),(d*.98,y-48),(d*1.08,y)],w,1.165,o)
    bk([(322,478),(366,506),(410,552),(494,506)],64,1.26,-92)
    # 真横：設定画(heads_v5/john/c.png)の横顔の房をなぞった線。額の生え際から後ろへ流れ、先が上へ反る
    def sk(P,w,l,xt,ss=(1,-1),**k):
        q=np.array(P,float); y=80-(q[:,0]-175)/1.6; z=(880-q[:,1])/1.6; side(np.stack([500-(y+10)/.4,500-(z-115)/.4],1),w*1.55,xt,l,ss,**{**dict(th=.26,root=.3,wide=.5,ku=.0,horn=.2,mass=.95),**k})
    for P,w,l,xt in (([(345,715),(400,760),(470,795),(540,772)],50,1.03,84),([(300,680),(390,715),(490,780),(583,745)],62,1.07,96),([(220,640),(290,690),(350,700),(400,690)],52,1.09,112),([(290,625),(400,655),(510,690),(597,650)],64,1.12,92),
        ([(185,602),(260,625),(350,648),(424,626)],62,1.15,128),([(300,560),(390,595),(500,618),(580,568)],62,1.18,76),([(172,598),(235,555),(315,600),(403,562)],66,1.21,126),([(280,520),(380,555),(460,590),(535,553)],62,1.24,70),
        ([(168,595),(225,528),(320,548),(418,503)],66,1.27,104),([(168,590),(245,500),(350,490),(493,486)],60,1.30,52)): sk(P,w,l,xt)
    side([(275,215),(420,160),(570,205),(658,172)],100,104,1.15,ss=(1,))
    for s in (1,-1): A(26,[(s*66,20,164),(s*76.5,12,136),(s*77,6,112),(s*73.5,10,90)],'hairsh')   # もみあげ
    f=lambda w,p,**k:A(w,p,**{**dict(ink=(.0,.25),mass=.45,ku=.4,horn=.4,root=.36,th=.3,tp=1.25),**k})
    # 本人の右：額の分け目から大きく弧を描いて横へ
    f(46,[(0,82,190),(-14,76,214),(-44,62,238),(-92,42,226),(-132,30,202),(-160,24,218)]); f(50,[(0,85,188),(-14,82,210),(-46,72,226),(-92,56,206),(-134,42,166),(-176,24,166)]); f(42,[(-2,87,187),(-16,88,204),(-46,82,216),(-88,68,188),(-120,48,140),(-146,34,98)])
    # 額に垂れる1束と、その外の束
    f(40,[(6,82,194),(-24,100,222),(-60,100,206),(-80,82,162),(-86,66,118),(-70,68,86)]); f(28,[(6,82,192),(-20,106,212),(-42,113,190),(-42,112,160),(-28,110,136)])
    # 頭頂から前へ跳ねる束
    f(44,[(4,85,187),(14,82,212),(26,72,236),(16,62,276),(-14,46,290),(-44,24,276)],n=24); f(34,[(8,86,186),(20,84,206),(38,82,228),(58,82,258),(52,80,286)]); f(30,[(4,40,214),(-40,26,254),(-84,8,252),(-112,-4,254),(-124,-8,276)])
    HB.puff(LK,1.08); h=list(LK); rv=np.random.default_rng(2)
    for p in h:   # 房ごとの絵（毛筋、陰の側、光の筋）。陰は下を向いた側へ
        if hasattr(p,'path') and p.mat=='hair' and not getattr(p,'under',False):
            n=len(p.wd); u=np.array([.01,.2,.5,.8,.99]); m=n//2
            if p.side[m][2]>0: u=1-u
            k=rv.integers(4); p.uv=np.stack([np.tile((u+k)/4,n),1-np.repeat(np.linspace(.035,.99,n),5)],1)
        elif p.name=='cap': p.uv=np.full((len(p.v),2),(.05,.5))
    FS.bake(h,path='/tmp/jo_face.png',tint=(.93,.70,.60),dz=-9.,soft=4,fade=(56,78)); hd=H.head(); hd.f=[f for f in hd.f if max(hd.v[i][1] for i in f)<-24]; P_=[hd,H.plate(60,-70,60)]+H.neck()+h   # 顔と耳は土台（nface.py）を使う
    for p in P_: p.grp='head'
    return P_
def tex(path): HB.cleantex(path,'#e69c50','#c47a3c','#7c4428','#f0b066','#ffdca6','#9c5a30',tipd=.6,vary=(1.,1.09,.88,1.03))
SPEC={'lash':{'base':'#1c1216','shade':'#1c1216','th':-.35},'neckd':{'base':'#dc9f82','shade':'#cd8f74'},'hair':{'tex':'/tmp/jo_hair.png','mul':'#c4aa94','th':.10},'hairsh':{'base':'#7a4434','shade':'#54302c','th':.1},'hairb':{'base':'#d18a3a','shade':'#9c5c2c','th':.1},'hairdark':{'base':'#6a3a30','shade':'#4c2a28'},'hairline':{'base':'#9a5a30','shade':'#6e3e28'},'face':{'tex':'/tmp/jo_face.png','mul':'#e2ac8e','th':-0.35},'skin':{'base':SKIN,'shade':'#dda083','th':.02},'black':{'base':'#2a2350','shade':'#19152f','th':.02},'gold_flat':{'base':'#eaa63e','shade':'#a9672a'}}
