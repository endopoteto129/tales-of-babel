# 新しいレンの体と服。設定画 concept/02_ren.png の全身三面図から測って一つずつ作る
# 単位：x=本人の左+, y=前+, z=靴底から上+。あご先 z=812（頭の単位を HS で割った大きさ）
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); _3=os.path.abspath(_h+'/../../../../3d/art_src/models'); sys.path+=[p for p in (_3+'/ren56',_3) if p not in sys.path]
import numpy as np
from cloth import *
from facetex import smooth
import importlib.util as _iu
_s=_iu.spec_from_file_location('hwear_old',_h+'/../ren/hwear.py'); _w=_iu.module_from_spec(_s); _c=open(_h+'/../ren/hwear.py').read()
for _a,_b in (('A=np.arange(-14,16,s)','A=np.arange(-28,16,s)'),('L=np.arange(-4,92,s)','L=np.arange(-4,82,s)'),('(-1,12.5,56),(-4,11.5,70),(-7,10,79)','(-2,12.5,54),(-10,11.6,64),(-18,10.4,65)'),('(-1,4.5,60),(-4,4,75),(-7.5,3.2,86)','(-2,4.5,57),(-11,4,68),(-20,3.4,68)'),('(-1,-4.2,58),(-4,-4.2,72),(-7.5,-4,82)','(-3,-4.2,55),(-12,-4.2,65),(-20,-4,64)'),('(-1,-12.3,51),(-3.5,-12,62),(-6,-11.2,70)','(-3,-12.3,49),(-11,-12,57),(-18,-11.2,56)'),('v,f=simplify(v,f,3000)','v,f=simplify(v,f,1800)')): assert _a in _c,_a; _c=_c.replace(_a,_b)
exec(compile(_c,'hwear_old','exec'),_w.__dict__)   # 手の形だけ使う
HS=2.01; HOFF=np.array([0,-8.,812.])
NAVY='#35304c'; CREAM='#efdcc0'; PANTS='#5a3b30'; SCARF='#b03038'; BOOT='#684234'; CUFFB='#8a5c44'; GOLD='#e0a850'; BLACK='#37303a'; STRAP='#54382c'; SKIN='#ffd9b4'
T='/tmp/r2/t_'; I=interp; g=lambda x,c,w:np.exp(-((x-c)/w)**2); st=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1))
# ---- 胴の断面（幅、前、後ろ）
TW=I([(470,74),(520,72),(556,65),(580,64),(600,63),(640,63),(690,66),(720,74),(745,80),(760,78),(772,62),(785,40),(800,26)])
TF=I([(470,46),(520,50),(556,50),(600,48),(650,47),(700,51),(730,49),(755,38),(775,26),(800,20)])
TB=I([(470,-56),(520,-54),(556,-46),(600,-42),(650,-46),(700,-53),(740,-54),(765,-46),(785,-34),(800,-26)])
def torso(th,z,gr=0,p=2.35):
    s,c=np.sin(th),np.cos(th); w=TW(z)+gr; d=np.where(c>0,TF(z)+gr+3,-3-TB(z)+gr); r=(np.abs(s/w)**p+np.abs(c/d)**p)**(-1/p); return np.array([r*s,-3+r*c,z],float)
