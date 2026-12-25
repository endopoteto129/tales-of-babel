# ソナの頭：ボブの髪、ゴーグル、花と青緑のリボン。単位は設定画02の画素（あご先 z=0）
import numpy as np, hair as HB, head as H, face
face.EYE=(1.07,.98,-.5,0); face.BLUSH='#f0a898'
from core import *
from cloth import ribbon,tube,boxframe,U
from cloth import path3 as curve3
HB.C=C=np.array([0,-14,140.]); HB.E=E=np.array([97,116,104.]); HB.WH=np.array([6,-4,246.])
H.W=interp([(-2,3),(0,7),(3,11),(8,18),(17,33),(28,48),(36,54),(45,58.5),(60,63),(80,67),(100,71),(125,76),(150,80),(180,78),(205,69),(225,54),(238,37),(246,20),(250,6)])
H.F=interp([(-2,71),(0,75),(7,79),(14,81),(22,83),(31,85.5),(37,84.5),(44,87),(54,88.5),(62,88),(75,84.5),(90,81.5),(101,83),(115,89),(130,93),(150,91),(180,82),(205,68),(225,49),(238,31),(246,13),(250,-3)]); H.B=interp([(-2,72),(0,66),(4,56),(9,42),(20,24),(29,8),(40,-4),(50,-14),(60,-24),(68,-40),(80,-68),(100,-98),(130,-112),(155,-114),(185,-106),(210,-88),(228,-64),(240,-42),(246,-26),(250,-12)])
H.NOSE=[(48,88),(54,92),(59,96.5),(63,99),(69,96),(79,88.5),(90,83.5),(99,81.5)]; H.NECK=(30,36); H.SOCK=(-41,89,28,19,3.8); H.M_FACE=16.; H.P_FACE=1.9; H.CHIN=6.; H.NMAT='neckd'; H.EAR=(80,-14,84)
L=[]
def A(*a,**k): p=HB.lock(*a,**k); L.append(p); return p
def path3(p,n=30): return curve3(np.array(p,float),n)
def pol(a,r,z): return np.array([np.sin(a)*r,C[1]+np.cos(a)*r,z])
def rout(a):   # 真上から見たボブの張り出し
    a=(a+np.pi)%(2*np.pi)-np.pi; s=np.degrees(a); return np.interp(s,[-180,-130,-90,-60,60,90,130,180],[138,140,138,118,110,122,134,138])
def bob(a,zt,w,k=1.0,sw=0.12,mid=62,th=0.42,mat='hair',inw=20):
    d0=U(HB.WH-C); d1=U(np.array([np.sin(a)*E[0],np.cos(a)*E[1],0])); P=[]
    for t in np.linspace(0.05,0.92,9):
        d=HB.slerp(d0,d1,np.array([t]))[0]; P.append(C+d*HB.rad(d,1.03*k))
    R=rout(a)*k; P+= [pol(a+sw*0.2,R*0.94,104),pol(a+sw*0.45,R,mid),pol(a+sw*0.8,R-inw*0.35,zt+16),pol(a+sw*1.25,R-inw,zt)]
    A(P[-1],w,line=path3(P,40),fl=True,th=th,mat=mat)
def shell():   # 房の奥の暗い面
    V=[];F=[];n=41;m=10
    for i in range(m+1):
        z=np.interp(i/m,[0,.3,1],[165,120,22])
        for j in range(n):
            a=np.radians(103)+(2*np.pi-2*np.radians(103))*j/(n-1); e=1/np.sqrt((np.sin(a)/E[0])**2+(np.cos(a)/E[1])**2)*np.sqrt(max(0.05,1-((z-140)/E[2])**2)); r=min(rout(a)*0.86,e*0.95) if z>120 else rout(a)*np.interp(z,[22,60,120],[0.70,0.86,0.80])
            V.append(pol(a,r,z+(8 if j%2 else 0)*(i==m)))
    for i in range(m):
        for j in range(n-1): q=i*n+j; F.append((q,q+1,q+n+1,q+n))
    V=np.array(V); nn=normals(V,F)
    if ((V-C)*nn).sum()<0: F=[f[::-1] for f in F]
    return [Part('shell',V,F,'hairdark',None,None,0.0),Part('shell_in',V,[f[::-1] for f in F],'hairdark',None,None,0.0)]
