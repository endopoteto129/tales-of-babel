# ブラムの服。単位は john56/jwear.py と同じ（x=本人の左+, y=前+, z=靴底から上+）。設定画 hand/art_src/concept/05_bram.png
import numpy as np, jwear as J, body as RB, wear as SW
from cloth import *; from cloth import path3; from facetex import smooth
T=J.T='/tmp/br_'; HAND=RB.HAND; box=SW.box; sect=SW.sect; I=lambda t:interp(t)
NAVY='#2b2a4e'; MET='#8b7e86'; METL='#b9aba9'; METD='#5a4f58'; GRN='#56682f'; GOLD='#eaa63e'; CRM='#f4e2c4'; RED='#a22438'; BR='#5a3a30'
J.NAVY_=NAVY; J.MET=MET; J.BR=BR; J.ORG='#7a4c38'
W=J.W=I([(480,82),(540,82),(560,82),(583,79),(620,85),(660,95),(700,102),(722,98),(738,74),(750,50),(768,34)]); F=J.F=I([(480,62),(540,65),(583,65),(620,68),(660,72),(690,68),(715,55),(740,38),(768,27)]); B=J.B=I([(480,-66),(540,-62),(583,-60),(620,-66),(660,-78),(700,-80),(725,-70),(745,-52),(768,-37)])
torso=J.torso; nr=J.nr; at=J.at
SH=dict(S=(100,-10,708.),E=(160,-14,604.),Wr=(208,-10,494.))
def steel(q,seed=0,n=9,w=5,sides='lrtb'):
    """使い込んだ鉄：むらと擦り傷、明るい縁"""
    rg=np.random.default_rng(seed)
    for i in range(n):
        u,v=rg.uniform(.08,.92,2); r=rg.uniform(7,17); a=np.linspace(0,6.28,9); k=1+rg.uniform(-.35,.35,9); q.poly([q.loc((u,v),(r*c*s,r*.7*d*s)) for c,d,s in zip(np.cos(a),np.sin(a),k)],'#968a90' if i%2 else '#7d717a')
    for i in range(n):
        u,v=rg.uniform(.1,.9,2); l=rg.uniform(5,15); a=rg.uniform(-.9,.9); p=[q.loc((u,v),(t*l*np.cos(a),t*l*np.sin(a))) for t in (-.5,0,.5)]; q.line(p,1.5,'#c9bcb6' if i%3 else METD,'both')
    if sides: q.border(w,sides,METL,1.4)
def rivets(q,l,r=2.6):
    for u,v in l:
        for k,c in ((r+1.1,'#3d333d'),(r,METL)): q.poly([q.loc((u,v),(k*np.cos(a),k*np.sin(a))) for a in np.linspace(0,6.3,10)],c)
def emblem(q,o,k=1.0):
    g=lambda l:[q.loc(o,(x*k,y*k)) for x,y in l]
    q.poly(g([(0,52),(7,30),(3,14),(3,-20),(0,-46),(-3,-20),(-3,14),(-7,30)]),GOLD); q.poly(g([(0,-10),(8,-20),(0,-32),(-8,-20)]),GOLD)
    for m in (1,-1):
        q.line(g([(m*x,y) for x,y in smooth([(2,-6),(12,4),(26,8),(34,20)])]),9,GOLD,True); q.line(g([(m*x,y) for x,y in smooth([(3,-20),(12,-16),(20,-24)])]),6,GOLD,True)
