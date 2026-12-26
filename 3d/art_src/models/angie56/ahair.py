# アンジーの頭：帽子、赤い長い髪、三つ編み。単位は頭の座標（あご先 z=0、目の中心 z=88。設定画02の画素×1.46）
import numpy as np, hair as HB, head as H, face
from core import *
from cloth import ribbon,tube,boxframe,U,sheet,Paint
from cloth import path3 as curve3
import hairs as SH   # ソナの部品（lathe, disc）
from shape import tuft,crystal
face.RING='#4a1660'; face.IR0=(104,38,140); face.IR1=(226,120,236); face.PUP='#2c0c40'; face.GL='#ffd6ff'; face.BROW='#8c2f49'; face.INK='#24101c'; face.EYE=(1.08,.9,-.5,-1)
face.FACES[:]=[('open',-6,6,'flat'),('shut',0,2,'flat'),('open',-3,6,'shout'),('squeeze',-1,5,'grit'),('happy',2,0,'smile'),('open',1,1,'talk'),('wide',5,-1,'o'),('open',0,3,'smirk')]
KIT=None
def setup():
    H.SOCK=(-41,94,30,21,2.0); H.M_FACE=16.; H.P_FACE=2.0; H.P_JAW=1.66; H.JAW_Z=42.; H.CHIN=6.; H.NMAT='neckd'; H.EAR=(80,-14,84)
    HB.C=np.array([0,-14,136.]); HB.E=np.array([92,108,98.]); HB.WH=np.array([0,-20,234.]); H.NECK=(30,36); H.NOSE=[(48,92),(54,94.5),(59,99.5),(63,102),(68,99),(76,92),(86,87.5),(99,86)]
    H.LOWM=.55
    H.W=interp([(-2,4),(0,9),(3,14),(8,23.5),(17,35),(28,46.8),(36,54.5),(45,61.8),(60,69),(80,73),(100,75.5),(125,79),(150,81),(180,78.5),(205,69.5),(225,54),(238,37),(246,20),(250,6)])
    H.F=interp([(-2,71),(0,74),(6,79),(14,82.5),(24,85.5),(36,88),(50,90),(62,89.5),(75,87.5),(90,86.5),(105,87.5),(125,91),(140,92),(155,90),(180,81),(205,67),(225,49),(238,31),(246,13),(250,-3)])
    H.S45=[(2,53.5),(8,60),(14,64.5),(20,68.8),(28,74),(36,78.2),(44,81.5),(52,84),(60,85),(70,84.6),(80,83.6),(90,84),(100,85.6),(112,87.8),(125,90),(140,90.4),(155,89),(180,81),(205,67),(225,50),(238,33),(246,17),(250,5)]
    H.B=interp([(-2,72),(0,66),(4,56),(9,42),(20,24),(29,8),(40,-4),(50,-14),(60,-24),(68,-40),(80,-68),(100,-98),(130,-112),(155,-114),(185,-106),(210,-88),(228,-64),(240,-42),(246,-26),(250,-12)])
RG=np.random.default_rng(11); L=[]
def A(w,line,th=0.42,mat='hair',g='head',name='lock',n=None,wide=0.45):
    """毛束。長い髪は首の芯から外を向かせ、裏は影色にする"""
    if g=='long' and mat=='hair': mat='hairl'
    side=lambda v:U((v-np.array([0,-24,0]))*[1,1,.02]+1e-6)
    for q in HB.blade(w,line,th=th,mat=mat,n=n or (58 if g=='long' else 24),wide=wide,under='hairsh' if mat in ('hair','hairl') else None,**(dict(ink=(.0,.12),mass=.45,gf=side) if g=='long' else dict(ink=(.05,.3),mass=.7))):
        q.name=name; q.grp=g; L.append(q)
