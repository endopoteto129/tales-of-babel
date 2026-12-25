# ナインの頭：設定画01の画素÷0.6（あご先 z=0、目 z=88）。髪は前髪、頬の房、左右のツインテール、アホ毛
import numpy as np, faceshade as FS, hair as HB, head as H, face, hairs as SH
from core import *; from cloth import ribbon,U; from cloth import path3 as curve3
face.RING='#0f2c5c'; face.IR0=(18,66,140); face.IR1=(96,196,240); face.PUP='#0a1c3c'; face.GL='#c8f2ff'; face.BROW='#b3762f'; face.INK='#2a1712'; face.EYE=(1.18,1.72,-1.5,5); face.BLUSH='#f2a08c'; face.NOSE='#b8503c'; face.LINE=1.35
face.FACES[:]=[('open',4,-3,'soft'),('shut',3,-3,'soft'),('open',-2,4,'shout'),('squeeze',-1,4,'grit'),('happy',5,-2,'smile'),('open',4,-2,'talk'),('wide',7,-2,'o'),('open',3,0,'smirk')]
def setup():
    H.SOCK=(-42,93,29,25,3.5); H.M_FACE=16.; H.P_FACE=1.9; H.CHIN=6.; H.NMAT='neckd'
    HB.C=np.array([0,-14,138.]); HB.E=np.array([98,102,118.]); HB.WH=np.array([0,-10,250.]); H.NECK=(34,39); H.NOSE=[(48,91),(54,94),(59,99),(63,101.5),(69,98.5),(79,90),(90,85),(99,83)]
    H.W=interp([(-2,3),(0,8),(3,14),(8,25),(17,42),(28,58),(36,66),(45,72),(60,78),(80,81),(100,82),(125,83),(150,83),(180,80),(205,71),(225,56),(238,38),(246,20),(250,6)])
    H.F=interp([(-2,69),(0,73),(6,77),(14,79),(24,83),(33,88),(38,87),(46,90),(54,92),(62,91),(75,87),(90,83),(101,84),(115,88),(135,91),(155,87),(180,77),(205,63),(225,45),(238,28),(246,11),(250,-4)])
    H.B=interp([(-2,71),(0,65),(4,54),(9,38),(18,20),(27,4),(40,-4),(50,-14),(60,-24),(68,-40),(80,-68),(100,-96),(130,-110),(155,-112),(185,-104),(210,-88),(228,-64),(240,-42),(246,-26),(250,-12)])
LK=[]
def A(w,line,mat='hair',th=.42,n=22,wide=.5,g='head',**k):
    d=dict(ink=(.0,.25),mass=.5) if g=='head' else dict(ink=(.0,.2),mass=.6)
    for q in HB.blade(w,line,mat=mat,under=k.pop('under',None),th=th,n=n,wide=wide,**{**d,**k}): q.grp=g; LK.append(q)
def cap():
    # 金と濃い茶の境目に頂点の列をそろえ、境目がギザギザにならないようにする
    na,n1,n2=96,22,14; nb=n1+n2; V=[]; F=[]; dark=[]
    def pt(a,ph): r=np.cos(ph) if ph>-.6 else max(np.cos(ph),.70); return HB.C+HB.E*np.array([np.sin(a)*r,np.cos(a)*r,np.sin(ph)])
    lim=lambda x:134-60*np.clip(1-abs(x)/85,0,1)
    P0=[]
    for j in range(na):
        a=2*np.pi*j/na; b=abs((a+np.pi)%(2*np.pi)-np.pi); zl=np.interp(b,[0,.7,1.1,1.42,1.62,1.80,2.3,np.pi],[196,184,128,110,98,46,22,20]); lo=np.arcsin(np.clip((zl-138)/118,-.99,1))
        q=np.linspace(np.pi/2,lo,400); o=[k for k in q if (lambda p:p[2]<lim(p[0]))(pt(a,k))]; ph0=o[0] if o else lo; dark.append(bool(o)); P0.append((a,ph0,lo))
    for i in range(nb+1):
        for a,ph0,lo in P0: V.append(pt(a,np.pi/2+(ph0-np.pi/2)*i/n1 if i<=n1 else ph0+(lo-ph0)*(i-n1)/n2))
    V=np.array(V); D=[]
    for i in range(nb):
        for j in range(na):
            if i>=n1 and not (dark[j] and dark[(j+1)%na]): continue
            (F if i<n1 else D).append((i*na+j,i*na+(j+1)%na,(i+1)*na+(j+1)%na,(i+1)*na+j))
    if (normals(V,F+D)*(V-HB.C)).sum()<0: F=[f[::-1] for f in F]; D=[f[::-1] for f in D]
    g=U((V-HB.C)/HB.E**2)
    for nm,mt,fs in (('cap','hair',F),('capd','hairdark',D)): p=Part(nm,V,fs,mt,HB.skyuv(V),g,.8); p.grp='head'; LK.append(p)