def neck(): return tube('neck',[(0,-14,735,27,25),(0,-10,765,21,21),(0,-8,790,19.5,20),(0,-7,815,19.5,20),(0,-7,838,20,21)],'skin',22,9,cap=False,ol=.8)
def shirt():
    """生成りのシャツ：帯の上でふくらみ、後ろは外へ出る"""
    def f(u,v):
        th=2*np.pi*u+np.pi; bk=.5-.5*np.cos(th); z0=np.interp(bk,[0,.45,.75,1],[580,577,552,543]); z=792+(z0-792)*v; k=st(.66,.88,v); e=1+.35*np.sin(th*5+1.3)+.3*np.sin(th*8)
        return torso(th,max(z,560),1+(k*5.5*e+15*st(.35,.7,bk)*st(.80,.93,v))*(1-.55*st(.94,1,v)*(bk<.4))+1.2*np.sin(th*6+v*9)*st(.3,.6,v))*[1,1,0]+[0,0,z]
    s=sheet('shirt',f,57,26,'shirt',closed=True,ol=.9); q=Paint(s[0].grid,CREAM,(1024,1024)); cs=tones(CREAM,(.84,.70,1.05))
    for l,w,sd in (([(.55,.42),(.52,.62),(.46,.80)],8,1),([(.44,.40),(.455,.58),(.47,.72)],6,-1),([(.40,.93),(.45,.84),(.52,.78)],10,1),([(.60,.95),(.57,.86),(.52,.80)],8,-1),([(.47,.97),(.49,.90),(.53,.86)],7,1),([(.10,.97),(.09,.88),(.05,.80)],9,1),([(.92,.97),(.93,.87),(.97,.82)],9,-1),([(.02,.99),(.01,.90),(.03,.82)],7,1)): q.fold(l,w,cs,sd)
    q.poly([(.440,.0),(.456,.25),(.498,.515),(.502,.515),(.544,.25),(.56,0)],'#7a5238'); q.poly([(.444,.0),(.460,.25),(.499,.495),(.501,.495),(.540,.25),(.556,0)],SKIN); q.poly([(.444,0),(.460,.25),(.480,.38),(.482,.2),(.476,0)],'#e9b48e')
    q.save(T+'shirt.png'); return s
def lace():
    P=[]; y=lambda x,z: torso(np.arcsin(np.clip(x/70,-1,1)),z,3.2)[1]
    def cord(l,w=1.7): p=np.array(smooth([(x,y(x,z)+.5,z) for x,z in l],5)); P.extend(ribbon('lace',p,np.tile([0,1,.15],(len(p),1)),w,1.4,'lace',.35))
    cord([(-7,719),(0,711),(7,702)]); cord([(7,719),(0,711),(-7,702)]); cord([(-7,719),(-15,745),(-22,764)],1.5); cord([(7,719),(14,745),(20,764)],1.5); cord([(-7,702),(-9,694),(-8,688)],1.4); cord([(7,702),(8,693),(6,685)],1.4); return P
def coat():
    """紺の短い上着：前を開け、すそと前に金の縁どり"""
    a=lambda z:np.interp(z,[596,640,700,745,790],[.58,.56,.50,.44,.55])
    def f(u,v):
        fr=abs(u-.5)*2; zb=np.interp(fr,[0,.6,.86,1],[596,597,601,609]); z=786+(zb-786)*v; e=a(z); th=e+(2*np.pi-2*e)*u; s=np.sin(th); return torso(th,z,4.+2.5*st(745,700,z)+(4.5+4*(np.cos(th)<0)*abs(np.cos(th)))*v**2+1.6*np.sin(v*7)*abs(s)+2.2*np.sin(th*5+.7)*v**2)
    s=sheet('coat',f,65,24,'coat','coatin',2.,ol=1.); G=s[0].grid; q=Paint(G,NAVY,(2048,1024)); cs=tones(NAVY,(.64,.44,1.22))
    for m in (0,1):
        k=lambda l:[(1-u,v) if m else (u,v) for u,v in l]; sd=-1 if m else 1
        for l,w in (([(.215,.36),(.17,.52),(.12,.66)],9),([(.22,.42),(.20,.6),(.17,.80)],8),([(.06,.20),(.075,.42),(.07,.66)],6),([(.26,.40),(.29,.58),(.33,.68)],9),([(.13,.97),(.15,.84),(.19,.72)],8),([(.25,.97),(.26,.82),(.24,.68)],8),([(.36,.97),(.37,.84),(.41,.72)],7),([(.27,.33),(.33,.42),(.40,.45)],7)): q.fold(k(l),w,cs,sd)
        q.line(k(smooth([(.10,.0),(.115,.10),(.125,.2)])),1.6,'#1e1a36')
    q.line([(.5,v) for v in np.linspace(.12,.95,20)],1.5,'#1e1a36')
    ins=7.5; vs=np.linspace(0,1,50); vb=lambda u:1-ins/q.LV(u); vend=lambda u:min(v,vb(u))
    for ww,c in ((6.4,'#7a4a28'),(4.6,GOLD)):
        for r in (0,1): q.line([((ins/q.LU(v)) if not r else 1-ins/q.LU(v),v) for v in np.linspace(0,vb(0 if not r else 1),40)],ww,c)
        q.line([(u,vb(u)) for u in np.linspace(ins/q.LU(1)-.001,1-ins/q.LU(1)+.001,90)],ww,c)
    q.save(T+'coat.png'); return s
