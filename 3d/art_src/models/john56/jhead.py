# ジョンの頭：設定画02の画素×1.2（あご先 z=0、目 z=121、正面の中心 px=200、横の基準 px=815）
import numpy as np, hair as HB, head as H
from core import *; from cloth import U; from cloth import path3 as curve3; from facetex import P as PX, smooth, S, WPX, HPX
from PIL import Image, ImageDraw
INK='#1c1216'; SKIN='#fcc795'; LN='#8a4a34'
def setup():
    H.SOCK=(-32,118,27,12,3.5); H.M_FACE=22.0; H.EARK=1.05
    HB.C=np.array([0,-10,160.]); HB.E=np.array([78,108,98.]); HB.WH=np.array([12,70,240.]); H.NECK=(60,60); H.NCY=-32.; H.NR=(68,124); H.SCALP=178.; H.EAR=(73,-30,101)
    H.W=interp([(-2,4),(0,14),(6,26),(15,40),(34,55),(50,61),(80,64),(110,66),(140,69),(170,70),(200,66),(222,52),(238,36),(246,20),(250,6)])
    H.F=interp([(-2,82),(0,87),(8,92),(20,92),(33,95),(40,98),(48,95),(54,99),(62,99),(74,97),(90,95),(110,93),(121,92),(135,98),(150,100),(184,94),(205,80),(225,58),(238,38),(246,18),(250,0)])
    H.B=interp([(-2,80),(0,72),(8,52),(20,26),(34,-8),(46,-32),(60,-62),(80,-90),(110,-106),(150,-110),(190,-102),(215,-84),(232,-60),(244,-38),(250,-10)])
    H.NOSE=[(68,98),(73,106),(79,119),(84,122),(92,116),(108,103),(124,96)]