def shirt():
    s=sheet('shirt',lambda u,v:torso(2*np.pi*u+np.pi,770+(478-770)*v),52,40,'shirt',closed=True); q=Paint(s[0].grid,NAVY,(1024,1024)); cs=tones(NAVY,J.NK); vz=lambda z:(770-z)/292; g=lambda l:[q.loc((.5,vz(z)),(x,0)) for x,z in l]
    for m in (1,-1):
        for l in ([(70,570),(76,610),(82,650)],[(84,690),(76,660),(66,640)]): q.fold(g([(m*x,z) for x,z in l]),7,cs,m)
    q.poly(g([(-15,770),(15,770),(9,752),(0,738),(-9,752)]),'#eab088'); q.save(T+'shirt.png'); P=s
    def c(u,v):   # 立ち襟：前だけ浅く開く
        k=abs(2*u-1); sg=1 if u>=.5 else -1; th=np.pi-(np.pi-.20)*k; w=1-v; x,y=sect(sg*th,39+5*w,33+5*w,-42-3*w,2.0,-4); return (-x*-1+sg*6*w*max(k-.8,0)*5,y,np.interp(k,[0,.7,1],[738,734,726])*v+np.interp(k,[0,.6,1],[785,778,762])*w)
    s=sheet('collar',c,48,10,'collar','collarin',2.4); P+=s
    for n in ('collar','collarin'): q=Paint(s[0].grid,NAVY,(1024,256)); q.border(5.5,'lrt'); q.save(T+n+'.png')
    return P
def tabard():
    P=[]
    def f(u,v):   # 胸の緑の前掛け。下は腰の布の中へ
        z=748+(546-748)*v; h=np.interp(v,[0,.25,.6,1],[50,55,64,68]); x=(2*u-1)*h; a=SW.thx(lambda q,k:torso(q,k,7),z,abs(x)); p=torso(a*np.sign(x) if x else 0,z,7); return p
    s=sheet('tabf',f,34,28,'tabf','greenin',2.4); q=Paint(s[0].grid,GRN,(900,1200)); cs=tones(GRN)
    for m in (0,1):
        g=lambda l:[(1-u,v) if m else (u,v) for u,v in l]
        for l in ([(.10,.42),(.24,.52),(.36,.55)],[(.14,1),(.20,.84),(.30,.72)],[(.36,1),(.38,.88),(.44,.76)]): q.fold(g(l),7,cs,-1 if m else 1)
    q.border(8,'lr'); q.border(6,'t'); emblem(q,(.5,.40),1.05); q.save(T+'tabf.png'); P+=s
    def b(u,v):
        z=748+(546-748)*v; k=(2*u-1)*np.interp(v,[0,.3,1],[.62,.80,.95]); return torso(np.pi+k,z,7)
    s=sheet('tabb',b,34,24,'tabb','greenin',2.4); q=Paint(s[0].grid,GRN,(900,1200)); q.hang((.2,.5,.8),.45,1,8,cs,3); q.border(8,'lr'); emblem(q,(.5,.42),1.05); q.save(T+'tabb.png'); P+=s
    # 首もとの鉄の輪と、肩の革帯
    def go(u,v): a=2*np.pi*u+np.pi; z=np.interp(v,[0,1],[757,716])+6*np.cos(a)*-1*v; w=np.interp(v,[0,1],[0,1]); p=torso(a,z,11+2*v); return p
    s=sheet('gorget',go,60,9,'gorget','strapd',3.4,closed=True); q=Paint(s[0].grid,MET,(1600,220)); steel(q,3,14,5,'tb'); rivets(q,[(k/12,.72) for k in range(12)],2.8); q.save(T+'gorget.png'); P+=s
    for m in (1,-1):
        for fr in (1,-1):
            if fr>0: p=np.array([at(m*x,z,14) for x,z in ((66,722),(65,705),(64,685),(66,664))])
            else: p=np.array([torso(np.pi-m*a,z,14) for a,z in ((.80,722),(.80,700),(.82,680),(.84,660))])
            p=path3(p,12); n=np.array([nr(k,k[2]) for k in p]); P+=ribbon('sash',p,n,15,3.2,'strap',.9); e=p[5]+n[5]*2.5; az=n[5]; ax=U(np.cross([0,0,1.],az)); P+=boxframe(e,ax,np.cross(az,ax),az,23,21,4,3)
    return P
