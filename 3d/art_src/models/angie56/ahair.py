# アンジーの頭：帽子、赤い長い髪、三つ編み。単位は頭の座標（あご先 z=0、目の中心 z=88。設定画02の画素×1.46）
import numpy as np, hair as HB, head as H, face
from core import *
from cloth import ribbon,tube,boxframe,U,sheet,Paint
from cloth import path3 as curve3
import hairs as SH   # ソナの部品（lathe, disc）
from shape import tuft,crystal
face.RING='#4a1660'; face.IR0=(104,38,140); face.IR1=(226,120,236); face.PUP='#2c0c40'; face.GL='#ffd6ff'; face.BROW='#8c2f49'; face.INK='#24101c'
face.FACES[:]=[('open',-1,3,'flat'),('shut',0,2,'flat'),('open',-3,6,'shout'),('squeeze',-1,5,'grit'),('happy',2,0,'smile'),('open',1,1,'talk'),('wide',5,-1,'o'),('open',0,3,'smirk')]
def setup():
    H.SOCK=(-39,88,25,17,4.0)
    HB.C=np.array([0,-14,136.]); HB.E=np.array([92,108,98.]); HB.WH=np.array([0,-20,234.]); H.NECK=(30,36); H.NOSE=[(50,95),(54,98),(58,104),(63,107),(67,106),(78,99),(88,95),(97,92)]
    H.W=interp([(-2,3),(0,7),(3,11),(8,18),(17,33),(28,48),(36,54),(45,58.5),(60,63),(80,67),(100,71),(125,76),(150,80),(180,78),(205,69),(225,54),(238,37),(246,20),(250,6)])
    H.F=interp([(-2,72),(0,75),(7,81),(14,84),(22,86),(31,91),(36,91),(44,94),(54,94.5),(68,94),(80,93),(92,92),(105,96),(125,98),(150,94),(180,83),(205,68),(225,49),(238,31),(246,13),(250,-3)])
RG=np.random.default_rng(11); L=[]
def A(w,line,th=0.42,mat='hair',g='head',name='lock',n=None,wide=0.45):
    '''毛束：道に沿って横方向を順に運ぶ、三日月形の帯。先は細く、断面は山形'''
    line=np.array(line,float); n=n or (26 if g=='long' else 18); p=curve3(line,n); t=np.linspace(0,1,n); wd=w/2*np.where(t<wide,0.45+0.55*np.sin(t/wide*np.pi/2),(1-np.clip((t-wide)/(1-wide),0,1)**1.7)**1.0); tan=U(np.gradient(p,axis=0)); u=U((p[0]-HB.C)*[1,1,.4]); S_=[];U_=[]
    for i in range(n): u=U(u-tan[i]*(u@tan[i])); S_.append(np.cross(tan[i],u)); U_.append(u)
    S_,U_=np.array(S_),np.array(U_); C5=[(-1,0),(-.6,.62),(0,.95),(.6,.62),(1,0),(0,-.4)]; m=6; V=np.array([p[i]+S_[i]*a*wd[i]+U_[i]*k*wd[i]*th for i in range(n) for a,k in C5]); F=[(i*m+k,i*m+(k+1)%m,(i+1)*m+(k+1)%m,(i+1)*m+k) for i in range(n-1) for k in range(m)]
    if (normals(V,F)*(V-np.repeat(p,m,0))).sum()<0: F=[f[::-1] for f in F]
    nn=normals(V,F); N=U(nn*.7+np.repeat(U_,m,0)*.45); q=Part(name,V,F,mat,HB.skyuv(V) if g!='long' else np.stack([V[:,0]*0+.5,np.interp(np.repeat(t,m),[0,1],[.2,.2])],1),N,1.1); q.olw=np.repeat(np.clip(wd/5,.15,1),m); q.path,q.side,q.up,q.wd,q.th,q.w,q.grp=p,S_,U_,wd,th,w,g; L.append(q); return q