def flower(c,n,r,k=5,grp='head'):
    n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); c=np.array(c,float); P=[]
    for i in range(k):
        t=np.pi/2+2*np.pi*i/k; u=a*np.cos(t)+b*np.sin(t); s=np.cross(n,u); o=c+u*r*.60; e=[o+u*np.cos(q)*r*.46+s*np.sin(q)*r*.36-n*r*.03 for q in np.linspace(0,2*np.pi,13)[:-1]]; V=np.array([o+n*r*.16]+e+[o-n*r*.10]); F=[(0,1+j,1+(j+1)%12) for j in range(12)]
        if normals(V[:13],F)[0]@n<0: F=[f[::-1] for f in F]
        F+=[(13,)+tuple(f[1:][::-1]) for f in F]; P.append(Part('petal',V,F,'petal',None,None,.9))
    P.append(SH.lathe(c,n,[(r*.02,r*.34),(r*.16,r*.30),(r*.25,r*.16),(r*.25,-.02*r)],'yolk',12,.6))
    for p in P: p.grp=grp
    return P
def bow(c,n,parts,mat='org',grp='head'):   # parts: (ずれの折れ線, 幅の列)
    P=[]; n=U(np.array(n,float))
    for l,w in parts: q=curve3(np.array(c,float)+np.array(l,float),12); P+=ribbon('bow',q,np.tile(n,(12,1)),np.interp(np.linspace(0,1,12),np.linspace(0,1,len(w)),w),4,mat,1.0)
    for p in P: p.grp=grp
    return P
