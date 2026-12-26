# ジョンの頭：設定画02の画素×1.2（あご先 z=0、目 z=121、正面の中心 px=200、横の基準 px=815）
import numpy as np, faceshade as FS, hair as HB, head as H
from core import *; from cloth import U; from cloth import path3 as curve3; from facetex import P as PX, smooth, S, WPX, HPX
from PIL import Image, ImageDraw
INK='#1c1216'; SKIN='#fcc795'; LN='#8a4a34'
def setup():
    H.SOCK=(-38,119,25,11,4.0); H.M_FACE=15.0; H.EARK=1.14
    HB.C=np.array([0,-10,160.]); HB.E=np.array([78,108,98.]); HB.WH=np.array([12,70,240.]); H.NECK=(60,60); H.NCY=-32.; H.NR=(66,120); H.SCALP=178.; H.EAR=(77,-12,102)
    H.P_FACE=1.95; H.P_JAW=1.72; H.NTOP=92.; H.CHIN=8.0; H.NBD=(-16,22,4); H.NMAT='neckd'
    H.W=interp([(-2,14),(0,20),(4,26),(12,37),(22,49),(32,59),(40,64),(52,67.5),(66,69.5),(90,72),(120,73.5),(150,73),(170,71),(200,66),(222,52),(238,36),(246,20),(250,6)])
    H.F=interp([(-2,83),(0,88),(7,94),(20,94),(33,93),(40,96),(46,95),(51,99),(57,98.5),(63,102),(72,100),(90,97),(110,94),(120,94.5),(131,101),(141,102),(160,97),(184,91),(205,79),(225,58),(238,38),(246,18),(250,0)])
    H.B=interp([(-2,74),(0,68),(8,54),(20,40),(33,27),(42,14),(55,4),(66,-14),(80,-50),(100,-90),(120,-106),(150,-110),(190,-102),(215,-84),(232,-60),(244,-38),(250,-10)])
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
LK=[]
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
    for T,O,w in (((62,-34,34),(76,-30,112),30),((92,-66,40),(78,-38,120),42),((80,-104,58),(70,-60,116),46),((44,-138,60),(50,-84,110),46),((74,-78,14),(74,-46,100),40),((56,-104,8),(62,-66,96),40),((26,-112,34),(28,-84,112),56),((30,-122,14),(40,-82,92),40),((10,-116,-2),(16,-88,84),34)):
        for s in (1,-1):
            T_=np.array([T[0]*s+j(3),T[1],T[2]+j(4)]); O_=np.array([O[0]*s,O[1],O[2]],float); M=(O_*.45+T_*.55)*[1.0,1.0,1]+[0,0,-9]; A(w,[O_,O_*.72+T_*.28+[s*3,-3,-4],M,T_*.82+O_*.18+[0,2,-9],T_],'hairsh',under=None,mass=.75,ink=(.05,.4),ku=.3,horn=.4)
    # 下の段から上の段へ。前寄りの房は額の生え際から、後ろの房は頭頂の渦から出る。(毛先, 根元, 幅, 面からの高さ, 曲げ)
    F1,F2,F3,F4=(70,-56,150),(66,24,172),(44,64,186),(22,76,200); CR=(6,6,258)
    rows=[((118,-70,64),F1,58,1.0,.1),((90,-124,44),F1,56,1.0,-.1),((66,-138,70),CR,62,1.0,.1),
      ((142,-62,100),F1,62,1.05,.08),((128,-110,86),F2,66,1.03,-.1),((82,-172,112),CR,70,1.04,.12),((34,-150,96),CR,56,1.03,-.1),
      ((168,-34,160),F2,66,1.08,-.08),((160,-88,150),F3,72,1.07,-.1),((112,-166,158),CR,76,1.08,.12),((54,-172,146),CR,70,1.08,.16),
      ((158,-50,206),F3,66,1.09,.1),((142,-104,206),F4,72,1.10,-.1),((92,-150,212),CR,72,1.11,.12),((44,-156,196),CR,66,1.11,.18),
      ((112,-44,250),F4,56,1.12,.1),((84,-112,238),(12,60,220),60,1.13,-.12),((40,-146,222),CR,54,1.13,.15)]
    for i,(T,O,w,l,bd) in enumerate(rows):
        if i==3: LK.extend(HB.blade(46,[(0,-70,246),(2,-122,186),(2,-128,130),(1,-120,76),(0,-106,10)],mat='hair',wide=.6,mass=.6,ink=(.5,.75)))   # えり足へ集まる逆三角
        for s in (1,-1): gl((T[0]*s+j(5),T[1]+j(5),T[2]+j(6)),1.28*w*(1+j(.07)),l+j(.008),(O[0]*s,O[1],O[2]+j(3)),bend=bd*s*1.5,hook=(8 if O is CR else 15)+j(4),ku=.55,horn=.5,kd=((0,-.8,.7) if O is CR else (0,-.65,.85) if O in (F3,F4) else (0,-.35,.95)))
    for s in (1,-1): A(26,[(s*66,20,164),(s*76.5,12,136),(s*77,6,112),(s*73.5,10,90)],'hairsh')   # もみあげ
    f=lambda w,p,**k:A(w,p,**{**dict(ink=(.0,.25),mass=.45,ku=.4,horn=.4,root=.36,th=.3,tp=1.25),**k})
    # 本人の右：額の分け目から大きく弧を描いて横へ
    f(46,[(0,82,190),(-14,76,214),(-44,62,238),(-92,42,226),(-132,30,202),(-160,24,218)]); f(50,[(0,85,188),(-14,82,210),(-46,72,226),(-92,56,206),(-134,42,166),(-176,24,166)]); f(42,[(-2,87,187),(-16,88,204),(-46,82,216),(-88,68,188),(-120,48,140),(-146,34,98)])
    # 額に垂れる1束と、その外の束
    f(40,[(6,82,194),(-24,100,222),(-60,100,206),(-80,82,162),(-86,66,118),(-70,68,86)]); f(28,[(6,82,192),(-20,106,212),(-42,113,190),(-42,112,160),(-28,110,136)])
    # 頭頂から前へ跳ねる束
    f(44,[(4,85,187),(14,82,212),(26,72,236),(16,62,276),(-14,46,290),(-44,24,276)],n=24); f(34,[(8,86,186),(20,84,206),(38,82,228),(58,82,258),(52,80,286)]); f(30,[(4,40,214),(-40,26,254),(-84,8,252),(-112,-4,254),(-124,-8,276)])
    # 本人の左。1本目は下の縁がそのまま額の生え際になる
    f(40,[(6,84,186),(38,82,189),(66,60,172),(88,22,146),(114,-14,130),(146,-28,138)],root=.5)
    f(42,[(8,86,187),(30,78,208),(56,66,222),(98,50,210),(124,40,186),(138,34,200)]); f(38,[(10,87,185),(36,80,196),(66,60,196),(96,30,172),(118,2,148),(142,-10,150)])
    h=list(LK); rv=np.random.default_rng(2)
    for p in h:   # 房ごとの絵（毛筋、陰の側、光の筋）。陰は下を向いた側へ
        if hasattr(p,'path') and p.mat=='hair' and not getattr(p,'under',False):
            n=len(p.wd); u=np.array([.01,.2,.5,.8,.99]); m=n//2
            if p.side[m][2]>0: u=1-u
            k=rv.integers(4); p.uv=np.stack([np.tile((u+k)/4,n),1-np.repeat(np.linspace(.035,.99,n),5)],1)
        elif p.name=='cap': p.uv=np.full((len(p.v),2),(.125,.985))
    FS.bake(h,path='/tmp/jo_face.png',tint=(.95,.82,.75),dz=-6.,side=50); P_=jaw(H.head())+H.ears()+h
    for p in P_: p.grp='head'
    return P_
