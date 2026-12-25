# ソナの頭：ボブの髪、ゴーグル、花と青緑のリボン。単位は設定画02の画素（あご先 z=0）
import numpy as np, hair as HB, head as H
from core import *
from cloth import ribbon,tube,boxframe,U
from cloth import path3 as curve3
HB.C=C=np.array([0,-14,140.]); HB.E=E=np.array([97,116,104.]); HB.WH=np.array([6,-4,246.])
H.W=interp([(-2,3),(0,7),(3,11),(8,18),(17,33),(28,48),(36,54),(45,58.5),(60,63),(80,67),(100,71),(125,76),(150,80),(180,78),(205,69),(225,54),(238,37),(246,20),(250,6)])
H.F=interp([(-2,72),(0,75),(7,81),(14,84),(22,86),(31,91),(36,91),(44,94),(54,94.5),(68,94),(80,93),(92,92),(105,96),(125,98),(150,94),(180,83),(205,68),(225,49),(238,31),(246,13),(250,-3)])
H.NOSE=[(50,95),(54,98),(58,104),(63,107),(67,106),(78,99),(88,95),(97,92)]; H.NECK=(30,36); H.SOCK=(-39,88,25,17,4.0)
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
            a=np.radians(84)+(2*np.pi-2*np.radians(84))*j/(n-1); e=1/np.sqrt((np.sin(a)/E[0])**2+(np.cos(a)/E[1])**2)*np.sqrt(max(0.05,1-((z-140)/E[2])**2)); r=min(rout(a)*0.86,e*0.95) if z>120 else rout(a)*np.interp(z,[22,60,120],[0.70,0.86,0.80])
            V.append(pol(a,r,z+(8 if j%2 else 0)*(i==m)))
    for i in range(m):
        for j in range(n-1): q=i*n+j; F.append((q,q+1,q+n+1,q+n))
    V=np.array(V); nn=normals(V,F)
    if ((V-C)*nn).sum()<0: F=[f[::-1] for f in F]
    return [Part('shell',V,F,'hairdark',None,None,0.0),Part('shell_in',V,[f[::-1] for f in F],'hairdark',None,None,0.0)]
def hair():
    L.clear(); L.append(HB.cap()); L.extend(shell())
    r=np.radians
    for i,a in enumerate(np.linspace(88,272,13)): bob(r(a),4+7*(i%3),50,0.95,0.10*(1 if i%2 else -1),mat='hairsh')
    for i,a in enumerate(np.linspace(93,267,12)): bob(r(a),[12,22,8,18][i%4],58,1.02,0.16 if a<180 else -0.16,mid=60+6*(i%2))
    for i,a in enumerate(np.linspace(98,262,7)): bob(r(a),[36,27,42,31][i%4],50,1.06,0.32 if a<180 else -0.32,mid=74,th=0.36)
    for a,z,w,m in ((-74,16,46,58),(-84,8,44,56),(-66,24,26,60),(84,10,46,56),(92,20,40,60)): bob(r(a),z,w,1.0,-0.1 if a<0 else 0.1,mid=m,th=0.5,inw=34)
    # 前髪
    def fr(T,w,root,mid,**k): A(T,w,line=path3([root,mid,T],30),th=k.pop('th',0.34),**k)
    fr((-11,114,90),34,(4,64,222),(0,111,152)); fr((12,111,118),22,(12,66,220),(17,111,158)); fr((-24,110,112),28,(-4,66,220),(-20,108,156)); fr((-6,113,122),30,(-2,66,222),(-12,111,164))
    fr((-50,99,92),32,(-14,58,222),(-46,96,158)); fr((-68,84,66),26,(-22,50,222),(-70,84,136)); fr((-76,66,30),24,(-26,42,222),(-88,64,130)); fr((-40,105,106),24,(-10,62,222),(-36,103,154)); fr((-84,54,72),46,(-30,34,224),(-92,56,150)); fr((-92,34,96),34,(-30,20,226),(-98,34,160))
    fr((98,40,90),44,(16,58,222),(66,82,158)); fr((56,88,56),22,(20,56,222),(66,86,128)); fr((80,70,110),36,(18,60,222),(54,94,164)); fr((74,70,28),17,(24,44,222),(86,66,120)); fr((92,48,106),34,(24,40,224),(84,64,164))
    fr((100,-22,108),30,(20,20,226),(90,34,166)); fr((-92,40,22),14,(-26,30,226),(-98,46,130))
    # 本人の右：外へ流れて巻く長い毛束と細い毛
    A((0,0,0),34,line=path3([(-40,0,230),(-104,14,160),(-140,18,90),(-144,20,40),(-124,24,8)],40),fl=True,th=0.5)
    A((0,0,0),13,line=path3([(-60,10,212),(-126,18,142),(-166,22,84),(-164,24,66),(-148,26,54)],40),fl=True,th=0.7)
    A((0,0,0),8,line=path3([(6,8,244),(-4,10,266),(-30,14,274),(-88,18,247),(-122,22,205),(-131,24,180),(-121,25,166)],50),fl=True,th=1.0)
    A((0,0,0),18,line=path3([(40,-60,230),(108,-60,150),(136,-52,70),(118,-44,18)],40),fl=True,th=0.6)
    for p in L[3:]: p.v=C+(p.v-C)*(1+RG.uniform(-0.012,0.018))
    S=[]   # 毛筋
    for p in L:
        if p.name!='lock' or p.w<34 or p.mat!='hair': continue
        off=RG.uniform(-0.35,0.35); n0=RG.integers(6,11); n1=n0+RG.integers(6,11); V=[];F=[]; q=C+(p.path-C)*(np.linalg.norm(p.v[0]-C)/np.linalg.norm(p.path[0]-p.side[0]*p.wd[0]-C))
        for k,i in enumerate(range(n0,min(n1,24))):
            h=0.8*np.sin(np.pi*(k+0.4)/(n1-n0)); c0=q[i]+p.side[i]*off*p.wd[i]+p.up[i]*(p.wd[i]*p.th*(0.95-0.5*abs(off))+0.8); V+=[c0-p.side[i]*h,c0+p.side[i]*h]
            if k: j=2*k; F.append((j-2,j-1,j+1,j))
        V=np.array(V)
        if (normals(V,F)*p.up[n0]).sum()<0: F=[f[::-1] for f in F]
        S.append(Part('strand',V,F,'hairline',None,None,0.0))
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
    d.polygon(up+lo[::-1],fill='#c4b2ad'); im.save(path)
SPEC={'black':{'base':'#4d3e42','shade':'#33282d'},'hair':{'tex':'/tmp/hair_s.png','mul':'#b3a5b0','th':0.10},'hairsh':{'base':'#857a80','shade':'#5d5055','th':0.2},'hairdark':{'base':'#6d5f66','shade':'#5a4c54'},'hairline':{'base':'#4a3d44','shade':'#4a3d44'},
 'lens':{'base':'#1f8a94','shade':'#17707c'},'lenslit':{'base':'#5fd8c2','shade':'#3fae9f'},'white':{'base':'#fffaf2','shade':'#dcc9c0'},'ribbon':{'base':'#138f97','shade':'#0c6570'},
 'strap':{'base':'#4d3e42','shade':'#33282d'},'gold':{'base':'#eaa63e','shade':'#a9672a'},'goldlit':{'base':'#f7c566','shade':'#c98334'},'skin':{'base':'#fdd6ba','shade':'#e0a084'},'face':{'tex':'/tmp/face_s.png','mul':'#e2a88f','th':-0.35}}