AX=np.array([(104,-78,200),(140,-122,222),(180,-162,186),(196,-178,112),(180,-172,40),(166,-164,-28),(178,-172,-84),(196,-176,-104)],float)   # 結んだ髪の芯（本人の左側）
def tail(m):
    """芯のまわりに房を並べた束。上はふくらみ、毛先は段ごとに外へ巻く。正面・横・背面のどこから見ても表は金、裏と内側だけ濃い茶"""
    ax=curve3(AX,60); M=np.array([m,1,1.]); X=ax*M
    def gf(v): v=np.atleast_2d(v); k=((v[:,None]-X[None])**2).sum(-1).argmin(1); return U(v-X[k]+1e-6)
    tn=U(np.gradient(ax,axis=0)); a1=U(np.cross(tn,[0,1.,0])); a2=np.cross(a1,tn); g='tail%d'%m
    R=lambda t:np.interp(t,[0,.12,.3,.5,.7,.85,1],[8,24,42,46,36,26,12])
    def lk(ph,t1,w,fl,mat='hair',r0=1.0,t0=.0,up=18,**k):   # ph=芯のまわりの角度, t1=どこまで下がるか, fl=毛先が外へ張り出す量
        P=[]
        for t in np.linspace(t0,t1,6): i=min(int(t*59),59); a=np.radians(ph+22*np.sin(t*7+ph)); P.append(ax[i]+(a1[i]*np.cos(a)+a2[i]*np.sin(a))*R(t)*r0*(1 if t<t1-.01 else .95))
        i=min(int(t1*59),59); a=np.radians(ph); o=U((a1[i]*np.cos(a)+a2[i]*np.sin(a))*[1,1,.15]); e=P[-1]; P+=[e+o*fl*.62+[0,0,-18-fl*.15],e+o*fl*1.02+[0,0,-10],e+o*fl*1.0+[0,0,up*.6]]
        A(w,[p*M for p in P],mat,g=g,gf=gf,**{**dict(th=.42,n=34,wide=.55,ku=.25,horn=.6,under='hairsh' if mat=='hair' else None),**k})
    for ph,t1,w,fl in ((0,.60,62,34),(48,.52,60,30),(95,.66,64,34),(140,.55,58,28),(185,.62,58,24),(232,.50,56,24),(278,.64,60,30),(322,.48,58,34)): lk(ph,t1,w,fl)
    for ph,t1,w,fl in ((20,.84,58,38),(110,.80,56,36),(200,.86,54,26),(290,.82,56,34)): lk(ph,t1,w,fl,t0=.25,r0=.86,up=26)
    for ph,w in ((60,52),(180,48),(300,50)): lk(ph,.99,w,34,t0=.45,r0=.7,up=34)
    for ph,t1,fl in ((10,.62,20),(130,.74,26),(250,.70,22),(70,.90,24),(320,.94,26)): lk(ph,t1,48,fl,'hairsh',r0=.55,t0=.1)
    lk(180,.56,34,30,'hairsh',r0=1.05,t0=.12,up=22)   # 顔側にのぞく短い巻き毛
    for l in ([(104,-78,200),(116,-92,240),(150,-112,262),(188,-126,244),(204,-132,200)],[(110,-86,200),(124,-116,246),(150,-160,252),(174,-196,216),(180,-206,176)]): A(18,[np.array(p)*M for p in l],g=g,th=.7)