def tex(path):   # 房の絵を4種類。横=房の幅（左が陰の側）、縦=根元（上）から毛先
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#f3ab4c'); d=ImageDraw.Draw(im); rg=np.random.default_rng(5); w=W_//4; t=np.linspace(0,1,60)
    for k in range(4):
        X=lambda u,v:[(k*w+np.clip(a,0,1)*w,b*H_) for a,b in zip(u,v)]; band=lambda c,a,b,v0,v1,ph=0.:d.polygon(X(c+a*0+.03*np.sin(t*5+ph)-b*np.sin(np.pi*t)**.8,v0+(v1-v0)*t)+X((c+.03*np.sin(t*5+ph)+a*np.sin(np.pi*t)**.8)[::-1],(v0+(v1-v0)*t)[::-1]),fill=band.c)
        d.polygon(X(np.r_[0,0*t,(.20+.08*np.sin(t*4+k))*np.clip(t*3,.3,1)][1:31],t[:30])+[(k*w,H_*.5)],fill='#d98d38')
        e=(.23+.07*np.sin(t*4.5+k*1.7)); d.polygon([(k*w,0)]+X(e,t)+[(k*w,H_)],fill='#d98d38'); d.polygon([(k*w,H_*.2)]+X(e*.42*np.sin(np.pi*np.clip(t*1.1,0,1))**.6,.2+.8*t)+[(k*w,H_)],fill='#b8702e')
        band.c='#fbc66c'; band(.62,.055,.055,.16,.66,k); band.c='#ffdc92'; band(.64,.026,.03,.24,.44,k)
        band.c='#c47a30'; band(.80,.008,.008,.2,.9,k+.9)
        d.polygon([(k*w,0),((k+1)*w,0)]+X(np.linspace(1,0,60),np.full(60,.028)),fill='#7a4630')
        for u0,u1 in ((0,.045),(.955,1)): d.rectangle([(k+u0)*w,0,(k+u1)*w,H_],fill='#9a5a2c')   # 房の境目の溝
    im.save(path)
SPEC={'neckd':{'base':'#d08c62','shade':'#c07a54'},'hair':{'tex':'/tmp/jo_hair.png','mul':'#c89a86','th':.10},'hairsh':{'base':'#7a4434','shade':'#54302c','th':.1},'hairdark':{'base':'#6a3a30','shade':'#4c2a28'},'hairline':{'base':'#9a5a30','shade':'#6e3e28'},'face':{'tex':'/tmp/jo_face.png','mul':'#e2ac8e','th':-0.35},'skin':{'base':SKIN,'shade':'#d6905e','th':.02},'black':{'base':'#2a2350','shade':'#19152f','th':.02},'gold_flat':{'base':'#eaa63e','shade':'#a9672a'}}