def front():
    y_=lambda q:(q[0],q[1] if q[1]<98 else 98+(q[1]-98)*.55,q[2])   # 横から見て前髪が額から離れすぎないように
    f=lambda T,w,root,mid,**k: A(w,[root,y_(mid),y_(T)],**k)
    for m in (1,-1): f((m*80,34,52),42,(m*50,14,200),(m*94,24,126)); f((m*84,8,40),44,(m*54,-6,196),(m*98,0,124))   # こめかみを覆う
    f((13,113,80),34,(-26,62,205),(-12,112,140)); f((-15,112,106),24,(-30,62,205),(-28,108,150)); f((30,110,112),24,(4,64,205),(20,110,152)); f((2,113,112),22,(-8,64,205),(0,113,155))
    f((-70,60,50),30,(-44,52,205),(-90,58,120)); f((-79,42,28),30,(-46,46,200),(-98,36,110)); f((-40,103,112),24,(-34,58,205),(-46,100,155)); f((-66,86,104),28,(-44,52,205),(-70,84,150))
    f((70,60,50),26,(40,52,205),(89,58,118)); f((80,40,24),26,(44,46,200),(97,34,108)); f((50,100,112),26,(26,58,205),(46,100,155)); f((70,82,98),26,(44,50,205),(76,80,150))
    A(24,[(-50,40,205),(-100,52,140),(-128,56,112),(-152,54,112),(-168,50,132)],0.6); A(18,[(-60,30,200),(-108,34,120),(-134,36,82),(-120,36,60),(-92,38,62)],0.6); A(26,[(70,20,190),(118,24,110),(146,20,60),(166,14,26),(158,10,-2)],0.6); A(20,[(64,34,190),(108,40,120),(140,38,90),(166,34,50),(158,30,24)],0.6)
    for m in (1,-1): A(40,[(m*60,20,190),(m*100,22,110),(m*98,26,30),(m*88,34,-40),(m*(58 if m<0 else 100),60 if m<0 else 20,-92)],0.4)