def pauldron(m):
    X=I([(0,58),(.22,84),(.5,117),(.75,143),(1,157)]); Zp=I([(0,752),(.22,762),(.5,756),(.75,734),(1,694)]); P=[]
    def f(u,v): k=2*u-1; e=.66+.34*v; return (m*(X(v)-15*k*k*(.4+v)),-14+k*70*e,Zp(v)-26*abs(k)**2.2*(.7+.4*v))
    ce=np.array([m*92,-16,690.]); s=sheet('pauld%d'%m,f,28,18,'plate%d'%m,'strapd',4.6,out=lambda V:np.tile(ce,(len(V),1)),ol=1.3); q=Paint(s[0].grid,MET,(1024,900)); steel(q,5+m,14,7); 
    q.line([(u,.34+.05*np.sin(np.pi*u)) for u in np.linspace(0,1,24)],2.4,'#4a3f49'); q.line([(u,.37+.05*np.sin(np.pi*u)) for u in np.linspace(0,1,24)],3,METL); rivets(q,[(.07,.2),(.93,.2),(.07,.88),(.93,.88),(.5,.92),(.28,.93),(.72,.93)],3.2); q.save(T+'plate%d.png'%m); P+=s
    # 二の腕へ重なる2枚
    S=np.array(SH['S'])*[m,1,1]; E=np.array(SH['E'])*[m,1,1]; d=U(E-S); ou=U(np.array([m*1.,0,.55])-d*(np.array([m*1.,0,.55])@d)); by=np.array([0,1.,0])
    for i,(t0,t1,r0,r1) in enumerate(((14,46,49,56),(38,72,46,52))):
        def g(u,v,t0=t0,t1=t1,r0=r0,r1=r1): a=(2*u-1)*1.75; r=r0+(r1-r0)*v; return S+d*(t0+(t1-t0)*v-7*abs(2*u-1)**2)+ou*np.cos(a)*r+by*np.sin(a)*(r+5)
        s=sheet('capl%d'%m,g,24,8,'lame','strapd',3.6,out=lambda V:S+np.outer((V-S)@d,d),ol=1.2)
        if i==0 and m==1: q=Paint(s[0].grid,MET,(900,260)); steel(q,9,9,5.5,'lrb'); rivets(q,[(.06,.6),(.94,.6)],3); q.save(T+'lame.png')
        P+=s
    return P