def front():
    y_=lambda q:(q[0],q[1] if q[1]<98 else 98+(q[1]-98)*.55,q[2])   # 横から見て前髪が額から離れすぎないように
    f=lambda T,w,root,mid,**k: A(w,[root,y_(mid),y_(T)],**k)
    for m in (1,-1): f((m*80,34,52),42,(m*50,14,200),(m*94,24,126)); f((m*84,8,40),44,(m*54,-6,196),(m*98,0,124))   # こめかみを覆う
    f((13,113,80),34,(-26,62,205),(-12,112,140)); f((-15,112,106),24,(-30,62,205),(-28,108,150)); f((30,110,112),24,(4,64,205),(20,110,152)); f((2,113,112),22,(-8,64,205),(0,113,155))
    f((-50,92,50),30,(-44,52,205),(-86,74,120)); f((-58,76,28),30,(-46,46,200),(-94,56,110)); f((-40,103,112),24,(-34,58,205),(-46,100,155)); f((-66,86,104),28,(-44,52,205),(-70,84,150))
    f((52,92,50),26,(40,52,205),(86,74,118)); f((62,74,24),26,(44,46,200),(94,54,108)); f((50,100,112),26,(26,58,205),(46,100,155)); f((70,82,98),26,(44,50,205),(76,80,150))
    A(24,[(-50,40,205),(-100,52,140),(-128,56,112),(-152,54,112),(-168,50,132)],0.6); A(18,[(-60,30,200),(-108,34,120),(-134,36,82),(-120,36,60),(-92,38,62)],0.6); A(26,[(70,20,190),(118,24,110),(146,20,60),(166,14,26),(158,10,-2)],0.6); A(20,[(64,34,190),(108,40,120),(140,38,90),(166,34,50),(158,30,24)],0.6)
    for m in (1,-1): A(40,[(m*60,20,190),(m*100,22,110),(m*98,26,30),(m*88,34,-40),(m*(58 if m<0 else 100),60 if m<0 else 20,-92)],0.4)
def longhair():   # 首の後ろから広がり、うねって先で巻く長い毛束
    def lk(a,ln,R,w,hook,mat='hair',ph=0,th=0.42,r0=1.0):
        s,c=np.sin(a),np.cos(a); o=np.array([s,c*0.80,0]); t=np.array([c,-s*0.80,0]); q=lambda r,z,tt=0:np.array([0,-24,0.])+o*r+t*tt+np.array([0,0,z]); k=ln/430
        A(w,[q(72*r0,168),q(114*r0,100,ph*.1),q(127*r0,25,ph*.5),q(max(R*.47,134),-70*k,ph),q(R*.80,-200*k,-ph*.4),q(R*.90,-300*k,-ph),q(R*.90,-385*k,0),q(R*.95+hook*.7,-436*k,ph*.6),q(R*.97+hook*1.5,-418*k,ph*.9),q(R*.95+hook*1.55,-370*k,ph)],th,mat,'long',wide=.62)
    for i,a in enumerate(np.linspace(112,248,8)): lk(np.radians(a),RG.uniform(390,440),205,92,14,'hairsh',14,.3,.92)
    for i,a in enumerate(np.linspace(110,250,12)): lk(np.radians(a),[470,400,440,380][i%4],[285,330,300,345][i%4],88,[50,64,56,46][i%4],'hair',(38 if i%2 else -38))
    for i,a in enumerate(np.linspace(108,252,9)): lk(np.radians(a),[270,330][i%2],[300,270][i%2],74,[60,50,56][i%3],'hair',(-26 if i%2 else 26),.45,1.05)
    for i,a in enumerate(np.linspace(114,246,6)): lk(np.radians(a),[360,300][i%2],[205,235][i%2],78,40,'hair',(24 if i%2 else -24),.42,1.08)
    for m in (1,-1):   # 肩の前へ落ちる毛束（ケープの上）
        M=lambda l:[(m*x,y,z) for x,y,z in l]
        A(58,M([(74,-4,170),(114,8,80),(124,44,-10),(132,104,-90),(148,134,-180),(182,126,-270),(222,110,-334),(258,100,-326),(266,96,-292)]),.42,'hair','long',wide=.62)
        A(50,M([(74,-16,170),(118,-14,80),(136,18,-10),(154,86,-90),(188,104,-165),(234,92,-214),(268,86,-196),(268,84,-160)]),.45,'hair','long',wide=.6)