def longhair():   # 首の後ろから広がり、うねって先で巻く長い毛束
    def lk(a,ln,R,w,hook,mat='hair',ph=0,th=0.42,r0=1.0):
        s,c=np.sin(a),np.cos(a); o=np.array([s,c*0.80,0]); t=np.array([c,-s*0.80,0]); q=lambda r,z,tt=0:np.array([0,-24,0.])+o*r+t*tt+np.array([0,0,z]); k=ln/430
        A(w,[q(74*r0,168),q(112*r0,104,ph*.10),q(134*r0,30,-ph*.08),q(max(R*.56,152),-70*k,ph*.55),q(R*.80,-200*k,-ph*.4),q(R*.90,-300*k,-ph),q(R*.90,-385*k,0),q(R*.95+hook*.7,-436*k,ph*.6),q(R*.97+hook*1.5,-418*k,ph*.9),q(R*.95+hook*1.55,-370*k,ph)],th,mat,'long',wide=.62)
    for i,a in enumerate(np.linspace(112,248,8)): lk(np.radians(a),RG.uniform(390,440),205,92,14,'hairsh',14,.3,.92)
    for i,a in enumerate(np.linspace(88,252,20)): lk(np.radians(a),[470,395,440,375,455][i%5],[285,335,300,350,268][i%5],54,[84,70,96,76,60][i%5],'hair',[66,72,80,74,62][i%5],.5,[1.,1.03,.98,1.05,1.][i%5])
    for i,a in enumerate(np.linspace(94,250,14)): lk(np.radians(a),[270,335,300][i%3],[305,270,290][i%3],44,[60,50,56][i%3],'hair',[60,70,66][i%3],.5,1.07)
    for i,a in enumerate(np.linspace(112,248,9)): lk(np.radians(a),[360,300,335][i%3],[215,240,225][i%3],40,40,'hair',[50,56,62][i%3],.5,1.11)
    for m in (1,-1):   # 肩の前へ落ちる毛束（ケープの上）
        M=lambda l:[(m*x,y,z) for x,y,z in l]
        def fan(line,n,w,sp,lift,cut):   # 1本の太い房ではなく、道に沿って並ぶ細い房。根元はそろい、先へ行くほど離れて長さも変わる
            q=curve3(line,60); t=np.linspace(0,1,60); tan=U(np.gradient(q,axis=0)); o=U(q-np.array([0,-24,0])*1.); o[:,2]=0; o=U(o+1e-6); sd=U(np.cross(tan,o))
            for i in range(n):
                x=(i/(n-1)-.5)*2; e=int(59*(1-cut*[0,.6,.25,1,.4,.8][i%6])); r=q+sd*(x*sp*(.55+.9*t**1.5))[:,None]+o*(lift*(1-x*x)+5*(i%2)+7*np.sin(t*7+i*1.9)*t)[:,None]; r=r+sd*(6*np.sin(t*8+i*.5)*t)[:,None]; k=np.linspace(0,e,9).astype(int); A(w*[1,.8,1.1,.72,.95,.85][i%6],M([tuple(v) for v in r[k]]),.5,'hair','long',wide=.55)
        fan([(74,-4,170),(114,8,80),(124,44,-10),(132,104,-90),(148,134,-180),(182,126,-270),(222,110,-334),(258,100,-326),(266,96,-292)],6,27,27,6,.22)
        fan([(74,-16,170),(118,-14,80),(136,18,-10),(154,86,-90),(188,104,-165),(234,92,-214),(268,86,-196),(268,84,-160)],4,25,20,8,.25)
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
    P=[]; c=curve3([(86,34,96),(94,54,40),(90,84,-20),(86,112,-80),(86,122,-140)],60); tan=U(np.gradient(c,axis=0)); up=np.array([0.5,0.87,0]); n=6
    for i in range(n):
        j=int(4+i*48/n); w=35-1.8*i; 
        for m in (1,-1):
            k=j+(1 if m<0 else 0); s=U(np.cross(tan[k],up))*m; p0=c[max(0,k-4)]+s*w*0.62; g=lambda d:c[int(np.clip(k+d,0,59))]; q=tube('braid',[(*(g(-4)+s*w*.20-up*7),3,3),(*(g(-3)+s*w*.34-up*3),w*.24,w*.30),(*(g(0)+s*w*.36+up*1),w*.36,w*.42),(*(g(4)+s*w*.24+up*4),w*.32,w*.38),(*(g(8)+s*w*.06+up*5),w*.17,w*.24),(*(g(11)-s*w*.04+up*3),1.5,2)],'hair',12,12,ref=up,cap=False,ol=1.7); P+=q
    P+=tube('braidband',[(*(c[-1]+np.array([0,0,8])),9,9),(*(c[-1]+np.array([0,0,5])),11.5,11.5),(*(c[-1]-np.array([0,0,5])),11.5,11.5),(*(c[-1]-np.array([0,0,8])),9,9)],'gold',14,8)
    e=c[-1]
    for dx,ln,w in ((0,76,30),(-7,62,20),(8,64,20)): q=HB.lock((0,0,0),w,line=curve3([e,e+np.array([dx*1.3,3,-28.]),e+np.array([dx*.8,1,-ln])],44),fl=True,th=0.6,mat='hair'); P.append(q)
    for p in P:   # 編み目ごとに、上と外を明るく、下と内を影に塗る
        p.grp='braid'
        if p.name=='braidband': continue
        n=normals(p.v,p.f); z=(p.v[:,2]-p.v[:,2].min())/max(1,np.ptp(p.v[:,2])); p.uv=np.stack([.125*(1+np.clip(.55*n[:,2]+.45*(z*2-1)+.1,-.92,.12)),.32-.12*(1-z)],1)
    return P
# ---------- 帽子
HC=np.array([-8,-14,162.]); HN=U(np.array([0.21,-0.20,1.0])); HX=U(np.cross([0,1.,0],HN)); HY=np.cross(HN,HX)   # つばの中心と傾き
def hw(a,r,h=0): return HC+(HX*np.sin(a)+HY*np.cos(a))*r+HN*h
def brim():
    def f(u,v):
        a=2*np.pi*u; r=76+(226+8*np.sin(3*a+.6))*v-76*v; return hw(a,r,-2-20*v**2-12*v*v*max(0,np.cos(a-.35))**2+26*v*v*max(0,np.cos(a+1.1))**2+9*v*np.sin(2*a+.5)+7*v*np.sin(3*a))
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
    for v0,am,w,ph in ((0.045,0.012,9,.8),(0.095,-0.035,6,.8),(0.20,0.045,6.5,.4),(0.235,-0.03,5,1.6)): q.line([(u,v0+am*np.sin(2*np.pi*u+ph)) for u in np.linspace(0,1,60)],w,'#eaa63e')
    q.save('/tmp/ag_crown.png'); e=np.array(CR[-1][:3]); s.append(SH.lathe(e+np.array([4,-4,-12.]),(0,1,0),[(1,-11),(8,-7),(11,0),(8,7),(1,11)],'goldlit',12,0.8)); 
    for p in crystal(e+np.array([4,-4,-20.]),e+np.array([4,-4,-84.]),24,('goldlit','gold','goldd'),4): s.append(p)
    return s