def collar():
    """マフラーの内側にのぞく、金の縁の立ち襟"""
    def f(u,v): th=.50+(2*np.pi-1.)*u; fr=st(-.2,1,np.cos(th)); w=33+13*v+4*fr*v; return (np.sin(th)*w,-10+np.cos(th)*(w*.86)+4*fr,768+np.interp(np.cos(th),[-1,0,.88],[22,32,40])*v+4)
    s=sheet('collar',f,40,8,'collar','coatin',2.2,ol=.8); q=Paint(s[0].grid,NAVY,(512,128)); q.border(5,'blr',GOLD); q.save(T+'collar.png'); return s
def scarf():
    """赤いマフラー：首と肩に大きく二重に巻く。前はV字に下がる"""
    pr=np.array([(.46,-6),(.52,20),(.60,31),(.70,31),(.78,22),(.79,12),(.75,5),(.84,6),(.98,-2),(1.06,-15),(1.07,-28),(1.04,-38),(.99,-41)],float); t=np.r_[0,np.cumsum(np.hypot(np.diff(pr[:,0])*75,np.diff(pr[:,1])))]; t/=t[-1]
    def f(u,v):
        th=2*np.pi*u; r,z=[np.interp(v,t,pr[:,k]) for k in (0,1)]; c=np.cos(th); fr=max(c,0)**1.6; lo=st(.35,.7,v); up=1-lo
        d=th*1+0; fold=.030*np.sin(th*3+v*9+.6)+.020*np.sin(th*5-v*12+2)+.016*np.sin(th*8+v*7); r=r*(1+fold*st(.1,.35,v))
        z+=782-fr*(17*up+25*lo)+(1-fr)*3*lo-6*np.sin(th+.5)*lo+5*np.sin(th-.6)*up+3.2*np.sin(th*3+v*8)*st(.2,.4,v)
        return (np.sin(th)*84*r*(1-.04*fr),-14+c*(69 if c>0 else 66)*r+fr*(5*up-1*lo),z)
    s=sheet('scarf_w',f,73,40,'scarfw',closed=True,out=lambda V:V*[0,0,1]+[0,-14,0]); q=Paint(s[0].grid,SCARF,(1024,512)); cs=tones(SCARF,(.70,.50,1.16)); G=s[0].grid; vg=.545
    q.line([(u,vg+.010*np.sin(u*19)) for u in np.linspace(0,1,60)],3.2,cs[1])
    for k in range(7): u=k/7+.04; q.fold([(u,.60),(u+.07,.72),(u+.15,.80)],10,cs,1 if k%2 else -1,wrap=True); q.fold([(u+.05,.92),(u+.01,.82),(u-.05,.76)],8,cs,-1,wrap=True); q.fold([(u+.02,.50),(u+.08,.40),(u+.15,.36)],8,cs,1,wrap=True)
    q.save(T+'scarfw.png'); P=s
    def tail(nm,path,w,seed,tip,nv):
        p=path3(np.array(path,float),200); tan=U(np.gradient(p,axis=0)); wd=I(w)
        def fn(u,v):
            i=v*199; a=int(i); b=min(a+1,199); c=p[a]*(1-i+a)+p[b]*(i-a); d=tan[a]; tw=.55*np.sin(v*5.2+seed)*v; sd=U(np.cross(d,[0,-1.,0.25])); nn=np.cross(sd,d); s2=sd*np.cos(tw)+nn*np.sin(tw); n2=np.cross(s2,d); k=(u-.5)*wd(v)
            return c+s2*k+n2*(np.interp(v,[0,.15,1],[3,5,11])*np.sin(u*6.2+v*6+seed)*.8)+d*(tip*st(.72,1,v)*(u-.35)*1.)
        s=sheet(nm,fn,15,nv,'scarfb','scarfin',1.6,out=lambda V:V*[.4,0,1]+[0,60,0],ol=.9); return s
    b=tail('scarf_b',[(-14,-70,752),(-34,-82,690),(-60,-100,600),(-98,-112,500),(-104,-136,400),(-134,-136,318)],[(0,32),(.12,40),(.4,64),(.75,78),(1,58)],.4,66,34); a=tail('scarf_f',[(-34,-66,756),(-72,-78,706),(-106,-94,640),(-150,-94,575),(-172,-108,512)],[(0,28),(.15,38),(.5,58),(1,70)],2.2,46,26)
    q=Paint(b[0].grid,SCARF,(256,1024))
    for l,w,sd in (([(.35,0),(.45,.3),(.30,.62)],8,1),([(.72,.05),(.62,.4),(.72,.75)],7,-1),([(.5,.45),(.42,.7),(.55,.96)],9,1),([(.2,.5),(.16,.7),(.25,.92)],6,-1)): q.fold(l,w,cs,sd)
    q.save(T+'scarfb.png'); return P+b+a