def back():   # 帽子の下から首までの覆い
    for i,a in enumerate(np.linspace(84,276,13)):
        r=np.radians(a); o=np.array([np.sin(r),np.cos(r)*0.95,0]); q=lambda R,z:np.array([0,-16,0.])+o*R+np.array([0,0,z]); A(60,[q(60,180),q(98,120),q(108,50),q(112,-10),q(118,-90),q(130,-190)],0.4,'hair' if i%2 else 'hairsh','long')
    V=[];F=[];n=33;m=8
    for i in range(m+1):
        z=np.interp(i/m,[0,1],[190,-110])
        for j in range(n): a=np.radians(82)+np.radians(196)*j/(n-1); R=np.interp(z,[-110,40,140,190],[104,98,90,60]); V.append((np.sin(a)*R,-14+np.cos(a)*R,z))
    for i in range(m):
        for j in range(n-1): q=i*n+j; F.append((q,q+1,q+n+1,q+n))
    V=np.array(V)
    if (normals(V,F)*(V-np.array([0,-14,40]))*[1,1,0]).sum()<0: F=[f[::-1] for f in F]
    for f,nm in ((F,'shell'),([q[::-1] for q in F],'shell_in')): p=Part(nm,V,f,'hairdark',None,None,0.0); p.grp='head'; L.append(p)
def braid():
    P=[]; c=curve3([(86,34,96),(94,54,40),(90,84,-20),(86,112,-80),(86,122,-140)],60); tan=U(np.gradient(c,axis=0)); up=np.array([0.35,0.94,0]); n=7
    for i in range(n):
        j=int(4+i*48/n); w=27-0.8*i; 
        for m in (1,-1):
            k=j+(3 if m<0 else 0); s=U(np.cross(tan[k],up))*m; p0=c[max(0,k-4)]+s*w*0.62; q=tube('braid',[(*p0,3,3),(*(p0+(c[k]-c[max(0,k-4)])*.5+s*2),w*.42,w*.50),(*(c[k]+s*w*.28),w*.46,w*.54),(*(c[min(59,k+6)]-s*w*.10+up*1.5),w*.28,w*.34),(*(c[min(59,k+9)]-s*w*.22),2,3)],'hair',12,12,ref=up,cap=False,ol=1.0); P+=q
    P+=tube('braidband',[(*(c[-1]+np.array([0,0,8])),9,9),(*(c[-1]+np.array([0,0,5])),11.5,11.5),(*(c[-1]-np.array([0,0,5])),11.5,11.5),(*(c[-1]-np.array([0,0,8])),9,9)],'gold',14,8)
    e=c[-1]
    for dx,ln,w in ((0,76,30),(-7,62,20),(8,64,20)): q=HB.lock((0,0,0),w,line=curve3([e,e+np.array([dx*1.3,3,-28.]),e+np.array([dx*.8,1,-ln])],44),fl=True,th=0.6,mat='hair'); P.append(q)
    for p in P: p.grp='braid'; p.uv=np.full((len(p.v),2),(0.5,0.3))
    return P
# ---------- 帽子
HC=np.array([-8,-14,162.]); HN=U(np.array([0.27,-0.13,1.0])); HX=U(np.cross([0,1.,0],HN)); HY=np.cross(HN,HX)   # つばの中心と傾き
def hw(a,r,h=0): return HC+(HX*np.sin(a)+HY*np.cos(a))*r+HN*h
def brim():
    def f(u,v):
        a=2*np.pi*u; r=76+(262+8*np.sin(3*a+.6))*v-76*v; return hw(a,r,-2-20*v**2-34*v*v*max(0,np.cos(a-.35))**2+26*v*v*max(0,np.cos(a+1.1))**2+9*v*np.sin(2*a+.5)+7*v*np.sin(3*a))
    s=sheet('brim',f,81,14,'brim','brimin',3.0,closed=True,out=lambda V:V-HN*5,ol=1.2); q=Paint(s[0].grid,'#2b2850',(2048,512)); q.border(13,'b')
    from facetex import smooth
    for k in range(6):   # 縁の飾り
        o=(k+.5)/6; g=lambda l:[q.loc((o,1),p) for p in l]
        for m in (1,-1): q.line(g([(m*x,y) for x,y in smooth([(0,52),(16,36),(44,30),(84,14)])]),15,'#eaa63e',True); q.line(g([(m*x,y) for x,y in smooth([(6,62),(30,56),(52,66)])]),8,'#eaa63e',True)
        q.poly(g([(0,84),(12,52),(0,26),(-12,52)]),'#eaa63e')
    q.save('/tmp/ag_brim.png'); im=Paint(s[1].uv is not None and s[0].grid,'#6d3a7a',(1024,256)); im.border(5,'b'); im.save('/tmp/ag_brimin.png'); return s
