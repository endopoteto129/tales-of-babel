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
def build():
    setup(); LK.clear(); cap()
    # 額の生え際から頭に沿って後ろへ流れ、毛先だけが外へ跳ねる房（毛先の高さと張り出しは設定画02の背面・横面から）。角度は真後ろ0度、横90度、正面180度
    rj=np.random.default_rng(11)
    def at(a,z,l): r=np.radians(a); q=np.sqrt(max(.1,1-((z-HB.C[2])/HB.E[2])**2)); return HB.C+np.array([HB.E[0]*q*np.sin(r)*l,-HB.E[1]*q*np.cos(r)*l,z-HB.C[2]])
    def lv(z,rx,ry,az,w,mat='hair',hook=17,dz=(62,40,12),da=(92,54,24),jz=11,lift=1.06,**k):
        for s in (1,-1):
            for a in az:
                a=a+rj.uniform(-9,9); r=np.radians(a); zz=z+rj.uniform(-jz,jz); kr=1+rj.uniform(-.05,.04); o=np.array([np.sin(r),-np.cos(r),0]); T=np.array([0,-18,zz])+o*[rx*kr,(ry-18)*kr,0]; tb=np.array([np.cos(r),np.sin(r),0])
                P=[at(min(a+d,np.interp(zz+h,[60,130,175,215],[66,84,112,165])),min(zz+h,HB.C[2]+86),l) for d,h,l in zip(da,dz,(1.0,1.03,lift))]+[T-o*26+tb*20-np.array([0,0,hook]),T]
                for p in P: p[0]*=s
                LK.extend(HB.blade(w*rj.uniform(.9,1.12),P,mat=mat,**{**dict(ku=.8,horn=1.3),**k}))
    low=dict(dz=(100,66,32),da=(8,5,2),under=None,ku=.0,horn=.5,wide=.6)
    lv(10,80,114,(10,32,54),42,'hairsh',hook=-17,**low); lv(32,100,134,(22,44,62),48,'hairsh',hook=-15,**low)
    lv(60,110,156,(36,57),46,hook=4,dz=(80,48,20),da=(40,26,12))
    lv(100,144,186,(8,34,56),62); lv(156,160,192,(12,40,66,86),68); lv(208,142,172,(8,34,60,82),68,jz=4); lv(246,100,132,(30,64),62,dz=(4,8,2),jz=3)
    LK.extend(HB.blade(60,[HB.bk(0,182,1.03),HB.bk(3,125,1.09),(2,-124,76),(0,-116,44),(0,-104,14)],mat='hair',wide=.5))   # えり足へ集まる逆三角
    for s in (1,-1): A(24,[(s*68,-22,150),(s*81,-26,112),(s*84,-34,70),(s*92,-46,36)],'hairsh',under=None)
    f=lambda *a,**k:A(*a,**{**dict(ku=.7,horn=.8),**k})
    f(40,[(0,40,236),(-44,24,262),(-88,6,256),(-116,-6,258),(-126,-10,280)]); f(44,[(0,62,222),(-48,56,246),(-96,42,228),(-136,30,202),(-162,24,216)]); f(44,[(-24,62,212),(-82,54,204),(-124,40,166),(-158,28,148),(-180,20,164)]); f(36,[(-56,50,190),(-94,42,150),(-122,34,112),(-148,24,92)]); f(24,[(-60,36,172),(-73,20,136),(-75,4,108),(-71,8,84)],'hairsh')
    f(46,[(14,84,190),(36,80,246),(18,64,284),(-16,44,292),(-44,20,278)]); f(28,[(18,84,190),(46,88,224),(66,86,254),(56,88,284)])
    f(38,[(24,80,190),(62,70,224),(102,54,212),(126,42,186),(138,36,200)]); f(34,[(36,78,188),(72,58,192),(98,22,168),(122,-8,138)]); f(34,[(50,68,182),(80,38,164),(100,4,142),(126,-22,122),(146,-30,136)]); f(18,[(58,70,184),(75,48,156),(80,28,132)]); f(22,[(66,24,166),(77,14,136),(77,6,112),(74,10,92)],'hairsh')
    f=A
    f(44,[(14,86,188),(-16,104,226),(-56,102,212),(-82,80,160),(-86,62,116),(-68,68,88)]); f(28,[(12,88,186),(-18,110,214),(-42,115,188),(-40,113,158),(-26,111,138)]); f(38,[(8,80,196),(-42,90,230),(-88,76,186),(-100,54,130),(-108,38,92)]); f(20,[(10,88,190),(10,118,208),(6,138,202),(2,150,222)])
    h=list(LK); S_=[]; rg=np.random.default_rng(4)
    for p in h:
        if hasattr(p,'path') and p.mat=='hair' and p.w>=34:
            n=len(p.wd); off=rg.uniform(-.35,.35); n0=int(n*.3); n1=int(n*.78); V=[];Fc=[]
            for k,i in enumerate(range(n0,n1)):
                hh=1.2*np.sin(np.pi*(k+.4)/(n1-n0)); t_=p.th if np.isscalar(p.th) else p.th[min(i,len(p.th)-1)]; c=p.path[i]+p.side[i]*off*p.wd[i]+p.up[i]*(p.wd[i]*t_*(.95-.5*abs(off))+1.0); V+=[c-p.side[i]*hh,c+p.side[i]*hh]
                if k: j=2*k; Fc.append((j-2,j-1,j+1,j))
            V=np.array(V); 
            if (normals(V,Fc)*p.up[n0]).sum()<0: Fc=[q[::-1] for q in Fc]
            S_.append(Part('strand',V,Fc,'hairline',None,None,0.))
    FS.bake(h,path='/tmp/jo_face.png',tint=(.92,.74,.66),dz=-6.); P_=[H.head()]+H.ears()+h+S_
    for p in P_: p.grp='head'
    return P_
def tex(path):
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#f3a746'); d=ImageDraw.Draw(im); rg=np.random.default_rng(5); x=0; up=[];lo=[]
    while x<W_+40: w=rg.uniform(30,90); y=H_*.36; up+=[(x,y-rg.uniform(4,14)),(x+w*.5,y-rg.uniform(16,34))]; lo+=[(x,y+rg.uniform(0,8)),(x+w*.5,y+rg.uniform(8,36))]; x+=w
    d.polygon(up+lo[::-1],fill='#fbc56e'); im.save(path)
SPEC={'neckd':{'base':'#74463a','shade':'#74463a'},'hair':{'tex':'/tmp/jo_hair.png','mul':'#a87058','th':.10},'hairsh':{'base':'#7a4434','shade':'#54302c','th':.1},'hairdark':{'base':'#6a3a30','shade':'#4c2a28'},'hairline':{'base':'#9a5a30','shade':'#6e3e28'},'face':{'tex':'/tmp/jo_face.png','mul':'#d99c7c','th':-0.35},'skin':{'base':SKIN,'shade':'#d6905e','th':.02},'black':{'base':'#2a2350','shade':'#19152f','th':.02},'gold_flat':{'base':'#eaa63e','shade':'#a9672a'}}