def flower():
    P=[]; a0=np.radians(112); n=U(np.array([0.90,0.10,0.42])); n=U(np.array([0.70,0.58,0.42])); c=hw(np.radians(62),100,56)+n*6; a=U(np.cross([0,0,1.],n)); b=np.cross(n,a)
    for i in range(6):
        t=np.pi/2+i*np.pi/3+0.25; u=a*np.cos(t)+b*np.sin(t); P.append(tuft([c+n*(3 if i%2 else 0),c+u*31+n*15,c+u*64+n*2],n,33,'petal',th=0.10,n=11,wide=0.45,ol=1.0,name='petal'))
        u2=a*np.cos(t+.5)+b*np.sin(t+.5); P.append(tuft([c+n*6,c+u2*9+n*14,c+u2*15+n*24],n,4,'gold',th=.5,n=6,ol=0.3,name='stamen'))
    for q in ([c-n*4,c+np.array([14,8,-40.]),c+np.array([34,-2,-92.])],[c-n*4,c+np.array([30,0,-30.]),c+np.array([54,-22,-84.])]): P.append(tuft(q,n,20,'gold',th=.12,n=10,ol=0.8,name='leaf'))
    # 後ろのリボン
    c=hw(np.radians(158),112,22); n=U(c-HC-np.array([0,0,30.])); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a)
    for m in (1,-1):
        K=18; t=np.linspace(0,1,K); wd=np.interp(t,[0,.12,.45,.75,.92,1],[13,24,50,58,46,26])
        P+=ribbon('bow',curve3([c+n*4,c+a*m*30+b*15+n*24,c+a*m*62+b*22+n*22,c+a*m*88+b*14+n*8],K),np.tile(n,(K,1)),wd,7,'redl',1.0)
        P+=ribbon('bowin',curve3([c+n*10,c+a*m*22+b*10+n*31,c+a*m*44+b*15+n*32],10),np.tile(n,(10,1)),np.interp(np.linspace(0,1,10),[0,.5,1],[7,15,3]),2.5,'bowd',0.0)   # 結び目から広がる、ひだの影
        P+=ribbon('bowt',curve3([c+n*6,c+a*m*13-b*26+n*26,c+a*m*26-b*52+n*40],12),np.tile(n,(12,1)),np.linspace(13,30,12),2.4,'redl',1.0)
    P+=crystal(c+n*8-b*14,c+n*8+b*14,22,('goldlit','gold','goldd'),4); return P
def build():
    setup(); L.clear(); front(); back(); longhair(); h=list(L); S=[]
    HB.finer(h,30,('hairl',),(1,1),50,size=(.22,.34),fan=.6,t0=(.10,.40)); HB.lockuv(h,('hair','hairl'))
    for p in h:   # 長い髪は照りの帯が縞に伸びるので、絵の照りより下だけを使う
        if p.mat!='hairl' and getattr(p,'grp','')=='long' and hasattr(p,'path') and p.uv is not None: v=1-p.uv[:,1]; p.uv[:,1]=1-(.25+.74*v)
    for p in h+S:   # 髪の根元はつばの下に押さえる
        d=(p.v-HC)@HN; r=np.linalg.norm((p.v-HC)-np.outer(d,HN),axis=1); p.v=p.v-np.outer(np.maximum(d+(12+36*np.clip((r-76)/150,0,1)**1.6 if getattr(p,'grp','')=='long' else 9),0),HN)
    import faceshade as FS
    FS.bake(h,path='/tmp/ag_face.png',tint=(.96,.76,.72),dz=-8.,soft=8,fade=(56,80)); hd=H.head(); hd.f=[f for f in hd.f if max(hd.v[i][1] for i in f)<-24]; P=[hd,H.plate(54,-62,58)]+H.neck()   # 顔と耳は土台（nface.py）を使う
    for p in P: d=(p.v-HC)@HN; p.v=p.v-np.outer(np.maximum(d+16,0),HN)   # 頭皮がつばの下からのぞかないように
    C_=brim()+crown()+flower()
    for p in P+C_: p.grp='head'
    return P+h+S+C_+braid()