def arm(m):
    S,E,Wr=[np.array(SH[k])*[m,1,1] for k in ('S','E','Wr')]; d=U(E-S); e=U(Wr-E); k=lambda t:E+e*t; L=np.linalg.norm(Wr-E); P=[]
    s=tube('sleeveu%d'%m,[(*(S-d*22+np.array([-m*14,0,-6])),10,18),(*(S-d*6+np.array([0,0,-4])),30,38),(*(S+d*20),38,45),(*(S+d*60),38,43),(*(S+d*92),34,38),(*(S+d*114),36,40),(*(E+e*6),33,37),(*(E+e*20),28,31)],'sleeve%d'%m,28,30,wob=lambda u,v:.03*np.sin(v*26+np.sin(u*6.28)*2)*np.clip((v-.4)/.2,0,1),cap=False); q=Paint(s[0].grid,NAVY,(768,768)); cs=tones(NAVY,J.NK); q.crush(q.toward((0,1,0),.8),.80,4,.32,.16,8,cs,28+m); q.crush(q.toward((-m,.3,-.5),.5),.45,4,.32,.3,9,cs,25+m); q.save(T+'sleeve%d.png'%m); P+=s
    ax=U(np.cross(e,[0,1,0])); ax=ax*np.sign(ax[0]*m); by=np.array([0,1.,0])
    # 前腕の鉄：ひじ側が開いた筒。手首に太い輪
    s=tube('cuffv%d'%m,[(*k(10),33,36),(*k(14),36,39),(*k(34),34,37),(*k(64),28.5,31),(*k(88),24,26.5),(*k(93),23,25)],'vamb',26,14); q=Paint(s[0].grid,MET,(900,500)); steel(q,12,14,5.5,'tb'); q.line([(.0,0),(.0,1)],3,METD); q.line([(.5,0),(.5,1)],3,METD); q.save(T+'vamb.png'); P+=s
    s=tube('cuffw%d'%m,[(*k(82),26,28.5),(*k(85),29.5,32),(*k(100),27.5,30),(*k(106),25,27.5)],'vcuff',26,8); q=Paint(s[0].grid,MET,(700,130)); steel(q,14,6,4,'tb'); q.save(T+'vcuff.png'); P+=s
    b=U(d-e*(d@e)); ow=U(ax*1.0-by*.45)   # ひじ当て：外と後ろを覆う丸い板
    def el(u,v): a=(2*u-1)*1.65; r=np.interp(v,[0,.5,1],[39,46,41])*(1+.10*np.exp(-(a/.5)**2)); dr=U(d+e); o=U(ow-dr*(ow@dr)); sd=np.cross(dr,o); return E+dr*np.interp(v,[0,1],[-24,24])*(1-.25*abs(2*u-1))+o*np.cos(a)*r+sd*np.sin(a)*(r-2)
    s=sheet('cuffe%d'%m,el,22,12,'elbow','strapd',3.4,out=lambda V:np.tile(E,(len(V),1)),ol=1.2); q=Paint(s[0].grid,MET,(700,300)); steel(q,16,8,5.5); rivets(q,[(.1,.5),(.9,.5)],3); q.save(T+'elbow.png'); P+=s
    g=RB.glove(m,Wr,e); K=1.20; h=HAND[m]; f=lambda q:Wr+(q-Wr)*K; HAND[m]=dict(h,fing=[[f(q) for q in r] for r in h['fing']],thumb=[f(q) for q in h['thumb']])
    for p in g:
        if p.name.startswith(('hand','glove')): p.v=f(p.v); p.mat='glove'; P.append(p)
    P+=tube('cuffg%d'%m,[(*k(L-24),20,22),(*k(L-10),20,22),(*k(L+2),18.5,21)],'glove',20,8); return P
def SK(t,z,g):
    k=np.clip((545-z)/180,0,1.6); return sect(t,82+g+26*k,63+g+20*k,-62-g-26*k)