def belt():
    P=[]; th=np.linspace(0,2*np.pi,57); p=np.array([torso(t,568,5) for t in th]); n=np.stack([p[:,0]/65**2,(p[:,1]+3)/50**2,0*th],1); P+=ribbon('belt',p,n,25,3.6,'strap',.9,True)
    y=torso(0.,568,5)[1]; P+=boxframe((3,y+3,568),(1,0,0),(0,0,1),(0,1,0),34,30,5,3.4,'gold')
    for t in (-.62,.70): c=torso(t,568,8.6); n_=U(np.array([np.sin(t),np.cos(t),0])); P+=ribbon('loop',np.array([c+[0,0,k]+n_*.6 for k in (16,0,-16)]),np.tile(n_,(3,1)),6.5,2,'pantsd',.6)
    return P
def leg(m):
    c=[(m*31,-3,574,37,48),(m*33,-5,540,39.5,51),(m*36,-6,495,40.5,51),(m*41,-7,450,39.5,47),(m*46,-7,405,38,44),(m*53,-6,355,35,41),(m*60,-4,318,35.5,41),(m*66,-6,285,32,38),(m*74,-8,240,31.5,37),(m*81,-9,205,36,40),(m*84,-9,186,38,41),(m*86,-9,170,31,34),(m*87,-9,158,28,31)]
    def wob(u,v):
        a=2*np.pi*u; z=574-416*v; return .050*np.sin(v*62+2.2*np.sin(a+m*.6))*st(300,215,z)*st(160,178,z)+.040*np.sin(v*44+1.8*np.sin(a*1+1))*g(z,318,32)+.012*np.sin(a*4+v*11)*st(520,430,z)
    P=tube('leg%d'%m,c,'pants',26,40,wob=wob,cap=False)
    if m>0:
        q=Paint(P[0].grid,PANTS,(1024,2048)); cs=tones(PANTS,(.70,.50,1.16)); F=q.toward((0,1,0),.5); B=q.toward((0,-1,0),.5); L=q.toward((1,0,0),.5); R=q.toward((-1,0,0),.5)
        q.line([(F+.03,v) for v in np.linspace(.05,.72,30)],1.5,'#3a241e'); q.line([(L,v) for v in np.linspace(.03,.93,40)],1.6,'#3a241e')
        D=(R-F+.5)%1-.5; E=(R-B+.5)%1-.5
        for b,e in ((F,D),(B,E)):   # 股から放射に走るしわ（前と後ろ）
            for v0,v1,k,w in ((.215,.175,1.15,11),(.235,.235,.95,9),(.25,.33,.9,13),(.27,.41,.55,10)): q.fold([(b+e*1.0,v0),(b+e*(1-k*.45),(v0*1.1+v1*.9)/2),(b+e*(1-k),v1)],w,cs,1 if v1>.2 else -1,wrap=True)
        for l,w,sd in (([(F-.16,.60),(F-.03,.625),(F+.10,.60)],15,1),([(F+.13,.66),(F+.04,.70),(F-.08,.76)],17,-1),([(B-.15,.575),(B,.60),(B+.13,.585)],18,1),([(B+.12,.67),(B,.70),(B-.10,.755)],14,-1),([(L-.03,.62),(L+.02,.68),(L+.09,.73)],14,1),([(F-.14,.80),(F-.02,.84),(F+.12,.835)],14,1),([(B-.13,.82),(B+.01,.85),(B+.12,.815)],14,1),([(L-.12,.86),(L,.90),(L+.10,.88)],13,1),([(R-.10,.79),(R+.02,.83),(R+.11,.87)],14,-1),([(F-.10,.93),(F,.91),(F+.12,.95)],10,-1),([(B-.10,.94),(B,.915),(B+.12,.94)],10,-1),([(F-.02,.40),(F-.06,.48),(F-.13,.535)],10,1)): q.fold(l,w,cs,sd,wrap=True)
        pass; q.save(T+'pants.png')
    return P
