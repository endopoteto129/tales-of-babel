# ナインの頭：設定画01の画素÷0.6（あご先 z=0、目 z=88）。髪は前髪、頬の房、左右のツインテール、アホ毛
import numpy as np, hair as HB, head as H, face, hairs as SH
from core import *; from cloth import ribbon,U; from cloth import path3 as curve3
face.RING='#0f2c5c'; face.IR0=(18,66,140); face.IR1=(96,196,240); face.PUP='#0a1c3c'; face.GL='#c8f2ff'; face.BROW='#b3762f'; face.INK='#2a1712'; face.EYE=(1.12,1.38,-2,1)
face.FACES[:]=[('open',4,-3,'soft'),('shut',3,-3,'soft'),('open',-2,4,'shout'),('squeeze',-1,4,'grit'),('happy',5,-2,'smile'),('open',4,-2,'talk'),('wide',7,-2,'o'),('open',3,0,'smirk')]
def setup():
    H.SOCK=(-41,88,28,21,3.5)
    HB.C=np.array([0,-14,138.]); HB.E=np.array([98,102,118.]); HB.WH=np.array([0,-10,250.]); H.NECK=(30,34); H.NOSE=[(50,90),(54,92),(58,97),(63,101),(67,100),(78,94),(88,91),(97,90)]
    H.W=interp([(-2,3),(0,8),(3,14),(8,25),(17,42),(28,58),(36,66),(45,72),(60,78),(80,81),(100,82),(125,83),(150,83),(180,80),(205,71),(225,56),(238,38),(246,20),(250,6)])
    H.F=interp([(-2,68),(0,72),(7,79),(14,83),(22,85),(31,88),(36,88),(44,90),(54,90),(68,90),(80,89),(92,88),(105,91),(125,92),(150,88),(180,78),(205,64),(225,46),(238,29),(246,12),(250,-3)])
LK=[]
def A(w,line,mat='hair',th=.42,n=22,wide=.5,g='head'):
    p=curve3(np.array(line,float),n); t=np.linspace(0,1,n); wd=w/2*np.where(t<wide,.35+.65*np.sin(t/wide*np.pi/2),(1-np.clip((t-wide)/(1-wide),0,1)**1.7)); tan=U(np.gradient(p,axis=0)); u=U((p[0]-HB.C)/HB.E**2); S_=[];U_=[]
    for i in range(n):
        if g=='head': u=U(u*.8+.2*U((p[i]-HB.C)/HB.E**2))
        u=U(u-tan[i]*(u@tan[i])); S_.append(np.cross(tan[i],u)); U_.append(u)
    S_,U_=np.array(S_),np.array(U_); C5=[(-1,0),(-.6,.62),(0,.95),(.6,.62),(1,0),(0,-.5)]; m=6; V=np.array([p[i]+S_[i]*a*wd[i]+U_[i]*k*wd[i]*th for i in range(n) for a,k in C5]); F=[(i*m+k,i*m+(k+1)%m,(i+1)*m+(k+1)%m,(i+1)*m+k) for i in range(n-1) for k in range(m)]
    if (normals(V,F)*(V-np.repeat(p,m,0))).sum()<0: F=[f[::-1] for f in F]
    N=U(normals(V,F)*.7+np.repeat(U_,m,0)*.45); q=Part('lock',V,F,mat,HB.skyuv(V) if g=='head' else np.full((len(V),2),(.5,.2)),N,1.1); q.olw=np.repeat(np.clip(wd/5,.15,1),m); q.path,q.side,q.up,q.wd,q.th,q.w,q.grp=p,S_,U_,wd,th,w,g; LK.append(q)
