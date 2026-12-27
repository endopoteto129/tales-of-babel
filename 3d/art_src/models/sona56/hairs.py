# ソナの頭：ボブの髪、ゴーグル、花と青緑のリボン。単位は設定画02の画素（あご先 z=0）
import numpy as np, hair as HB, head as H, face
face.EYE=(1.07,.98,-.5,0); face.BLUSH='#f0a898'
from core import *
from cloth import ribbon,tube,boxframe,U
from cloth import path3 as curve3
HB.C=C=np.array([0,-14,140.]); HB.E=E=np.array([97,116,104.]); HB.WH=np.array([6,-4,246.])
H.W=interp([(-2,4),(0,9),(3,14),(8,23.5),(17,35),(28,46.8),(36,54.5),(45,61.8),(60,69),(80,73),(100,75.5),(125,79),(150,81),(180,78.5),(205,69.5),(225,54),(238,37),(246,20),(250,6)])
H.F=interp([(-2,71),(0,74),(6,79),(14,82.5),(24,85.5),(36,88),(50,90),(62,89.5),(75,87.5),(90,86.5),(105,87.5),(125,91),(140,92),(155,90),(180,81),(205,67),(225,49),(238,31),(246,13),(250,-3)])
H.S45=[(2,53.5),(8,60),(14,64.5),(20,68.8),(28,74),(36,78.2),(44,81.5),(52,84),(60,85),(70,84.6),(80,83.6),(90,84),(100,85.6),(112,87.8),(125,90),(140,90.4),(155,89),(180,81),(205,67),(225,50),(238,33),(246,17),(250,5)]
H.B=interp([(-2,72),(0,66),(4,56),(9,42),(20,24),(29,8),(40,-4),(50,-14),(60,-24),(68,-40),(80,-68),(100,-98),(130,-112),(155,-114),(185,-106),(210,-88),(228,-64),(240,-42),(246,-26),(250,-12)])
H.NOSE=[(48,92),(54,94.5),(59,99),(63,101.5),(68,98.5),(76,91.5),(86,87.5),(99,86)]; H.NECK=(30,36); H.SOCK=(-41,91,29,23,2.0); H.M_FACE=16.; H.P_FACE=2.0; H.P_JAW=1.66; H.JAW_Z=42.; H.CHIN=6.; H.NMAT='neckd'; H.EAR=(80,-14,84)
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
        z=np.interp(i/m,[0,.3,1],[165,120,26])
        for j in range(n):
            a=np.radians(103)+(2*np.pi-2*np.radians(103))*j/(n-1); e=1/np.sqrt((np.sin(a)/E[0])**2+(np.cos(a)/E[1])**2)*np.sqrt(max(0.05,1-((z-140)/E[2])**2)); r=min(rout(a)*0.86,e*0.95) if z>120 else rout(a)*np.interp(z,[26,56,80,120],[0.60,0.72,0.82,0.80])
            V.append(pol(a,r,z))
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
        A(w,d(.04),d(.45),d(.82),pol(a+s_*.3,R*.96,z1),pol(a+s_*.6,R,z2),pol(a+s_,R-inw*.4,zt+18),pol(a+s_*1.4,R-inw,zt),**{**dict(wide=.55,tp=1.15,root=.4,n=30,dn_=.85),**o})
    for i,a in enumerate(np.linspace(108,252,10)): bob(r(a),3+6*(i%2),64,.94 if i in (0,1,8,9) else .87,.08,mat='hairsh',th=.4,tp=1.9)          # 内側の暗い毛先
    for i,a in enumerate((113,129,145,161,177,193,209,225,241,250)): bob(r(a),(8,32,12,36,14,34,10,36,8,28)[i],62,(1.0+.03*(i%2))*(1 if i in (0,9) else .90),.2,z2=66+8*(i%2),th=.55,inw=26)
    # 後ろ：設定画(heads_v5/sona/d.png を480画素に縮めた図)の房をなぞる。左右から中央へ流れ込む山形を、下の段から重ねる
    def rs(px,py,l):
        x,z=px*.724,248-(py-55)*.724; zz=max(z,92.); lo,hi=0.,230.
        for _ in range(30):
            y=(lo+hi)/2; q=np.array([x,-y,zz],float)-C; lo,hi=(y,hi) if np.linalg.norm(q)<HB.rad(U(q),l) else (lo,y)
        yb=lo   # 下半分はボブのふくらみ（rout）の面に乗せる。頭の球の面だと内側の暗い房に埋もれる
        for _ in range(12): a=np.arctan2(x,-yb); R=rout(a)*(1.02+(l-1.05)*.5)*np.interp(z,[0,58],[.86,1]); yb=np.sqrt(max(R*R-x*x,900.))
        g=np.clip((150-z)/50,0,1); g=g*g*(3-2*g); return np.array([x,-max(lo*(1-g)+yb*g,lo*(z>92)),z])
    def tr(P_,w,l,ss=(1,-1),**k):
        for s in ss: g=[rs(s*a,b,(l-.10,l-.01,l,l)[min(c,3)]) for c,(a,b) in enumerate(P_)]; A(w*(1 if s>0 else .94),*g,**{**dict(th=.36,wide=.42,tp=.98,root=.35,n=28,dn_=.85,ku=.0,horn=.35,mass=.95,under='hairsh'),**k})   # 毛先は細くとがらせる
    for d in (118,92,66,40,14): tr([(d*.92,235),(d*1.13,295),(d*1.05,345),(d*.90-6,376+(d//13)%3*5)],44,1.05,mat='hairl2')
    for n_,(P_,w,l) in enumerate((([(40,240),(44,300),(26,350),(4,394)],46,1.08),([(122,185),(150,262),(143,330),(108,366)],46,1.09),([(100,180),(120,250),(96,312),(52,352)],48,1.11),([(64,195),(78,255),(48,308),(5,346)],46,1.13),
        ([(108,140),(136,205),(126,275),(86,322)],48,1.14),([(76,128),(104,195),(90,255),(48,304)],50,1.16),([(42,135),(62,200),(42,250),(3,296)],46,1.18),
        ([(44,72),(92,120),(104,185),(76,246)],50,1.19),([(26,62),(66,115),(76,175),(46,232)],48,1.21),([(8,60),(34,112),(36,172),(3,236)],50,1.22))): P_=[(P_[0][0]*.80,P_[0][1]-(46 if n_<7 else 0))]+P_[1:]; tr(P_,w*1.08,l,mat='hairl2' if n_<2 else 'hairl1' if n_<5 else 'hair')   # 下の段ほど暗く
    for s in (1,-1):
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
    S=[]; HB.lockuv(L,('hair','hairl1','hairl2'),cap=('cap','lock0'))
    import faceshade as FS
    FS.bake(L,path='/tmp/face_s.png',tint=(.96,.78,.74),dz=-7.,soft=8,fade=(56,78))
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
        P.append(lathe(c-n*34,n,[(38,0),(43,3),(43.5,12),(40,15)],'strap'))
        g=lathe(c-n*21,n,[(37,0),(39.5,2),(39.5,10),(38,11),(38,12.5),(40,14),(40,19),(38.5,22),(36,23.5),(30.5,23.5),(29.5,22),(29.5,15)],'gogold',40); k=len(g.v)//40
        g.uv=np.array([(j/39.,1-(i+.5)/k) for i in range(k) for j in range(40)]); P.append(g)
        # レンズ：ふくらんだガラス。深い青緑から下の明るい光へ、上に白い映り込み（絵は golens）
        a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); V=[c-n*3+n*7]; uv=[(.5,.5)]; F=[]; K=32
        for r in (.35,.65,.88,1.0):
            for q in np.linspace(0,2*np.pi,K+1)[:-1]:
                x,y=r*np.cos(q),r*np.sin(q); V.append(c-n*3+(a*x+b*y)*30+n*7*np.sqrt(max(0,1-r*r))); uv.append((.5-x*.48,.5+y*.48))
        F=[(0,1+i,1+(i+1)%K) for i in range(K)]+[(1+t*K+i,1+t*K+K+i,1+t*K+K+(i+1)%K,1+t*K+(i+1)%K) for t in range(3) for i in range(K)]; V=np.array(V)
        nn=normals(V,F); F=[f if normals(V,[f])[f[0]]@n>0 else f[::-1] for f in F]; P.append(Part('lens',V,F,'golens',uv,None,0.0))
    P+=tube('bridge',[(-15,80,212,8,4.5),(0,87,217,8,4.5),(15,80,212,8,4.5)],'gold',10,8)
    # バンド：額の前から左右へ、後ろ下へ回る
    d=lambda x,y,z:(lambda q:C+q*HB.rad(q,1.17))(U(np.array([x,y,z],float)-C))
    for m in (1,-1):
        p=path3([d(m*58,62,204),d(m*70,48,201),d(m*82,30,196),d(m*92,0,184),d(m*93,-34,168)],36); nr=U((p-C)/E**2); P+=ribbon('gband',p,nr,17,4,'strap',0.9)
        q=d(m*93,-8,181); nz=U((q-C)/E**2); ax=U(np.array([0,-50,-24.])); ax=U(ax-nz*(ax@nz)); P+=boxframe(q+nz*2,ax,np.cross(nz,ax),nz,27,25,4.5,4)
    return P
def flower():
    P=[]; n=U(np.array([0.62,0.76,0.16])); c=np.array([112,26,156.]); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a)
    for i in range(6):
        t=np.pi/2+i*np.pi/3+0.05; u=a*np.cos(t)+b*np.sin(t); s=np.cross(n,u)
        from scipy.interpolate import PchipInterpolator as PI
        wf=PI([0,.12,.35,.6,.8,.93,1.],[.12,.22,.78,1.,.74,.36,.0]); tw=n*1.6*(-1)**i   # 花びらを1枚おきに少し浮かせ、重なりを見せる
        for k,mt,off in ((1.0,'gold',0),(0.80,'gopetal',1.5)):
            rr=np.linspace(0,1,13) if k==1 else np.linspace(.15,.945,13); V=[];uv=[];ln=len(rr)
            for r in rr:
                hw=max(14.5*float(wf(r))-(0 if k==1 else 2.3),.05); q=c+u*r*46+n*(off+5*np.sin(r*2.6))+tw
                for e,x in enumerate((-1,-.5,0,.5,1)): V.append(q-s*hw*x+n*(1-x*x)*-2.2*(r>.05)); uv.append((.5+x*.48,1-r))
            F=[(5*j+q,5*j+q+1,5*j+q+6,5*j+q+5) for j in range(ln-1) for q in range(4)]; V=np.array(V)
            if (normals(V,F)@n).sum()<0: F=[f[::-1] for f in F]
            P.append(Part('petal',V,F,mt,uv,None,0.9 if k==1 else 0.0)); 
            if k==1: P.append(Part('petal_b',V-n*0.8,[f[::-1] for f in F],mt,None,None,0.0))
    P.append(lathe(c+n*1,n,[(7.5,0),(8,2.5),(6.6,5.5),(4,7.6),(0.5,8.4)],'gold',18,0.7))
    for e1,e2,w,m in (((132,16,116),(158,10,74),15,1),((128,8,80),(141,2,2),18,-1)):   # リボン：端を斜めに切り、結び目の下とふちに影
        N=14; p=path3([c-n*2+np.array([2,0,-14]),e1,e2],N); R=ribbon('hribbon',p,np.tile(n,(N,1)),np.interp(np.arange(N),[0,3,N-1],[w*.6,w*.95,w*1.1]),1.6,'goribbon',0.9); q=R[0].v.reshape(N,6,3); tn=U(p[-1]-p[-2]); sd=q[-1,-1]-q[-1,0]; sd=sd/np.linalg.norm(sd)
        q[-1]+=tn*((q[-1]-p[-1])@sd)[:,None]*.75*m; R[0].v=q.reshape(-1,3); P+=R
    return P
def build(kit=None):
    h=H.head(); h.f=[f for f in h.f if max(h.v[i][1] for i in f)<-24]; h.ol=0.; h.mat='neckd'; h.th=2.; h.n=np.tile([0,0,-1.],(len(h.v),1)); P=[h,H.plate(54,-62,58)]+H.neck()   # 顔と耳は土台（nface.py）を使う
    return P+hair()+goggles()+flower()
def goggletex():
    from PIL import Image, ImageDraw, ImageFilter
    S=512; y,x=np.mgrid[:S,:S]/(S-1.)*2-1; r=np.hypot(x,y); m=lambda a,b,t:a+(b-a)*np.clip(t,0,1)[...,None]
    dk,md,lt,hi=[np.array(q,float) for q in ((6,58,72),(16,128,132),(46,206,178),(196,255,232))]
    g=np.exp(-((x/.62)**2+((y-.50)/.46)**2)*1.3); im=m(dk,md,(1-r)*1.5+.35*(y>0)*y); im=m(im,lt,(g-.28)*2.6); im=m(im,hi,(np.exp(-((x/.34)**2+((y-.62)/.2)**2))-.45)*2.4); im=m(im,np.array([5,38,50.]),(r-.86)*9)
    im=Image.fromarray(np.clip(im,0,255).astype(np.uint8)); q=Image.new('L',(S,S)); d=ImageDraw.Draw(q)
    d.ellipse((90,52,390,330),fill=245); d.ellipse((60,112,430,420),fill=0); d.ellipse((398,150,424,190),fill=220)
    im.paste((255,255,250),mask=q.filter(ImageFilter.GaussianBlur(1.5))); im.save('/tmp/go_lens.png')
    # 金具：帯ごとに色を変え、一周のうち3か所に強い映り込みを置く
    W=512; bands=['#7a4a20','#a86c26','#c98a30','#5e3518','#6a3c1a','#d69838','#eab04a','#ffd982','#f3bd56','#d29436','#7a4a20','#4a2a18']; k=len(bands); t=np.linspace(0,1,W); f=.84+.34*np.exp(-((t-.30)/.05)**2)+.26*np.exp(-((t-.80)/.035)**2)+.14*np.exp(-((t-.55)/.02)**2)-.16*np.exp(-((t-.40)/.05)**2)
    o=np.zeros((k*24,W,3))
    for i,h in enumerate(bands): o[i*24:i*24+24]=np.array([int(h[j:j+2],16) for j in (1,3,5)])*f[:,None]
    Image.fromarray(np.clip(o,0,255).astype(np.uint8)).save('/tmp/go_gold.png')
def ribtex():
    from PIL import Image
    y,x=np.mgrid[:256,:128]; x=x/127.*2-1; y=y/255.; g=lambda q,w:np.exp(-(q/w)**2)
    d=.0+.55*g(y-1,.35)+.35*g(x,.12)*np.clip(y*1.6-.35,0,1)+.18*np.clip(np.abs(x)-.55,0,1)*2   # 花びら：付け根と中央の筋が灰桃、先は白   （y=0が先）
    im=np.array([255,250,242.])+(np.array([196,160,152.])-np.array([255,250,242.]))*np.clip(d,0,1)[...,None]; Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save('/tmp/go_petal.png')
    y,x=np.mgrid[:128,:512]; u=x/511.; v=y/127.; d=.75*g(u,.16)+.30*g(v-.72-.15*np.sin(u*5),.10)+.22*(np.abs(v-.5)>.44)-.45*g(v-.34-.1*np.sin(u*5+.6),.09)*np.clip(u*3-.4,0,1)
    A,B,C2=[np.array(q,float) for q in ((22,150,154),(8,84,98),(92,214,204))]; im=A+(B-A)*np.clip(d,0,1)[...,None]+(C2-A)*np.clip(-d*1.5,0,1)[...,None]; Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save('/tmp/go_ribbon.png')
def tex(path):
    goggletex(); ribtex(); HB.cleantex(path,'#9c8c92','#65555f','#41353d','#c6b7b4','#f0e5db','#62525e',tipd=.62,vary=(1,.92,1.06,.97))
SPEC={'lash':{'base':'#1c1016','shade':'#1c1016','th':-.35},'neckd':{'base':'#dc9e8a','shade':'#cf907e'},'black':{'base':'#4d3e42','shade':'#33282d'},'hair':{'tex':'/tmp/hair_s.png','mul':'#b09aa8','th':0.10},'hairl1':{'tex':'/tmp/hair_s.png','mul':'#b09aa8','th':0.10},'hairl2':{'tex':'/tmp/hair_s.png','mul':'#b09aa8','th':0.10},'hairsh':{'base':'#5e4f59','shade':'#473a44','th':0.2},'hairdark':{'base':'#6d5f66','shade':'#5a4c54'},'hairline':{'base':'#4a3d44','shade':'#4a3d44'},
 'golens':{'tex':'/tmp/go_lens.png','mul':'#b8c4cc','th':-.4},'gopetal':{'tex':'/tmp/go_petal.png','mul':'#d8c0c0','th':-.1},'goribbon':{'tex':'/tmp/go_ribbon.png','mul':'#8aa0ac','th':0.0},'gogold':{'tex':'/tmp/go_gold.png','mul':'#b88868','th':0.0},'lens':{'base':'#1f8a94','shade':'#17707c'},'lenslit':{'base':'#5fd8c2','shade':'#3fae9f'},'white':{'base':'#fffaf2','shade':'#dcc9c0'},'ribbon':{'base':'#138f97','shade':'#0c6570'},
 'strap':{'base':'#4d3e42','shade':'#33282d'},'gold':{'base':'#eaa63e','shade':'#a9672a'},'goldlit':{'base':'#f7c566','shade':'#c98334'},'skin':{'base':'#fdd6ba','shade':'#e0a084'},'face':{'tex':'/tmp/face_s.png','mul':'#e2a88f','th':-0.35}}