def fly():
    p=np.array([torso(0.02,z,2.2)*[0,1,1]+[1.5,0,0] for z in np.linspace(556,500,8)]); return ribbon('fly',p,np.tile([0,1,0],(8,1)),7,1.2,'pantsd',.35)
def boot(m):
    P=[]; X=m*88; Y=-9
    P+=tube('bcuff%d'%m,[(X,Y,128,27,30),(X,Y,130,33,36),(X,Y,137,34.5,37.5),(X,Y,152,33.5,36.5),(X,Y,162,33,36),(X,Y,165,29,32)],'bcuff',26,11,wob=lambda u,v:.02*np.sin(u*12.6+v*5),cap=False)
    s=tube('shaft%d'%m,[(X,Y,142,25.5,28),(X,Y,118,25,27.5),(X,Y,95,24,27),(X,Y,78,23,26),(X,Y+1,62,24.5,29),(X,Y+2,44,26,32),(X,Y+2,24,26,33)],'boot',26,22,wob=lambda u,v:.035*np.sin(v*30+2*np.sin(u*6.28))*g(v,.5,.16),cap=False); P+=s
    if m>0: q=Paint(s[0].grid,BOOT,(512,512)); cs=tones(BOOT,(.72,.52,1.18)); q.bunch(.38,.62,7,8,cs,3); F=q.toward((0,1,0),.4); q.poly([(F-.085,0),(F-.075,1),(F+.075,1),(F+.085,0)],'#50322a'); q.line([(F-.10,v) for v in np.linspace(0,1,12)],1.3,'#3a231d'); q.line([(F+.10,v) for v in np.linspace(0,1,12)],1.3,'#3a231d'); q.save(T+'boot.png')
    a=m*.30; R=lambda p:(X+p[0]*np.cos(a)+p[1]*np.sin(a),Y+p[1]*np.cos(a)-p[0]*np.sin(a),p[2])
    W=I([(-38,6),(-36,15),(-30,23),(-12,26),(10,27),(38,31),(66,33.5),(86,31),(99,22),(106,11)]); H=I([(-38,32),(-36,48),(-30,60),(-12,70),(14,71),(32,62),(50,52),(68,47),(84,43),(97,35),(106,24)])
    def up(u,v): y=-38+144*v; th=np.pi*(u-.5); k=np.sign(np.sin(th))*abs(np.sin(th))**.75; h=max(np.cos(th),0)**.6; return R((k*W(y),y,18+(H(y)-18)*h))
    s=sheet('foot%d'%m,up,24,30,'foot',out=lambda V:np.stack([V[:,0]*0+X+m*8,V[:,1],V[:,2]*0+14],1)); P+=s
    if m>0: q=Paint(s[0].grid,BOOT,(512,1024)); cs=tones(BOOT,(.72,.52,1.18)); [q.line([(u,v0+b*np.sin(u*np.pi)) for u in np.linspace(0,1,30)],1.8,'#3a231d') for v0,b in ((.60,-.02),(.44,-.10))]; q.fold([(.3,.64),(.5,.655),(.72,.635)],7,cs,1); q.fold([(.34,.70),(.5,.71),(.66,.70)],5,cs,1); q.save(T+'foot.png')
    ys=[-41,-37,-29,0,34,66,88,103,109]; ol=smooth([(9,-41)]+[(W(np.clip(y,-38,106))+3,y) for y in ys[1:-1]]+[(9,109)],3); ring=ol+[(-w,y) for w,y in ol[::-1]]; n=len(ring); V=[]
    for z in (0,20): V+=[R((x,y,z if z or not 4<y<34 else 6)) for x,y in ring]
    F=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))]; V=np.array(V)
    if ((V-V.mean(0))*normals(V,F)).sum()<0: F=[f[::-1] for f in F]
    c=V.mean(0); P.append(Part('sole%d'%m,V,F,'sole',None,U((V-c)*[1,1,0]+[0,0,.01]),1.))
    # ひも：筒の前から甲へ、交差しながら下りる
    zs=[122,107,92,78]; pt=[]
    for z in zs: r=np.interp(z,[78,95,142],[26,27,28]); pt.append([np.array([X+sx*9,Y+r*.96+1.8,z]) for sx in (1,-1)])
    for y in (30,44): pt.append([np.array(R((sx*11,y,H(y)+.2))) for sx in (1,-1)])
    for i in range(len(pt)-1):
        for j in (0,1): p0,p1=pt[i][j],pt[i+1][1-j]; md=(p0+p1)/2+[0,2.2,1.6]; p=np.array(smooth([p0,md,p1],4)+[tuple(p1)]); P+=ribbon('blace',p,np.tile([0,1,.4],(len(p),1)),2.6,1.8,'gold',.45)
    return P