def cloths():
    P=[]
    def fl(nm,a0,a1,hem,mt,back,g,base,sz,wv=3.0,nu=26,nv=26,top=552,spread=1.0):
        def f(u,v):
            zb=np.interp(u,np.linspace(0,1,len(hem)),hem); z=top+(zb-top)*v; a=a0+(a1-a0)*(.5+(u-.5)*(.86+.14*v*spread)); x,y=SK(a,z,g+3*v); n=np.array([np.sin(a),np.cos(a)]); o=wv*v*np.sin(u*np.pi*5+1.); return (x+n[0]*o,y+n[1]*o,z)
        s=sheet(nm,f,nu,nv,nm if mt is None else mt,back,2.4); return s,Paint(s[0].grid,base,sz)
    # 赤い内布、紺の腰布、緑の垂れ、生成りの前掛けの順に重ねる
    for m,n in ((1,'l'),(-1,'r')):
        s,q=fl('redc'+n,*sorted((m*.62,m*2.35)),(236,222,250,228),'redc','redd',2,RED,(800,900)); 
        if m>0: q.hang((.15,.4,.65,.88),.1,.98,9,tones(RED),4); q.save(T+'redc.png')
        P+=s
        s,q=fl('navc'+n,*sorted((m*.74,m*2.10)),(262,254,262),'navc','navyin',7,NAVY,(800,900))
        if m>0: q.hang((.18,.42,.62,.85),.05,.95,9,tones(NAVY,J.NK),5); q.border(6,'lrb'); q.save(T+'navc.png')
        P+=s
    s,q=fl('grnf',-.62,.62,(236,222,206,222,236),None,'greenin',12,GRN,(800,1100),2.); q.hang((.2,.5,.8),.55,.92,8,tones(GRN),6); q.border(9,'lrb'); emblem(q,q.loc((.5,1),(0,48)),.62); q.save(T+'grnf.png'); P+=s
    s,q=fl('grnb',np.pi-.78,np.pi+.78,(238,220,246,206,246,220,238),None,'greenin',12,GRN,(1000,1100),3.); q.hang((.14,.32,.5,.68,.86),.05,.9,10,tones(GRN),7); q.border(9,'lrb')
    for m in (1,-1): q.line([q.loc((.5+m*.36,.92),(m*x,y)) for x,y in smooth([(8,-8),(2,10),(-12,14),(-8,30)])],6,GOLD,True)
    q.save(T+'grnb.png'); P+=s
    # 前掛け
    hem=(292,300,284,298,278,296,288,300,290); s,q=fl('apron',-1.12,1.12,hem,None,'creamsh',17,CRM,(1200,1000),3.5,40,28); cs=tones(CRM,(.86,.72,1.02)); q.hang((.08,.24,.44,.74,.92),0,.8,9,cs,8); rg=np.random.default_rng(5)
    for i in range(26):   # しみと焼けこげ
        u=rg.choice([rg.uniform(.05,.35),rg.uniform(.6,.95)]); v=rg.uniform(.72,.97); r=rg.uniform(2,7); q.poly([q.loc((u,v),(r*np.cos(a)*rg.uniform(.7,1.2),r*np.sin(a)*rg.uniform(.6,1.1))) for a in np.linspace(0,6.28,8)],'#d9b48c' if i%3 else '#b98a6a')
    o=(.70,.80); q.poly([q.loc(o,p) for p in ((-13,14),(13,13),(14,-13),(-12,-14))],'#b07a78'); 
    for a,b in (((-13,14),(13,13)),((13,13),(14,-13)),((14,-13),(-12,-14)),((-12,-14),(-13,14))):
        for t in np.linspace(.1,.9,5): p=np.array(a)*(1-t)+np.array(b)*t; n=np.array([-(b[1]-a[1]),b[0]-a[0]]); n=n/np.hypot(*n)*3.4; q.line([q.loc(o,p-n),q.loc(o,p+n)],1.5,'#5a3a3a')
    q.line([q.loc((.15,.62),(-7,7)),q.loc((.15,.62),(7,-7))],1.8,'#5a3a3a'); q.line([q.loc((.15,.62),(7,7)),q.loc((.15,.62),(-7,-7))],1.8,'#5a3a3a')
    q.poly([(.24,.30),(.66,.30),(.65,.52),(.25,.52)],'#efd8b6'); q.line([(.24,.30),(.66,.30)],2.6,'#8a6a5a'); q.line([(.66,.30),(.65,.52),(.25,.52),(.24,.30)],1.6,'#a8856c'); q.save(T+'apron.png'); P+=s
    # 物入れの木べらと匙、手ぬぐい
    fp=lambda a,z,g:np.array([*SK(a,z,g),z]); c=fp(-.36,470,31); P+=tube('spoon',[(c[0],c[1],452,3.4,3),(c[0]-1,c[1]+1,480,3.4,3),(c[0]-2,c[1]+2,492,6,3.4),(c[0]-3,c[1]+3,506,10,4.5),(c[0]-3,c[1]+3,518,7,4),(c[0]-3,c[1]+3,522,3,2)],'wood',12,14)
    c=fp(-.10,470,31); P+=box((c[0],c[1],478),(1,0,0),(0,0,1),(0,1,0),5,44,4,'woodd'); P+=box((c[0],c[1],502),(1,0,.06),(0,0,1),(0,1,0),17,24,4,'woodd',None,.9)
    def tw(u,v): a=-.50+.42*u; z=478-88*v; x,y=SK(a,z,31+2.5*np.sin(u*9)); return (x,y,z)
    s=sheet('towel',tw,16,12,'towel','creamsh',2.6); q=Paint(s[0].grid,'#fbf0dc',(256,512)); q.hang((.3,.7),0,.9,4,cs,2)
    for v in (.80,.85,.90): q.line([(0,v),(1,v)],2.0,'#b8404a')
    q.save(T+'towel.png'); P+=s; return P