def hair():
    """設定画02の毛束：つむじ→外へふくらむ→毛先で内へ巻く大きな房。耳は出す"""
    L.clear(); L.append(HB.cap()); L.extend(shell()); r=np.radians; fr,bk,sd=HB.fr,HB.bk,HB.sd; W=np.array([2,-6,243.])
    def A(w,*p,**k): L.extend(HB.blade(w*1.08,p,**{**dict(under=None if k.get('mat') else 'hairsh',ink=(.12,.4),mass=.75,th=.45,wide=.55),**k}))
    def bob(a,zt,w,k=1.0,sw=.1,z1=104,z2=62,inw=22,**o):
        d=lambda t:C+(lambda q:q*HB.rad(q,1.03*k))(HB.slerp(U(W-C),U(np.array([np.sin(a)*E[0],np.cos(a)*E[1],0])),np.array([t]))[0]); R=rout(a)*k; s_=np.sign(np.sin(a)+1e-6)*sw
        A(w,d(.04),d(.45),d(.82),pol(a+s_*.3,R*.96,z1),pol(a+s_*.6,R,z2),pol(a+s_,R-inw*.4,zt+18),pol(a+s_*1.4,R-inw,zt),wide=.68,root=.45,n=26,**o)
    for i,a in enumerate(np.linspace(108,252,10)): bob(r(a),3+6*(i%2),54,.93,.08,mat='hairsh',th=.4)          # 内側の暗い毛先
    for i,a in enumerate((114,126,138,150,162,174,186,198,210,222,234,246)): bob(r(a),(10,30,14,38,18,34,20,40,14,34,10,28)[i],46,1.0+.03*(i%2),.2,z2=66+8*(i%2),th=.55,inw=26)
    for i,a in enumerate((120,144,-144,-120)): bob(r(a),(50,64,60,48)[i],40,1.08,.26,z1=116,z2=90,th=.5)
    for s in (1,-1):   # 後ろ中央へ集まる逆三角の重なり
        A(40,W,bk(s*56,205,1.08),bk(s*76,150,1.13),bk(s*44,104,1.16),bk(s*5,78,1.17),th=.42,wide=.6,root=.5); A(38,W,bk(s*40,218,1.11),bk(s*54,172,1.17),bk(s*30,130,1.2),bk(s*2,108,1.2),th=.42,wide=.6,root=.5)
        A(24,sd(s,50,192),sd(s,42,142,1.05),(s*87,37,88),(s*(82 if s>0 else 79),38,48),(s*70,42,36 if s>0 else 16),wide=.62)     # 耳の前へ下りる房
        A(34,sd(s,24,204),sd(s,-22,146,1.06),(s*106,-60,104),(s*110,-76,62),(s*92,-70,22),wide=.6,root=.5); A(30,sd(s,34,178),sd(s,4,134,1.06),(s*98,-34,116),(s*108,-62,92),(s*104,-74,70),wide=.55,root=.5)           # 耳の後ろへかける房
    # ---- 前髪：眉間へ集まる細い束と、目の外側へ流れる大きな束
    A(26,W+[-2,12,-3],fr(-10,190),fr(-24,142,1.03),(-27,112,122),(-31,108,103)); A(32,W+[2,12,-3],fr(-2,192,1.04),fr(-10,142,1.06),(-14,118,106),(-19,113,80),wide=.6)
    A(28,W+[6,12,-4],fr(18,190,1.03),fr(14,144,1.05),(4,118,112),(-2,114,90),wide=.6); A(16,W+[8,12,-5],fr(26,188),fr(24,144,1.03),(18,114,120),(12,110,104))
    A(38,W+[-6,8,-4],fr(-34,190),fr(-64,146,1.05),(-85,62,104),(-72,51,56),wide=.6,root=.5); A(34,W+[-8,4,-4],sd(-1,54,192),sd(-1,54,140,1.07),(-93,42,94),(-84,36,42),wide=.6,root=.5); A(20,W+[-6,10,-4],fr(-24,188),fr(-46,146,1.02),(-52,96,122),(-54,92,106))
    A(36,W+[8,10,-4],fr(40,188,1.02),fr(64,146,1.05),(83,60,108),(73,50,62),wide=.55,root=.5); A(44,W+[8,6,-4],fr(48,196,1.05),sd(1,54,154,1.09),(96,44,122),(104,30,92),wide=.6,root=.5)
    for s in (1,-1): A(38,sd(s,40,206,1.02),sd(s,26,150,1.05),(s*91,14,108),(s*85,20,58),wide=.55,root=.7)   # こめかみを覆う
    # ---- 本人の右：外へ流れて巻く長い毛束と細い毛
    A(38,W+[-6,-2,-2],sd(-1,4,196,1.08),(-112,-34,132),(-138,-50,84),(-144,-54,44),(-122,-48,10),wide=.66,root=.5); A(24,W+[-8,4,-2],sd(-1,22,204,1.1),(-126,-12,146),(-158,-24,98),(-167,-28,70),(-153,-30,54),wide=.5)
    A(34,W+[6,-4,-2],sd(1,-20,190,1.05),(116,-34,124),(134,-34,72),(116,-28,20),wide=.62,root=.5)
    A(8,(6,8,244),(-4,10,266),(-30,14,274),(-88,18,247),(-122,22,205),(-131,24,180),(-121,25,166),th=.9,wide=.3,root=.8,n=34)
    for i,p in enumerate(L[3:]): k=.009*(i%3); p.v=C+(p.v-C)*(1+k); p.path=C+(p.path-C)*(1+k)
    S=[]   # 毛筋
    for p in L[3:]:
        if p.w<34 or p.mat!='hair' or getattr(p,'under',False): continue
        for off in (-.34,.28):
            n0=RG.integers(4,9); n1=n0+RG.integers(7,11); V=[];F=[]
            for k,i in enumerate(range(n0,min(n1,len(p.wd)-2))):
                h=.7*np.sin(np.pi*(k+.4)/(n1-n0)); c0=p.path[i]+p.side[i]*off*p.wd[i]+p.up[i]*(p.wd[i]*p.th*(.92-.52*abs(off))+.8); V+=[c0-p.side[i]*h,c0+p.side[i]*h]
                if k: j=2*k; F.append((j-2,j-1,j+1,j))
            V=np.array(V)
            if (normals(V,F)*p.up[n0]).sum()<0: F=[f[::-1] for f in F]
            S.append(Part('strand',V,F,'hairline',None,None,0.0))
    import faceshade as FS
    FS.bake(L,path='/tmp/face_s.png',tint=(.91,.70,.64),dz=-7.)
    return list(L)+S