HAND=_w.HAND; JT={}
def arm(m):
    P=[]; S=np.array([m*76,-6,744.]); E=np.array([m*104,-10,628.]); Wr=np.array([m*119,-1,528.]); JT[m]=(S,E,Wr); d=U(E-S); e=U(Wr-E); ln=np.linalg.norm(E-S)
    s=tube('sleeve%d'%m,[(*(S-d*17-[m*12,0,0]),14,18),(*(S-d*6-[m*3,0,0]),22,26),(*(S+d*14),27,30),(*(S+d*45),25.5,28),(*(S+d*78),25.5,27.5),(*(S+d*98),29,30),(*(S+d*112),30,31),(*(E+e*1),26,27)],'sleeve',24,30,wob=lambda u,v:.055*np.sin(v*34+2.2*np.sin(u*6.28+m))*st(.45,.75,v)*st(1.,.86,v)+.02*np.sin(u*18+v*5)*st(1.,.86,v),cap=False); P+=s
    if m>0: q=Paint(s[0].grid,NAVY,(768,1024)); cs=tones(NAVY,(.64,.44,1.22)); F=q.toward((0,1,0),.6); q.crush(F,.68,4,.34,.18,10,cs,5); q.bunch(.62,.97,9,10,cs,6); q.fold([(F-.12,.2),(F-.05,.36),(F-.02,.55)],8,cs,1); q.fold([(F+.3,.22),(F+.26,.4),(F+.3,.56)],8,cs,-1); q.save(T+'sleeve.png')
    s=tube('cuff%d'%m,[(*(E-e*12),25,26),(*(E-e*11),31,32),(*(E+e*2),33.5,34),(*(E+e*20),33,33.5),(*(E+e*33),30.5,31),(*(E+e*37),24,24)],'cuff',26,14,wob=lambda u,v:.03*np.sin(u*12.6+v*7)+.015*np.sin(u*31),cap=False); P+=s
    if m>0: q=Paint(s[0].grid,CREAM,(512,256)); cs=tones(CREAM,(.84,.70,1.05)); q.line([(u,.40+.03*np.sin(u*9)) for u in np.linspace(0,1,30)],2.2,cs[1]); q.bunch(.2,.9,7,8,cs,2); q.save(T+'cuff.png')
    P+=tube('fore%d'%m,[(*(E+e*18),21,21),(*(E+e*42),19.5,20),(*(E+e*68),16,17),(*Wr,12.5,14)],'skin',18,10,cap=False)
    P+=[p for p in _w.glove(m,Wr,e) if p.name not in ('bandt','stud') and not p.name.startswith('band')]
    P+=tube('band%d'%m,[(*(Wr-e*21),15,16),(*(Wr-e*20),17.5,18.5),(*(Wr-e*9),17.8,18.8),(*(Wr+e*3),16.5,17.5),(*(Wr+e*5),13,14)],'black',20,9,cap=False)
    h=HAND[m]; a,b=h['a'],h['b']; c=Wr+e*24; pp=lambda x,z:c+a*9.6+b*x+e*z   # 手の甲の金の模様
    for l in ([(11,-12),(0,8),(-8,-6)],[(6,-13),(0,-1)]): p=np.array(smooth([pp(*q) for q in l],3)+[tuple(pp(*l[-1]))]); P+=ribbon('mark',p,np.tile(a,(len(p),1)),2.2,1.1,'gold',.3)
    return P