def belts():
    P=[]; th=np.linspace(0,2*np.pi,61)
    for i,(z,w,g) in enumerate(((556,17,20),(544,15,21))):
        p=np.array([(*sect(t,78+g-3*(z>550),60+g,-59-g),z+3*np.sin(t*2+i)) for t in th]); n=np.stack([np.sin(th),np.cos(th),0*th+.1],1); P+=ribbon('belt',p,n,w,4,'cream',1.,True)
    def bow(c,n,s=1.,tl=(80,96),nm='tail'):   # 大きな蝶結びと垂れる端
        n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); c=np.array(c,float); g=lambda x,y,z:c+a*x*s+np.array([0,0,1.])*z*s+n*y*s; o=[]
        for m in (1,-1):
            pts=[g(0,3,0),g(m*14,9,9),g(m*30,11,14),g(m*40,8,6),g(m*31,3,-5),g(m*13,2,-4),g(0,2,0)]; q=path3(pts,26); w=np.interp(np.linspace(0,1,26),[0,.35,.6,1],[7,20,20,7])*s; ns=np.tile(n*.55+np.array([0,0,.84]),(26,1)); o+=ribbon('bow',q,ns,w,2.4,'cream',1.)
            q=path3([g(m*2,3,-2),g(m*9,6,-24),g(m*(15 if m>0 else 10),5,-tl[m>0]*.6),g(m*(20 if m>0 else 12),6,-tl[m>0])],20); o+=ribbon(nm,q,np.tile(n,(20,1)),np.interp(np.linspace(0,1,20),[0,.3,1],[9,17,21])*s,2.2,'cream',1.)
        return o+box(g(0,2,0),a,(0,0,1),n,13*s,15*s,9*s,'cream',None,1.,.3)
    a=.62; x,y=sect(a,104,85,-80); P+=bow((x,y,549),(np.sin(a),np.cos(a),0),.95,(78,96)); x,y=sect(np.pi,104,85,-84); P+=bow((x,y-1,549),(0,-1,0),1.5,(100,128)); return P
def leg(m):
    pt=[(m*37,0,505,44,58),(m*44,-2,470,48,60),(m*54,-3,420,49,59),(m*62,-5,370,48,57),(m*70,-9,320,50,58),(m*76,-13,280,55,61),(m*79,-15,250,58,61),(m*80,-16,228,51,55),(m*80,-17,210,41,45),(m*80,-18,185,31,34)]
    s=tube('leg%d'%m,pt,'pants',34,50,wob=lambda u,v:.045*np.sin(v*30+np.sin(u*6.28)*2.2)*np.clip((v-.45)/.2,0,1)*np.clip((1-v)/.08,0,1)); q=Paint(s[0].grid,NAVY,(900,900)); cs=tones(NAVY,J.NK)
    q.crush(q.toward((0,1,0),.45),.10,4,.30,.16,10,cs,21); q.bunch(.62,.97,11,10,cs,24); q.save(T+'pants.png'); return s