def longtex(path,size=(2048,1024)):
    """長い髪の絵を4種類。左が陰の縁、中央が地、右寄りが光。うねりの山ごとに照りの塊を置き、毛筋は端から端まで流す"""
    from PIL import Image; from scipy.ndimage import gaussian_filter1d as g1
    c=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float); W_,H_=size; w=W_//4; u,v=np.meshgrid((np.arange(w)+.5)/w,(np.arange(H_)+.5)/H_); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1)); mix=lambda A,B,k:A+(B-A)*k[...,None]; rg=np.random.default_rng(5); out=[]
    for k in range(4):
        uu=u+.03*np.sin(v*7+k*1.7); im=np.broadcast_to(c('#b8344e'),(H_,w,3)); im=mix(im,c('#7c2246'),ss(.36,.04,uu)); im=mix(im,c('#7c2246'),.7*ss(.88,1.,uu)); im=mix(im,c('#d9566a'),.8*ss(.42,.6,uu)*ss(.9,.74,uu))
        im=mix(im,c('#7c2246'),.6*ss(.10,.0,v)+.55*ss(.72,1.,v)); st=g1(rg.normal(size=w),2.); st/=np.abs(st).max()
        for v0,h,a in ((.20,.07,.75),(.47,.055,.5),(.70,.045,.4)):   # 照り：毛筋ごとに長さの違う縦の光
            m=v0+rg.uniform(-.03,.03)+.05*np.sin(u*3+k); e=np.abs(v-m)/(h*(.55+.75*np.clip(st[None]+.35,0,1.2))); im=mix(im,c('#ee7c80'),a*ss(1.05,.55,e)*ss(.36,.5,uu)*ss(.90,.78,uu))
        for x0 in rg.uniform(.08,.94,7): x=x0+.03*np.sin(v*6+x0*9+k); a,b=np.sort(rg.uniform(0,1,2)); im=mix(im,c('#5e1a3a'),.55*ss(.009,.002,np.abs(u-x))*ss(a-.1,a+.1,v)*ss(b+.25,b,v))
        im=mix(im,c('#5e1a3a'),.8*np.maximum(ss(.03,.008,u),ss(.972,.994,u))); out.append(im*[1,.93,1.05,.98][k])
    Image.fromarray(np.clip(np.concatenate(out,1),0,255).astype('uint8')).save(path)
def tex(path): longtex('/tmp/ag_hairl.png'); HB.cleantex(path,'#b8364f','#7c2246','#5a1a38','#d9566a','#f59490','#80264a',tipd=.6,vary=(1,.94,1.05,.98))
SPEC={'lash':{'base':'#200e18','shade':'#200e18','th':-.35},'neckd':{'base':'#dc9e8a','shade':'#cf907e'},'gold_flat':{'base':'#eaa63e','shade':'#a9672a','th':0.02},'hair':{'tex':'/tmp/ag_hair.png','mul':'#a05878','th':0.10},'hairl':{'tex':'/tmp/ag_hairl.png','mul':'#a05878','th':0.10},'hairsh':{'base':'#7e2446','shade':'#5e1c3e','th':0.15},'hairdark':{'base':'#6e2448','shade':'#5a1c3e'},'hairline':{'base':'#8c2a4c','shade':'#7a2246'},
 'brim':{'tex':'/tmp/ag_brim.png','mul':'#9590b4','th':0.02},'brimin':{'tex':'/tmp/ag_brimin.png','mul':'#9a88b0','th':0.02},'crown':{'tex':'/tmp/ag_crown.png','mul':'#9590b4','th':0.02},'petal':{'base':'#fff4e2','shade':'#e2c3b4','th':0.05},
 'bowd':{'base':'#7c1c40','shade':'#5a1632','th':0.02},'bowr':{'base':'#b03058','shade':'#7c2148','th':0.02},'redl':{'base':'#b03058','shade':'#7c2148','th':0.02},'gold':{'base':'#eaa63e','shade':'#a9672a','th':0.02},'goldlit':{'base':'#f7c566','shade':'#c98334','th':0.02},'goldd':{'base':'#b8702c','shade':'#8a4f24','th':0.02},'black':{'base':'#2b2850','shade':'#1c1a3a','th':0.02},'skin':{'base':'#fdd6ba','shade':'#e0a084','th':0.02},'face':{'tex':'/tmp/ag_face.png','mul':'#e2a88f','th':-0.35}}