FACES=[('open',0,0,'line'),('shut',0,0,'line'),('open',-3,3,'shout'),('squeeze',-2,2,'grit'),('happy',4,-3,'smile'),('open',2,-1,'talk'),('wide',7,-3,'o'),('open',0,1,'smirk')]
def sheet(path,w=800,h=1280):
    im=Image.new('RGB',(w*4,h*2))
    for i,f in enumerate(FACES): im.paste(draw(None,*f).resize((w,h),Image.LANCZOS),((i%4)*w,(i//4)*h))
    im.save(path)
def draw(path,mode='open',bup=0,btilt=0,mouth='line'):
    im=Image.new('RGB',(WPX,HPX),SKIN)
    def eye(mir):
        lay=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(lay); G=lambda a,b,c=INK:d.polygon(PX(smooth(a)+smooth(b)),fill=c)
        if mode in('open','wide'):
            k=3 if mode=='wide' else 0; wh=smooth([(-56,121),(-46,125.5+k),(-32,127+k),(-18,123.5+k),(-9,115.5)])+smooth([(-9,115.5),(-20,111.5),(-34,110.5),(-47,114),(-56,121)])
            m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(PX(wh),fill=255); e=Image.new('RGBA',im.size,'#fffaf5'); ed=ImageDraw.Draw(e); ed.polygon(PX([(-60,140),(-5,140),(-5,120),(-30,124),(-60,121)]),fill='#cdbcc0')
            cx,cz=-32,118.8; el=lambda x,z,a,b,c:ed.ellipse([(x-a+100)*S,(260-z-b)*S,(x+a+100)*S,(260-z+b)*S],fill=c); el(cx,cz,8.4,9.6,'#12352a'); el(cx,cz-.6,7.3,8.3,'#2f8a5c'); el(cx,cz-4.5,5.4,4.0,'#63c58a'); el(cx,cz+.5,3.1,4.0,'#0e2620'); el(cx+(2.6 if mir else -2.6),cz+4.4,1.9,2.2,'#ffffff'); lay.paste(e,(0,0),m); d=ImageDraw.Draw(lay)
            G([(-63,121),(-52,127.5+k),(-34,131+k),(-17,127+k),(-6,115)],[(-6,115),(-18,123.3+k),(-33,126.6+k),(-48,123.6+k),(-56,119),(-63,121)]); d.line(PX(smooth([(-50,113),(-36,108.6),(-20,110)])),fill='#6b3a2c',width=int(1.3*S)); d.line(PX(smooth([(-54,135+k),(-36,138.5+k),(-18,134+k)])),fill='#b9785a',width=int(1.0*S))
        elif mode=='shut': G([(-60,120),(-46,114),(-32,112),(-18,114),(-9,118)],[(-9,118),(-19,110),(-33,108),(-47,110),(-60,120)])
        elif mode=='happy': G([(-60,113),(-48,123),(-33,127),(-18,123),(-9,113)],[(-9,113),(-19,119),(-33,122.5),(-47,119),(-60,113)])
        else: G([(-58,127),(-38,121),(-14,117)],[(-14,117),(-36,111),(-56,108),(-36,115),(-24,117.5),(-38,118),(-58,127)])
        b=lambda l:[(x,z+bup+btilt*(abs(x)-32)/26) for x,z in l]; d.polygon(PX(b(smooth([(-62,136),(-53,146),(-40,145),(-22,138),(-7,133)])+[(-6,125)]+smooth([(-6,125),(-22,129),(-38,135),(-50,137),(-62,136)]))),fill='#3a221e')
        if mir: lay=lay.transpose(Image.FLIP_LEFT_RIGHT)
        im.paste(lay,(0,0),lay)
    eye(False); eye(True); d=ImageDraw.Draw(im); L=lambda l,w,c=LN:d.line(PX(smooth(l)),fill=c,width=int(w*S),joint='curve')
    L([(-6,75),(-1,72.5),(5,74.5)],1.5)
    if mouth=='line': L([(-27,51),(-10,50),(10,50),(27,52.5)],2.0,'#5a2a24')
    elif mouth=='smirk': L([(-24,49),(-4,48),(14,50),(30,57)],2.0,'#5a2a24')
    elif mouth=='smile': L([(-28,56),(-14,49),(0,47),(14,49),(28,56)],2.0,'#5a2a24')
    else:
        w,t,b_={'shout':(24,60,26),'grit':(24,57,40),'talk':(18,54,38),'o':(12,56,34)}[mouth]; q=smooth([(-w,(t+b_)/2+4),(-w*.6,t),(w*.6,t),(w,(t+b_)/2+4)])+smooth([(w,(t+b_)/2+4),(w*.6,b_),(-w*.6,b_),(-w,(t+b_)/2+4)]); d.polygon(PX(q),fill='#5e1f24')
        d.polygon(PX([(-w*.62,t-.5),(w*.62,t-.5),(w*.6,t-5 if mouth!='grit' else b_+1),(-w*.6,t-5 if mouth!='grit' else b_+1)]),fill='#fff6ee'); d.line(PX(q+q[:1]),fill='#5a2a24',width=int(1.4*S))
    L([(-7,36),(6,36)],1.4,'#b06a4c')
    if path: im.save(path)
    return im
LK=[]
def A(w,line,mat='hair',th=.46,n=20,wide=.5):   # 房：道に沿う三日月形の帯
    p=curve3(np.array(line,float),n); t=np.linspace(0,1,n); wd=w/2*np.where(t<wide,.35+.65*np.sin(t/wide*np.pi/2),(1-np.clip((t-wide)/(1-wide),0,1)**1.7)); tan=U(np.gradient(p,axis=0)); u=U((p[0]-HB.C)/HB.E**2); S_=[];U_=[]
    for i in range(n): u=U(u*.8+.2*U((p[i]-HB.C)/HB.E**2)); u=U(u-tan[i]*(u@tan[i])); S_.append(np.cross(tan[i],u)); U_.append(u)
    S_,U_=np.array(S_),np.array(U_); C5=[(-1,0),(-.6,.62),(0,.95),(.6,.62),(1,0),(0,-.4)]; m=6; V=np.array([p[i]+S_[i]*a*wd[i]+U_[i]*k*wd[i]*th for i in range(n) for a,k in C5]); F=[(i*m+k,i*m+(k+1)%m,(i+1)*m+(k+1)%m,(i+1)*m+k) for i in range(n-1) for k in range(m)]
    if (normals(V,F)*(V-np.repeat(p,m,0))).sum()<0: F=[f[::-1] for f in F]
    N=U(normals(V,F)*.7+np.repeat(U_,m,0)*.45); q=Part('lock',V,F,mat,HB.skyuv(V),N,1.1); q.olw=np.repeat(np.clip(wd/5,.15,1),m); q.path,q.side,q.up,q.wd,q.th,q.w=p,S_,U_,wd,th,w; LK.append(q)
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
    # 後ろへ流れて跳ねる大きな房（設定画02の横・背面の毛先を読んだ位置）
    bk,sd=HB.bk,HB.sd; W=np.array([0,26,246.]); G=lambda w,*p,**k: LK.append(HB.curl(w,p,**{'th':.5,'root':.5,**k}))
    for x in (-68,-46,-23,0,23,46,68): G(52,bk(x*.95,140,1.03),bk(x*1.02,100,1.08),(x*1.1,-118+abs(x)*.35,62),(x*1.02,-108+abs(x)*.4,34),(x*1.12,-132+abs(x)*.5,10),mat='hairsh')
    for s in (1,-1): G(34,sd(s,-56,120,1.0),(s*82,-84,70),(s*80,-92,44),(s*98,-108,30),mat='hairsh'); G(26,sd(s,-40,116,1.0),(s*80,-62,72),(s*78,-66,50),(s*92,-78,40),mat='hairsh')
    for s in (1,-1):
        G(50,bk(s*34,176,1.06),bk(s*50,116,1.1),(s*34,-122,64),(s*5,-112,24),wide=.6)                      # 首すじへ集まる逆三角
        G(38,sd(s,-34,130,1.02),(s*88,-86,84),(s*96,-102,62),(s*112,-112,62)); G(50,sd(s,-14,172,1.04),(s*98,-82,116),(s*118,-108,95),(s*138,-120,104)); G(54,W+[s*6,-10,-2],sd(s,-30,204,1.07),(s*110,-96,156),(s*138,-122,141),(s*163,-136,159))
        G(50,W+[s*6,-10,0],(s*66,-44,238),(s*100,-92,206),(s*118,-114,196),(s*134,-130,210)); G(54,bk(s*58,186,1.05),bk(s*66,128,1.12),(s*58,-162,92),(s*50,-198,104)); G(56,W+[s*4,-14,0],bk(s*42,204,1.08),bk(s*52,158,1.17),(s*48,-176,134),(s*42,-208,158))
        G(52,W+[s*3,-14,2],(s*26,-70,250),(s*46,-140,216),(s*52,-160,206),(s*56,-184,220)); G(44,W+[s*2,-10,4],(s*20,-40,262),(s*30,-96,250),(s*34,-114,244),(s*40,-136,257))
    G(50,bk(6,196,1.1),bk(-10,146,1.16),(-8,-158,96),(4,-178,86),wide=.55)
    for i,p in enumerate(LK[2:]): k=.01*(i%3); p.v=HB.C+(p.v-HB.C)*(1+k); p.path=HB.C+(p.path-HB.C)*(1+k)
    f=A
    f(40,[(0,40,236),(-44,24,262),(-88,6,256),(-116,-6,258),(-126,-10,280)]); f(44,[(0,62,222),(-48,56,246),(-96,42,228),(-136,30,202),(-162,24,216)]); f(44,[(-24,62,212),(-82,54,204),(-124,40,166),(-158,28,148),(-180,20,164)]); f(36,[(-56,50,190),(-94,42,150),(-122,34,112),(-148,24,92)]); f(24,[(-60,36,172),(-73,20,136),(-75,4,108),(-71,8,84)],'hairsh')
    f(46,[(14,84,190),(36,80,246),(18,64,284),(-16,44,292),(-44,20,278)]); f(28,[(18,84,190),(46,88,224),(66,86,254),(56,88,284)])
    f(38,[(24,80,190),(62,70,224),(102,54,212),(126,42,186),(138,36,200)]); f(34,[(36,78,186),(76,66,194),(106,48,162),(130,34,130)]); f(36,[(48,70,180),(84,52,156),(114,36,124),(136,24,114),(152,16,134)]); f(18,[(56,76,182),(72,68,150),(73,62,122)]); f(24,[(60,36,172),(73,20,136),(75,4,108),(71,8,84)],'hairsh')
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
    P_=[H.head()]+H.ears()+h+S_
    for p in P_: p.grp='head'
    return P_
def tex(path):
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#f3a746'); d=ImageDraw.Draw(im); rg=np.random.default_rng(5); x=0; up=[];lo=[]
    while x<W_+40: w=rg.uniform(30,90); y=H_*.36; up+=[(x,y-rg.uniform(4,14)),(x+w*.5,y-rg.uniform(16,34))]; lo+=[(x,y+rg.uniform(0,8)),(x+w*.5,y+rg.uniform(8,36))]; x+=w
    d.polygon(up+lo[::-1],fill='#fbc56e'); im.save(path)
SPEC={'hair':{'tex':'/tmp/jo_hair.png','mul':'#a87058','th':.10},'hairsh':{'base':'#7a4434','shade':'#54302c','th':.1},'hairdark':{'base':'#6a3a30','shade':'#4c2a28'},'hairline':{'base':'#9a5a30','shade':'#6e3e28'},'face':{'tex':'/tmp/jo_face.png','mul':'#d99c7c','th':-0.35},'skin':{'base':SKIN,'shade':'#d6905e','th':.02},'black':{'base':'#2a2350','shade':'#19152f','th':.02},'gold_flat':{'base':'#eaa63e','shade':'#a9672a'}}