def build():
    setup(); LK.clear(); cap(); f=A
    # 前髪：中央の房は眉間へ集まり、左右の大きな房は目の上を空けて外へ流れる
    f(48,[(-6,30,257),(-15,88,218),(-17,112,162),(-9,116,107)]); f(40,[(8,30,257),(18,88,216),(24,112,168),(25,113,129)]); f(34,[(-12,28,256),(-26,86,212),(-31,108,166),(-28,112,127)]); f(26,[(2,30,257),(3,92,214),(6,114,164),(9,117,121)],th=.5)
    for m in (1,-1):
        f(58,[(m*16,28,257),(m*50,82,218),(m*80,74,168),(m*100,52,124),(m*129,32,102)]); f(46,[(m*24,18,255),(m*70,62,206),(m*99,38,158),(m*131,14,123)])
        f(42,[(m*18,28,256),(m*56,82,204),(m*79,66,142),(m*85,48,92),(m*73,49,56)]); f(25,[(m*82,18,180),(m*95,6,112),(m*95,0,62),(m*86,6,26),(m*66,12,9)])
        for z0,dz,w in ((112,16,40),(140,22,46),(170,20,46),(200,12,44),(228,4,40)):   # 後ろ：真ん中の分け目から、左右の結び目へ引き寄せる
            HB_=HB.bk; f(w,[HB_(m*1,z0,1.02),HB_(m*30,z0-dz*.7,1.035),HB_(m*66,z0+(196-z0)*.35-dz*.3,1.05),(m*98,-58,190+(z0-170)*.12)],th=.10,ink=(.0,.2),wide=.45,root=.75,mass=.9)
        for x,y,x1,y1,z1 in ((84,-50,70,-62,40),(64,-78,46,-72,28),(38,-94,26,-76,18),(12,-100,8,-78,12)): f(38,[(m*x,y,112),(m*(x+x1)/2*1.04,(y+y1)/2-9,70),(m*x1,y1,34),(m*(x1-3),y1+3,z1)],'hairdark',th=.14)
        f(40,[(m*70,40,214),(m*96,12,176),(m*103,-8,146),(m*100,-30,128)],th=.2); f(34,[(m*80,44,196),(m*101,18,152),(m*104,0,128),(m*100,-16,112)],th=.2)
        tail(m)
    f(17,[(4,2,252),(18,6,286),(4,26,312),(-32,54,312),(-64,76,292),(-76,86,262)],th=.7,wide=.45)
    h=list(LK); S_=[]; rg=np.random.default_rng(6)
    for p in h:
        if hasattr(p,'path') and p.mat=='hair' and not p.under and p.w>=34 and p.th>.3:
            for off in ((rg.uniform(-.4,-.1),rg.uniform(.1,.4)) if p.w>50 else (rg.uniform(-.3,.3),)):
                n=len(p.wd); n0=int(n*rg.uniform(.25,.4)); n1=int(n*rg.uniform(.7,.85)); V=[];Fc=[]
                for k,i in enumerate(range(n0,n1)):
                    hh=1.2*np.sin(np.pi*(k+.4)/(n1-n0)); c=p.path[i]+p.side[i]*off*p.wd[i]+p.up[i]*(p.wd[i]*p.th*(.95-.5*abs(off))+.9); V+=[c-p.side[i]*hh,c+p.side[i]*hh]
                    if k: j=2*k; Fc.append((j-2,j-1,j+1,j))
                V=np.array(V); Fc=Fc if (normals(V,Fc)*p.up[n0]).sum()>0 else [q[::-1] for q in Fc]; q=Part('strand',V,Fc,'hairline',None,None,0.); q.grp=p.grp; S_.append(q)
    FS.bake(h,path='/tmp/ni_face.png'); P=[H.head()]+H.ears()
    for p in P: p.grp='head'
    for m in (1,-1):
        c=np.array([m*116,-66,198.]); n=(m*.72,.66,.12); P+=flower(c+U(np.array(n))*14,n,30); M=lambda l:[(m*x,y,z) for x,y,z in l]
        P+=bow(c,n,[(M([(0,0,0),(-2,6,24),(-4,4,46)]),[12,28,8]),(M([(0,2,-6),(26,-4,-32),(46,-14,-54)]),[14,46,58]),(M([(0,2,-6),(14,2,-70),(22,-4,-140)]),[16,34,46]),(M([(0,-6,-6),(-8,-20,-60),(-6,-28,-120)]),[14,28,36])])
    return P+h+S_
def tex(path):
    from PIL import Image,ImageDraw
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#fdbf52'); d=ImageDraw.Draw(im); rg=np.random.default_rng(8); x=0
    while x<W_: w=rg.uniform(10,26); y=H_*.345+rg.uniform(-10,10); h=rg.uniform(16,42); d.polygon([(x,y),(x+w*.5,y-h),(x+w,y),(x+w*.5,y+h)],fill='#ffe3a0'); x+=w+rg.uniform(4,30)
    im.save(path)
SPEC={'neckd':{'base':'#c47a62','shade':'#b86a54'},'hair':{'tex':'/tmp/ni_hair.png','mul':'#a87a58','th':.10},'hairsh':{'base':'#6b3f38','shade':'#4a2a2c','th':.1},'hairdark':{'base':'#5c3632','shade':'#43272a','th':.1},'hairline':{'base':'#b87c34','shade':'#855428'},'face':{'tex':'/tmp/ni_face.png','mul':'#e2a88f','th':-0.35},'skin':{'base':'#fdd6ba','shade':'#cf8d76','th':.02},'petal':{'base':'#fff8ea','shade':'#e0c8bc','th':.02},'yolk':{'base':'#fdb52c','shade':'#c97e24','th':.02},'org':{'base':'#f05a1c','shade':'#a83420','th':.02}}