RG=np.random.default_rng(4)
def disc(c,n,r,mat,ol=0.0,k=28,dome=0.0):
    n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); t=np.linspace(0,2*np.pi,k+1)[:-1]; V=[c+n*dome]+[c+(a*np.cos(q)+b*np.sin(q))*r for q in t]; F=[(0,1+i,1+(i+1)%k) for i in range(k)]
    if normals(np.array(V),F)[0]@n<0: F=[f[::-1] for f in F]
    return Part('disc',V,F,mat,None,None,ol)
def lathe(c,n,prof,mat,k=32,ol=1.0):   # prof: (半径, 軸方向) の列
    n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); V=[];F=[]
    for r,h in prof:
        for q in np.linspace(0,2*np.pi,k+1)[:-1]: V.append(c+n*h+(a*np.cos(q)+b*np.sin(q))*r)
    for i in range(len(prof)-1):
        for j in range(k): F.append((i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j))
    V=np.array(V); nn=normals(V,F); ctr=c+np.outer((V-c)@n,n)
    if ((V-ctr)*nn).sum()<0: F=[f[::-1] for f in F]
    return Part('lathe',V,F,mat,None,None,ol)
def goggles():
    P=[]
    for m in (1,-1):
        n=U(np.array([m*0.16,0.60,0.79])); c=np.array([m*47,62,227.])
        P.append(lathe(c-n*32,n,[(37,0),(41,3),(41,12),(39,14)],'strap')); P.append(lathe(c-n*20,n,[(36,0),(38.5,2),(38.5,13),(36,15)],'gold')); P.append(lathe(c-n*7,n,[(36,0),(37.5,2),(36,10),(32,12.5),(28.5,12.5),(28,6)],'goldlit'))
        P.append(disc(c+n*0.5,n,29,'lens',dome=2.5)); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a)
        # レンズの反射：上の白い帯と下の明るい面
        for pts,mt in (([(-15,10),(-3,17),(10,17),(13,13),(0,12),(-12,6)],'white'),([(-20,-8),(-6,-20),(12,-18),(21,-6),(8,-3),(-6,-1)],'lenslit')):
            V=np.array([c+n*3.6+a*x*m*-1+b*y for x,y in pts]); F=[tuple(range(len(V)))]; 
            if normals(V,F)[0]@n<0: F=[F[0][::-1]]
            P.append(Part('glint',V,F,mt,None,None,0.0))
    P+=tube('bridge',[(-16,76,216,5,5),(0,82,220,5.5,5.5),(16,76,216,5,5)],'gold',10,8)
    # バンド：額の前から左右へ、後ろ下へ回る
    d=lambda x,y,z:(lambda q:C+q*HB.rad(q,1.17))(U(np.array([x,y,z],float)-C))
    for m in (1,-1):
        p=path3([d(m*58,62,204),d(m*70,48,201),d(m*82,30,196),d(m*92,0,184),d(m*92,-50,160),d(m*74,-92,132)],36); nr=U((p-C)/E**2); P+=ribbon('gband',p,nr,17,4,'strap',0.9)
        q=d(m*93,-8,181); nz=U((q-C)/E**2); ax=U(np.array([0,-50,-24.])); ax=U(ax-nz*(ax@nz)); P+=boxframe(q+nz*2,ax,np.cross(nz,ax),nz,27,25,4.5,4)
    return P