CR=[(*(HC-HN*6),106,112),(*(HC+HN*34),96,101),(*(HC+HN*78+np.array([4,-16,0])),84,87),(30,-74,280,66,68),(62,-118,304,45,47),(108,-168,286,34,35),(134,-214,246,27,27),(150,-240,206,20,20),(176,-258,176,13,13),(200,-272,164,6,6)]
def crown():   # 根元の輪はつばと平行、上へ行くほど道に直角
    from scipy.interpolate import PchipInterpolator as PI
    p=np.array(CR,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p[:,:3],axis=0),axis=1))]; t/=t[-1]; nv,nu=46,40; T_=np.linspace(0,1,nv); q=PI(t,p)(T_); tan=U(np.gradient(q[:,:3],axis=0)); G=[]
    for i in range(nv):
        k=np.clip(T_[i]/.28,0,1); nn=U(HN*(1-k)+tan[i]*k); x=U(np.cross([0,1.,0],nn)); y=np.cross(nn,x); wob=0.04*np.clip((T_[i]-.35)/.2,0,1)
        G.append([q[i,:3]+x*np.sin(a)*q[i,3]*(1+wob*np.sin(T_[i]*26+a))+y*np.cos(a)*q[i,4]*(1+wob*np.sin(T_[i]*26+a)) for a in np.linspace(0,2*np.pi,nu+1)])
    G=np.array(G); V=G.reshape(-1,3); F=[(i*(nu+1)+j,i*(nu+1)+j+1,(i+1)*(nu+1)+j+1,(i+1)*(nu+1)+j) for i in range(nv-1) for j in range(nu)]; ct=np.repeat(q[:,:3],nu+1,0); n=normals(V,F)
    if (n*(V-ct)).sum()<0: F=[f[::-1] for f in F]; n=-n
    a=np.arange(nv)*(nu+1); m=U(n[a]+n[a+nu]); n[a]=m; n[a+nu]=m; s=[Part('crown',V,F,'crown',np.array([(j/nu,1-i/(nv-1)) for i in range(nv) for j in range(nu+1)]),n,1.2)]; q=Paint(G,'#2b2850',(1024,1024))
    for v0,am,w,ph in ((0.045,0.012,15,.8),(0.10,-0.035,10,.8),(0.20,0.045,11,.4),(0.235,-0.03,7,1.6)): q.line([(u,v0+am*np.sin(2*np.pi*u+ph)) for u in np.linspace(0,1,60)],w,'#eaa63e')
    q.save('/tmp/ag_crown.png'); e=np.array(CR[-1][:3]); s.append(SH.lathe(e+np.array([4,-4,-12.]),(0,1,0),[(1,-11),(8,-7),(11,0),(8,7),(1,11)],'goldlit',12,0.8)); 
    for p in crystal(e+np.array([4,-4,-20.]),e+np.array([4,-4,-84.]),24,('goldlit','gold','goldd'),4): s.append(p)
    return s
def flower():
    P=[]; a0=np.radians(112); n=U(np.array([0.90,0.10,0.42])); n=U(np.array([0.70,0.58,0.42])); c=hw(np.radians(62),112,30)+n*10; a=U(np.cross([0,0,1.],n)); b=np.cross(n,a)
    for i in range(6):
        t=np.pi/2+i*np.pi/3+0.25; u=a*np.cos(t)+b*np.sin(t); P.append(tuft([c+n*(3 if i%2 else 0),c+u*36+n*17,c+u*76+n*2],n,40,'petal',th=0.10,n=11,wide=0.45,ol=1.0,name='petal'))
        u2=a*np.cos(t+.5)+b*np.sin(t+.5); P.append(tuft([c+n*6,c+u2*9+n*14,c+u2*15+n*24],n,4,'gold',th=.5,n=6,ol=0.3,name='stamen'))
    for q in ([c-n*4,c+np.array([14,8,-40.]),c+np.array([34,-2,-92.])],[c-n*4,c+np.array([30,0,-30.]),c+np.array([54,-22,-84.])]): P.append(tuft(q,n,20,'gold',th=.12,n=10,ol=0.8,name='leaf'))
    # 後ろのリボン
    c=hw(np.radians(158),112,22); n=U(c-HC-np.array([0,0,30.])); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a)
    for m in (1,-1):
        P+=ribbon('bow',curve3([c+n*4,c+a*m*36+b*22+n*22,c+a*m*76+b*10+n*12],10),np.tile(n,(10,1)),np.interp(np.linspace(0,1,10),[0,.6,1],[14,54,46]),5,'redl',1.0)
        P+=ribbon('bowt',curve3([c+n*3,c+a*m*16-b*54+n*16,c+a*m*(34 if m>0 else 22)-b*(140 if m>0 else 116)+n*20],14),np.tile(n,(14,1)),np.linspace(16,30,14),2.4,'redl',1.0)
    P+=crystal(c+n*8-b*14,c+n*8+b*14,22,('goldlit','gold','goldd'),4); return P