def boots(m):
    P=[]; X=m*81; Pn=J.Paint
    class PS(Pn):   # ジョンの靴の絵を、鉄の地に描き替える
        def save(s,p): 
            q=Pn(s.G,MET,(s.W//s.ss,s.H//s.ss)); steel(q,len(p),12,5,'' if 'foot' in p else 'tb'); 
            if 'foot' in p:
                for v in (.34,.52,.70): q.line([(u,v+.05*np.sin(np.pi*u)) for u in np.linspace(0,1,24)],2.2,'#4a3f49'); q.line([(u,v+.016+.05*np.sin(np.pi*u)) for u in np.linspace(0,1,24)],3.4,METL)
            q.d=q.d; Pn.save(q,p)
    J.Paint=PS; o=J.CRM; J.CRM=METL; P=J.boots(m); J.Paint=Pn; J.CRM=o
    def kn(u,v): a=(2*u-1)*1.35; r=np.interp(v,[0,.25,.6,1],[56,63,58,44]); return (X+np.sin(a)*r,-16+np.cos(a)*(r+6)+3*np.exp(-(a/.35)**2),np.interp(v,[0,1],[266,192])-10*abs(2*u-1)**2*(1-v)+12*abs(2*u-1)**2*v)
    for p in list(P):   # かかととつま先の穴をふさぐ
        if p.name=='foot%d'%m:
            for r in (p.grid[0],p.grid[-1]):
                V=np.vstack([r,r.mean(0)]); k=len(r); Fc=[(i,(i+1)%k,k) for i in range(k)]; Fc=Fc if (normals(V,Fc).sum(0)@(r.mean(0)-p.grid.reshape(-1,3).mean(0)))>0 else [f[::-1] for f in Fc]; P.append(Part('footcap',V,Fc,'steel',None,None,0.))
    s=sheet('kneec%d'%m,kn,24,12,'kneec','strapd',4,out=lambda V:np.stack([V[:,0]*0+X,V[:,1]*0-16,V[:,2]],1),ol=1.2); q=Paint(s[0].grid,MET,(700,340)); steel(q,21,10,6); q.line([(u,.62) for u in np.linspace(0,1,20)],2.4,'#4a3f49'); rivets(q,[(.07,.35),(.93,.35)],3.2); q.save(T+'kneec.png')
    return [p for p in P if not p.name.startswith('knee') and not (p.name.startswith(('bstrap','bstrapt')) and (p.v[:,2].mean()>160 or p.v[:,2].mean()<90))]+s
def build():
    G=[('torso',shirt()),('vest',tabard()),('cloth',cloths()),('belts',belts())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boots(m)),('pauld%d'%m,pauldron(m)),('arm%d'%m,arm(m))]
    P=[p for g,ps in G for p in SW.grp(ps,g)]
    for p in P:   # 鉄の板の厚みは金でなく暗い鉄色
        if p.name.endswith('_rim') and p.name.startswith(('pauld','capl','gorget','kneec','cuffe','instep')): p.mat='strapd'
    return P
def specs():
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.02}; M={}
    M.update({n:t(n,'#8f89b2') for n in ('shirt','collar','collarin','pants','navc','sleeve1','sleeve-1')}); M.update({n:t(n,'#948f92') for n in ('tabf','tabb','grnf','grnb')}); M['redc']=t('redc','#a07090'); M.update({n:t(n,'#a598b2') for n in ('gorget','plate1','plate-1','lame','vamb','vcuff','elbow','boot','foot','instep','kneec')}); M.update({n:t(n,'#cbaaa2') for n in ('apron','towel')})
    for n,b,s in (('steel',MET,'#5c5064'),('navy',NAVY,'#1b1736'),('navyin','#231d42','#17132c'),('strap',BR,'#3c2424'),('strapd','#453a44','#2c242e'),('orange','#8a6048','#5e3e36'),('gold',GOLD,'#a9672a'),('metlit',GOLD,'#a9672a'),('redd','#7c1a30','#521028'),('greenin','#3f4d28','#2b3520'),('sole','#4a332e','#2e2020'),('soled','#33231f','#221716'),('brown',BR,'#3c2424'),('glove','#54392f','#35231f'),('cream',CRM,'#c9a898'),('creamsh','#d3b79c','#a98c80'),('wood','#b97a44','#7e4c30'),('woodd','#6b4632','#452c26'),('green',GRN,'#38462a')): M[n]={'base':b,'shade':s,'th':.02}
    return M