def cap():
    # 金と濃い茶の境目に頂点の列をそろえ、境目がギザギザにならないようにする
    na,n1,n2=96,22,14; nb=n1+n2; V=[]; F=[]; dark=[]
    def pt(a,ph): r=np.cos(ph) if ph>-.6 else max(np.cos(ph),.70); return HB.C+HB.E*np.array([np.sin(a)*r,np.cos(a)*r,np.sin(ph)])
    lim=lambda x:112-40*np.clip(1-abs(x)/75,0,1)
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
def build():
    setup(); LK.clear(); cap(); f=A
    for x0,xm,xt,zt,w,y in [(-4,-14,-10,99,34,96),(4,16,16,108,30,97),(-14,-40,-46,103,38,90),(14,36,36,115,34,92),(-10,-28,-28,116,28,97),(20,58,62,104,36,80),(-22,-64,-70,106,36,76),(8,26,28,124,24,99),(24,72,84,96,32,58),(-26,-76,-88,96,32,54)]: f(w,[(x0,30,254),(xm*.72,74,226),(xm*1.02,y-2 if abs(xm)<50 else y+4,172),((xm+xt)/2*1.03,y+4,138),(xt,y+3,zt)])
    for m in (1,-1):
        f(34,[(m*22,20,250),(m*74,44,206),(m*98,34,150),(m*110,30,122),(m*132,28,114)]); f(28,[(m*30,10,246),(m*84,34,190),(m*100,30,134),(m*106,28,104),(m*124,26,92)])
        f(26,[(m*50,20,226),(m*92,34,150),(m*94,44,90),(m*84,50,40),(m*76,50,14),(m*60,50,2)])
        for x,zz in ((14,120),(44,112),(76,118)): f(40,[(m*(6+x*.3),-30,252),(m*(20+x*.7),-90,220),(m*(30+x*.8),-118,160),(m*(44+x*.75),-106,zz-22)],th=.16)
        for x,y,x1,y1,z1 in ((92,-22,74,-34,14),(82,-52,60,-56,4),(62,-78,40,-68,-4),(38,-94,20,-74,-10),(12,-100,6,-76,-6)): f(34,[(m*x,y,104),(m*(x+x1)/2*1.06,(y+y1)/2-8,56),(m*x1,y1-4,20),(m*(x1-4),y1-6,z1)],'hairdark',th=.2)
        f(40,[(m*70,40,214),(m*96,12,176),(m*103,-8,146),(m*100,-30,128)],th=.2); f(34,[(m*80,44,196),(m*101,18,152),(m*104,0,128),(m*100,-16,112)],th=.2)
        T=lambda l:[(m*x,y,z) for x,y,z in l]; g=lambda w,l,mat='hair',**k:A(w,[(x,y-27*np.sin(z*.034+.4)-(0,0,0,34,26,12)[max(0,min(5,len(l)-i+2))] if len(l)>5 else y,z) for i,(x,y,z) in enumerate(T(l))],mat,g='tail%d'%m,**{**dict(th=.5,n=30,wide=.6),**k})
        g(84,[(104,-78,197),(150,-122,192),(192,-162,130),(206,-185,50),(190,-184,-30),(200,-187,-88),(232,-190,-116),(258,-192,-96),(250,-190,-66)]); g(64,[(104,-78,200),(168,-112,216),(222,-150,172),(244,-175,100),(262,-185,40),(284,-190,-4),(276,-190,-40),(248,-190,-30)]); g(48,[(104,-78,198),(180,-132,186),(240,-165,112),(282,-180,66),(304,-182,24),(284,-182,2),(266,-182,14)])
        g(60,[(104,-78,190),(138,-126,150),(162,-160,70),(166,-168,0),(150,-166,-44),(122,-162,-44),(112,-160,-22)]); g(74,[(104,-82,196),(142,-160,184),(172,-226,112),(184,-262,30),(176,-276,-40),(192,-286,-92),(222,-276,-96),(228,-272,-72)]); g(66,[(104,-82,196),(122,-150,190),(134,-206,130),(152,-236,50),(142,-234,-26),(156,-232,-74),(182,-230,-72)]); g(54,[(108,-80,190),(170,-150,160),(214,-210,96),(228,-236,20),(216,-240,-40),(236,-244,-72),(258,-240,-56)])
        for w_,l in ((70,[(104,-78,190),(146,-118,176),(186,-156,118),(198,-178,40),(182,-176,-38),(192,-179,-98),(228,-184,-128),(262,-188,-104),(256,-186,-70)]),(56,[(104,-82,190),(136,-156,170),(166,-220,100),(176,-254,20),(168,-268,-50),(186,-280,-104),(222,-270,-108),(232,-266,-74)]),(48,[(104,-78,194),(160,-108,204),(214,-146,160),(236,-170,88),(254,-180,28),(282,-186,-16),(278,-186,-50),(246,-186,-38)])): g(w_*.8,[(x-4,y-10,z) for x,y,z in l[-6:]],'hairsh',wide=.4)
        g(17,[(104,-78,200),(122,-90,240),(162,-110,260),(202,-125,238),(216,-130,192)],th=.7); g(17,[(150,-118,210),(222,-150,206),(262,-165,162),(256,-165,112),(224,-160,92)],th=.7); g(18,[(104,-82,200),(132,-150,252),(152,-212,240),(162,-242,178)],th=.7)
        g(50,[(104,-74,186),(124,-106,122),(142,-128,52),(130,-130,2),(108,-126,8),(102,-124,34)],'hairsh'); g(44,[(104,-90,180),(118,-150,100),(130,-190,20),(140,-200,-40),(168,-200,-70)],'hairsh')
    f(17,[(4,2,252),(18,6,286),(4,26,312),(-32,54,312),(-64,76,292),(-76,86,262)],th=.7,wide=.45)
    h=list(LK); S_=[]; rg=np.random.default_rng(6)
    for p in h:
        if hasattr(p,'path') and p.mat=='hair' and p.w>=34 and p.th>.3:
            for off in ((rg.uniform(-.4,-.1),rg.uniform(.1,.4)) if p.w>50 else (rg.uniform(-.3,.3),)):
                n=len(p.wd); n0=int(n*rg.uniform(.25,.4)); n1=int(n*rg.uniform(.7,.85)); V=[];Fc=[]
                for k,i in enumerate(range(n0,n1)):
                    hh=1.2*np.sin(np.pi*(k+.4)/(n1-n0)); c=p.path[i]+p.side[i]*off*p.wd[i]+p.up[i]*(p.wd[i]*p.th*(.95-.5*abs(off))+.9); V+=[c-p.side[i]*hh,c+p.side[i]*hh]
                    if k: j=2*k; Fc.append((j-2,j-1,j+1,j))
                V=np.array(V); Fc=Fc if (normals(V,Fc)*p.up[n0]).sum()>0 else [q[::-1] for q in Fc]; q=Part('strand',V,Fc,'hairline',None,None,0.); q.grp=p.grp; S_.append(q)
    P=[H.head()]+H.ears()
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
SPEC={'hair':{'tex':'/tmp/ni_hair.png','mul':'#a87a58','th':.10},'hairsh':{'base':'#6b3f38','shade':'#4a2a2c','th':.1},'hairdark':{'base':'#5c3632','shade':'#43272a','th':.1},'hairline':{'base':'#b87c34','shade':'#855428'},'face':{'tex':'/tmp/ni_face.png','mul':'#e2a88f','th':-0.35},'skin':{'base':'#fdd6ba','shade':'#dda088','th':.02},'petal':{'base':'#fff8ea','shade':'#e0c8bc','th':.02},'yolk':{'base':'#fdb52c','shade':'#c97e24','th':.02},'org':{'base':'#f05a1c','shade':'#a83420','th':.02}}