def build():
    G=[('neck',neck()),('torso',shirt()+lace()),('coat',coat()),('collar',collar()),('belts',belt()),('scarf',scarf())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boot(m)),('arm%d'%m,arm(m))]
    for n,ps in G:
        for p in ps: p.grp=n
    return [p for _,ps in G for p in ps]
def specs():
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.04}; M={n:t(n,'#a8a0bc') for n in ('coat','collar','sleeve')}; M.update({n:t(n,'#cbb4ac') for n in ('shirt','cuff')}); M.update({n:t(n,'#a08088') for n in ('scarfw','scarfb')}); M.update({n:t(n,'#a89098') for n in ('pants','boot','foot')})
    for n,b,s in (('coatin','#231f3c','#191630'),('scarfin','#7e1e30','#5e1428'),('lace','#6a4028','#4a2c1e'),('strap',STRAP,'#38241e'),('gold',GOLD,'#a86a34'),('gold_flat','#3a2630','#281a24'),('pantsd','#4c3128','#33201c'),('bcuff',CUFFB,'#603e34'),('sole','#50352c','#34221e'),('black',BLACK,'#241f2a'),('skin',SKIN,'#e0956c'),('creamsh','#d8c8a8','#a8957c')): M[n]={'base':b,'shade':s,'th':.04}
    return M
def scene(P):
    """view.py で見るための部品（頭の単位へ直す）"""
    from core import tri; M=specs(); O=[]; hx=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)])
    for p in P:
        s=M[p.mat]; O.append(dict(v=(p.v-HOFF)*HS,f=tri(p.f),uv=None if p.uv is None else np.stack([p.uv[:,0],1-p.uv[:,1]],1),n=p.n,tex=s['tex'] if 'tex' in s else tuple(hx(s['base'])),sh=tuple(hx(s['mul'])/255 if 'tex' in s else hx(s['shade'])/np.maximum(hx(s['base']),1)),th=s['th'],soft=.02,ol=p.ol*2.6))
    return O
if __name__=='__main__':
    import view as V,face,hair; from PIL import Image; from core import tri
    o='/tmp/r2/ren56'; hair.texture('/tmp/r2/hair.png'); F=face.shape(); face.paint(F,face.CFG,o); P=build(); print('体の三角形',sum(len(tri(p.f)) for p in P)); S=V.Scene(face.scene(F,o)+hair.scene('/tmp/r2/hair.png')+scene(P))
    B=(('front',-30),('side',-60),('back',-30)); D=lambda v:dict(light=V.follow({'front':0,'side':-90,'back':180}[v]))
    if 'video' in sys.argv:
        os.makedirs('/tmp/r2/fb',exist_ok=True); k=int(sys.argv[-1])
        for i in range(k,240,4): S.shot(i*1.5,0,(0,0,-685),2080,(1080,1440),light=V.follow(i*1.5)).save('/tmp/r2/fb/%03d.png'%i)
        sys.exit()
    W=Image.new('RGB',(2400,2000))
    for i,(v,x) in enumerate(B):
        for j,cz in enumerate((-330,-1130)): b=(x,cz,1000); W.paste(V.sheet(v,b,(400,1000)),(i*800,j*1000)); W.paste(S.shot(**V.cam(v,b),res=(400,1000),**D(v)),(i*800+400,j*1000))
    W.save('/tmp/r2/body_cmp.jpg',quality=90); W=Image.new('RGB',(2480,1000)); [W.paste(S.shot(y,p,(0,0,-680),2050,(620,1000),light=V.follow(y)),(i*620,0)) for i,(y,p) in enumerate(((35,0),(-40,0),(140,0),(-145,8)))]; W.save('/tmp/r2/body_turn.jpg',quality=90)
    C=(('front',-105,-105,520),('side',-175,-175,350),('back',-86,86,500)); A=[V.sheet(v,(c,-685,2080),(w,1300)) for v,c,_,w in C]; M=[S.shot(**V.cam(v,(c,-685,2080)),res=(w,1300),**D(v)) for v,_,c,w in C]
    W=Image.new('RGB',(1370,2600),(255,240,222))
    for j,Q in enumerate((A,M)):
        x=0
        for q in Q: W.paste(q,(x,j*1300)); x+=q.width
    W.save('/tmp/r2/body_pair.jpg',quality=93)