def build():
    setup(); L.clear(); front(); back(); longhair(); h=list(L); S=[]
    for p in h[:]:
        if p.name=='lock' and p.mat=='hair' and p.w>=34:   # 毛筋
            for off in (RG.uniform(-.45,-.1),RG.uniform(.1,.45)):
                n0=RG.integers(5,9); n1=min(17,n0+RG.integers(9,15)); V=[];F=[]
                for k,i in enumerate(range(n0,n1)):
                    hh=1.1*np.sin(np.pi*(k+.4)/(n1-n0)); c0=p.path[i]+p.side[i]*off*p.wd[i]+p.up[i]*(p.wd[i]*p.th*(0.95-0.5*abs(off))+0.9); V+=[c0-p.side[i]*hh,c0+p.side[i]*hh]
                    if k: j=2*k; F.append((j-2,j-1,j+1,j))
                V=np.array(V)
                if (normals(V,F)*p.up[n0]).sum()<0: F=[f[::-1] for f in F]
                q=Part('strand',V,F,'hairline',None,None,0.0); q.grp=p.grp; S.append(q)
    for p in h+S:   # 髪の根元はつばの下に押さえる
        d=(p.v-HC)@HN; p.v=p.v-np.outer(np.maximum(d+9,0),HN)
    P=[H.head()]+H.ears()
    for p in P: d=(p.v-HC)@HN; p.v=p.v-np.outer(np.maximum(d+16,0),HN)   # 頭皮がつばの下からのぞかないように
    C_=brim()+crown()+flower()
    for p in P+C_: p.grp='head'
    return P+h+S+C_+braid()
def tex(path):
    from PIL import Image,ImageDraw
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#dd4f68'); d=ImageDraw.Draw(im); rg=np.random.default_rng(3); x=0; up=[];lo=[]
    while x<W_+40: w=rg.uniform(30,90); y=H_*(1-0.60); up+=[(x,y-rg.uniform(4,14)),(x+w*.5,y-rg.uniform(16,40))]; lo+=[(x,y+rg.uniform(0,8)),(x+w*.5,y+rg.uniform(10,50))]; x+=w
    d.polygon(up+lo[::-1],fill='#ee7f8b'); im.save(path)
SPEC={'gold_flat':{'base':'#eaa63e','shade':'#a9672a','th':0.02},'hair':{'tex':'/tmp/ag_hair.png','mul':'#a86a86','th':0.10},'hairsh':{'base':'#a8385a','shade':'#7c2850','th':0.15},'hairdark':{'base':'#6e2448','shade':'#5a1c3e'},'hairline':{'base':'#8c2a4c','shade':'#7a2246'},
 'brim':{'tex':'/tmp/ag_brim.png','mul':'#9590b4','th':0.02},'brimin':{'tex':'/tmp/ag_brimin.png','mul':'#9a88b0','th':0.02},'crown':{'tex':'/tmp/ag_crown.png','mul':'#9590b4','th':0.02},'petal':{'base':'#fff4e2','shade':'#e2c3b4','th':0.05},
 'bowr':{'base':'#b03058','shade':'#7c2148','th':0.02},'redl':{'base':'#b03058','shade':'#7c2148','th':0.02},'gold':{'base':'#eaa63e','shade':'#a9672a','th':0.02},'goldlit':{'base':'#f7c566','shade':'#c98334','th':0.02},'goldd':{'base':'#b8702c','shade':'#8a4f24','th':0.02},'black':{'base':'#2b2850','shade':'#1c1a3a','th':0.02},'skin':{'base':'#fdd6ba','shade':'#e0a084','th':0.02},'face':{'tex':'/tmp/ag_face.png','mul':'#e2a88f','th':-0.35}}