def flower():
    P=[]; n=U(np.array([0.62,0.76,0.16])); c=np.array([112,26,156.]); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a)
    for i in range(6):
        t=np.pi/2+i*np.pi/3+0.05; u=a*np.cos(t)+b*np.sin(t); s=np.cross(n,u)
        for k,mt,off in ((1.0,'gold',0),(0.70,'white',1.6)):
            pr=[(0.10,0.10),(0.35,0.78),(0.6,1.0),(0.82,0.72),(0.96,0.3),(1.0,0)]; V=[];ln=len(pr)
            for r,w in pr:
                r2=r*45 if k==1 else 7+r*34; V+=[c+u*r2+s*w*14*k+n*(off+4*np.sin(r*2.4)),c+u*r2+n*(off+2.4+4*np.sin(r*2.4)),c+u*r2-s*w*14*k+n*(off+4*np.sin(r*2.4))]
            F=[]
            for j in range(ln-1):
                for q in (0,1): F.append((3*j+q,3*j+q+1,3*j+q+4,3*j+q+3))
            V=np.array(V)
            if (normals(V,F)@n).sum()<0: F=[f[::-1] for f in F]
            P.append(Part('petal',V,F,mt,None,None,0.9 if k==1 else 0.0)); 
            if k==1: P.append(Part('petal_b',V-n*0.8,[f[::-1] for f in F],mt,None,None,0.0))
    P.append(lathe(c+n*3,n,[(7,0),(6.5,3),(4,5.5),(0.5,6.5)],'gold',12,0.7))
    for e1,e2,w in (((132,16,116),(156,10,76),15),((128,8,80),(140,2,8),18)):
        p=path3([c-n*2+np.array([2,0,-14]),e1,e2],14); P+=ribbon('hribbon',p,np.tile(n,(14,1)),w,1.6,'ribbon',0.9)
    return P
def build(): return [H.head()]+H.ears()+hair()+goggles()+flower()
def tex(path):
    from PIL import Image,ImageDraw
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#a8999a'); d=ImageDraw.Draw(im); rg=np.random.default_rng(3); x=0; up=[];lo=[]
    while x<W_+40:   # 頭頂の下を回る、ぎざぎざの明るい帯
        w=rg.uniform(30,90); y=H_*(1-0.66); up+=[(x,y-rg.uniform(4,14)),(x+w*0.5,y-rg.uniform(16,44))]; lo+=[(x,y+rg.uniform(0,8)),(x+w*0.5,y+rg.uniform(10,56))]; x+=w
    d.polygon(up+lo[::-1],fill='#c4b2ad')
    x=0; e=[(0,H_)]
    while x<W_+60: w=rg.uniform(40,90); e+=[(x,H_*.735),(x+w*.5,H_*.735-rg.uniform(20,75))]; x+=w   # 毛先側の暗い段
    d.polygon(e+[(W_+60,H_)],fill='#857a80'); im.save(path)
SPEC={'neckd':{'base':'#c98a70','shade':'#b97860'},'black':{'base':'#4d3e42','shade':'#33282d'},'hair':{'tex':'/tmp/hair_s.png','mul':'#b3a5b0','th':0.10},'hairsh':{'base':'#857a80','shade':'#5d5055','th':0.2},'hairdark':{'base':'#6d5f66','shade':'#5a4c54'},'hairline':{'base':'#4a3d44','shade':'#4a3d44'},
 'lens':{'base':'#1f8a94','shade':'#17707c'},'lenslit':{'base':'#5fd8c2','shade':'#3fae9f'},'white':{'base':'#fffaf2','shade':'#dcc9c0'},'ribbon':{'base':'#138f97','shade':'#0c6570'},
 'strap':{'base':'#4d3e42','shade':'#33282d'},'gold':{'base':'#eaa63e','shade':'#a9672a'},'goldlit':{'base':'#f7c566','shade':'#c98334'},'skin':{'base':'#fdd6ba','shade':'#e0a084'},'face':{'tex':'/tmp/face_s.png','mul':'#e2a88f','th':-0.35}}
