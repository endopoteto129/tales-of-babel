# ソナの体と衣装。単位は設定画01の画素：x=本人の左+, y=前+, z=靴底から上+
import numpy as np, body as RB
from cloth import *
from cloth import path3
from facetex import smooth
T='/tmp/ts_'; TEAL='#2c5a6a'; CREAM='#f6e4d4'; LEA='#4d3e42'; TIGHT='#453a40'; GOLD='#eaa63e'
I=lambda t: interp(t); HAND=RB.HAND
W=I([(560,70),(600,62),(620,55),(640,46),(655,44),(680,46),(700,50),(720,54),(735,56),(760,57),(775,60),(785,56),(792,44),(800,27),(812,20),(830,18)])
F=I([(560,56),(620,52),(655,50),(690,55),(705,61),(720,70),(735,73),(752,69),(772,53),(785,41),(797,29),(812,24),(830,22)])
B=I([(560,-52),(620,-38),(655,-32),(690,-40),(730,-47),(760,-49),(780,-44),(792,-37),(805,-30),(830,-26)])
def sect(th,w,f,b,p=2.2,c=0.0):
    s,k=np.sin(th),np.cos(th); d=np.where(k>0,f-c,c-b); r=(np.abs(s/w)**p+np.abs(k/d)**p)**(-1/p); return r*s,c+r*k
def torso(th,z,g=0): x,y=sect(th,W(z)+g,F(z)+g,B(z)-g); return np.array([x,y,z],float)
JW=I([(668,66),(690,63),(735,63),(765,66),(778,64),(787,55),(793,43),(800,31)]); JB=I([(668,-46),(700,-49),(760,-53),(780,-48),(793,-40),(802,-33)])
def jack(th,z,g=0): x,y=sect(th,JW(z)+g,max(F(z)+3.5,46 if z<700 else 0)+g,JB(z)-g); return np.array([x,y,z],float)
def thx(fn,z,x):   # 断面で横位置xになる角度
    t=np.linspace(0,np.pi/2,60); return np.interp(x,[fn(q,z)[0] for q in t],t)
def nrm(fn,th,z): a=fn(th+0.02,z)-fn(th-0.02,z); return U(np.array([-a[1],a[0],0.0])*(1 if (-a[1]*np.sin(th)+a[0]*np.cos(th))>0 else -1))
def skirt(th,v,g=0): return sect(th,60+62*v**0.9+g,56+43*v**0.9+g,-(42+52*v**0.9)-g,2.0)
def shirt():
    s=sheet('shirt',lambda u,v: torso(2*np.pi*u+np.pi,806+(640-806)*v,0),52,34,'shirt',closed=True); q=Paint(s[0].grid,CREAM,(1024,1024)); cs=tones(CREAM,(.86,.74,1.))
    for m in (1,-1):   # 胸の下と腰のしわ
        for l,w in (([(.5+m*.030,.60),(.5+m*.075,.50),(.5+m*.135,.44)],6),([(.5+m*.035,.99),(.5+m*.05,.86),(.5+m*.085,.72)],6),([(.5+m*.10,.99),(.5+m*.105,.88),(.5+m*.13,.76)],5),([(.5+m*.02,.10),(.5+m*.06,.17),(.5+m*.12,.20)],5)): q.fold(l,w,cs,m)
    for o in (-6,6): q.line([q.loc((0.5,v),(o,0)) for v in np.linspace(0.1,1,20)],0.8,'#b9a097')
    for m in (1,-1): q.line([q.loc((0.5,v),(m*x,0)) for v,x in smooth([(0.24,20),(0.42,30),(0.6,28),(0.8,18),(1,17)])],0.8,'#b9a097')
    for z in (736,713,703,677,663): v=(806-z)/166; q.poly([q.loc((0.5,v),(2.7*np.cos(t),2.7*np.sin(t))) for t in np.linspace(0,6.28,14)],GOLD)
    q.save(T+'shirt.png')
    # サスペンダー
    for m in (1,-1):
        p=np.array([torso(m*thx(torso,z,x),z,1.2) for z,x in ((712,45),(690,37),(672,30),(655,24))]); p=path3(p,14); s+=ribbon('susp',p,np.array([nrm(torso,m*0.6,680)]*14),9,1.4,'strap',0.7)
        c=torso(m*thx(torso,662,26),662,2.5); s.append(gemq(c,nrm(torso,m*0.6,662),5,9))
    return s
def gemq(c,n,w,h,mat='gold',d=2.5):
    n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); V=np.array([c+n*d,c+b*h,c+a*w,c-b*h,c-a*w]); Fc=[(0,1,2),(0,2,3),(0,3,4),(0,4,1)]
    if normals(V,Fc)[0]@n<0: Fc=[f[::-1] for f in Fc]
    return Part('gemq',V,Fc,mat,None,None,0.8)
def jacket():
    P=[]; zt,zb=798,672; edge=I([(668,42),(700,43),(735,45),(760,44),(778,38),(798,31)])
    def up(u,v):
        k=abs(2*u-1); z=zt+((zb+ (8*k**4)+5*np.sin(np.pi*k)*0)-zt)*v; a=thx(jack,z,edge(z)); th=a+(2*np.pi-2*a)*u; return jack(th,z,0.6*np.sin(v*9+u*5)*v)
    s=sheet('jk_up',up,72,30,'jk','tealin',1.8); P+=s; q=Paint(s[0].grid,TEAL,(2048,1024)); cs=tones(TEAL,TK)
    for m in (0,1):   # わきへ引かれるしわと、裾から上がる短いひだ
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]; sd=-1 if m else 1
        for l,w in (([(.215,.34),(.16,.44),(.09,.50)],7),([(.225,.42),(.18,.60),(.12,.74)],6),([(.28,.36),(.33,.46),(.40,.52)],7),([(.27,.44),(.30,.62),(.36,.76)],6),([(.16,1),(.17,.86),(.20,.70)],6),([(.41,1),(.405,.86),(.38,.70)],6)): q.fold(f(l),w,cs,sd)
    q.border(5.2,'lrb')
    for m in (0,1):
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]; e=1 if not m else 0; sg=1 if not m else -1
        for o,sx in (((0.0,1.0),1),((0.27,1.0),-1)):   # 裾の角の葉
            o2=f([o])[0]; g=lambda l:[q.loc(o2,(x*sx*sg,y)) for x,y in l]; q.line(g(smooth([(6,8),(13,16),(20,24)])),4.2,GOLD,True); q.line(g(smooth([(12,10),(18,13),(27,10)])),3.4,GOLD,True); q.line(g(smooth([(8,16),(9,24),(14,30)])),3.2,GOLD,True)
        q.line(f(smooth([(0.02,0.45),(0.05,0.36),(0.07,0.5),(0.085,0.6)])),2.6,GOLD,'both')
        q.line(f([(0.33,0.35),(0.345,0.7),(0.35,1)]),0.9,'#1b3a47')
    o=(0.5,0.37); g=lambda l:[q.loc(o,p) for p in l]   # 背中の四方の星
    q.poly(g([(0,32),(7,13),(3,4),(-3,4),(-7,13)]),GOLD); q.poly(g([(0,-34),(7,-14),(3,-4),(-3,-4),(-7,-14)]),GOLD)
    for m in (1,-1):
        q.poly(g([(m*48,-1),(m*16,8),(m*4,3),(m*4,-3),(m*16,-9)]),GOLD)
        for k in (1,-1): q.line(g(smooth([(m*4,k*5),(m*9,k*9),(m*13,k*14)])),4.5,GOLD,True)
    q.poly(g([(3*np.cos(t),3*np.sin(t)) for t in np.linspace(0,6.28,12)]),'#1d2a36'); q.save(T+'jk.png')
    for m in (1,-1):   # 肩の金の縁
        p=path3([jack(m*thx(jack,z,x),z,1.2)*np.array([1,yk,1])+np.array([0,yo,0]) for z,x,yk,yo in ((793,42,0,-4),(789,52,0,-5),(784,62,0,-7))],10); P+=ribbon('shtrim',p,np.tile([0,0,1.],(10,1)),5,1.6,'gold',0.5)
    return P
def collar():
    P=[]
    def c(u,v):
        th=0.62+(2*np.pi-1.24)*u; w=1-v; fr=np.clip((abs(u-0.5)*2-0.5)/0.5,0,1); x0,y0=sect(th,33,24,-36,2.0,-4); zb=np.interp(abs(u-0.5)*2,[0,0.6,1],[797,794,781]); zt=np.interp(abs(u-0.5)*2,[0,0.5,0.85,1],[825,822,817,811])
        fl=w**1.2*(14+20*fr); return (x0+np.sin(th)*fl+np.sign(np.sin(th))*fr*w*10,y0+np.cos(th)*0.8*fl-fr*w*2,zb+(zt-zb)*w)
    s=sheet('collar',c,48,12,'collar','collarin',2.0); P+=s
    for n,col in (('collar',TEAL),('collarin','#23495a')): q=Paint(s[0].grid,col,(1024,256)); q.border(5,'lrt'); q.save(T+n+'.png')
    def sc(u,v): w=1-v; a=0.02; th=a+(2*np.pi-2*a)*u; x,y=sect(th,20+2*w+4*v,20+2*w+3*v,-24,2.0,-3); return (x,y,796+18*w)
    P+=sheet('stand',sc,36,8,'cream','creamsh',1.2)
    for m in (1,-1):   # 開いたシャツ襟の先
        V=np.array([0,4,0.])+np.array([(m*3,29,803),(m*12,26,809),(m*21,20,803),(m*22,28,790),(m*15,42,778),(m*5,38,792)],float); V2=np.vstack([V,V.mean(0)+[0,2,0]]); Fc=[(i,(i+1)%6,6) for i in range(6)]
        if normals(V2,Fc)[:,1].sum()<0: Fc=[f[::-1] for f in Fc]
        P.append(Part('flap',V2,Fc,'cream',None,None,1.0))
    return P
def harness():
    P=[]
    for m in (1,-1):   # 肩から脇へ下りる革帯（前と背中）
        for fr in (1,-1):
            pts=[(m*47,-6,797)]
            for z,x in ((788,49),(770,55),(745,60),(715,61.5)):
                x=x if fr>0 else x-[3,6,7,3][(788,770,745,715).index(z)]; a=thx(lambda q,k:jack(q,k)*np.array([1,1,1]),z,x) if fr>0 else np.arctan2(x,1); a=a if fr>0 else np.pi-np.interp(x,[jack(np.pi-t,z)[0] for t in np.linspace(0,1.57,60)],np.linspace(0,1.57,60)); pts.append(jack(m*a,z,1.6)) 
            p=path3(pts,18); n=np.array([U(np.array([q[0]*0.5,fr*50,60 if i<3 else 4.])) for i,q in enumerate(p)]); P+=ribbon('hstrap',p,n,9,2.2,'strap',0.8)
        c=jack(m*thx(jack,772,54),772,3); n=nrm(jack,m*0.9,772); ax=U(np.cross([0,0,1.],n)); P+=boxframe(c,ax,(0,0,1),n,15,17,3,2.5)
    p=path3([jack(m*thx(jack,z,x),z,3.4) for m,z,x in ((-1,772,52),(-1,776,32),(1,778,4),(1,776,32),(1,772,52))],24); P+=ribbon('chest',p,np.array([U(np.array([q[0]*0.6,50,18.])) for q in p]),9,2.2,'strap',0.8)
    c=np.array([0,F(778)+7,778.]); n=np.array([0,0.93,0.36]); P+=box(c,(1,0,0),U(np.cross(n,[1,0,0])),n,25,9,5,'gold'); P.append(gemq(c+np.array([0,14,-22]),(0,0.95,0.3),11,17,'goldlit',5)); P.append(gemq(c+np.array([0,4,4]),(0,0.9,0.4),6,15,'gold',4)); P.append(gemq(np.array([0,32,795.]),(0,0.9,0.4),9,8,'strap',5)); P.append(gemq(np.array([0,37,795.]),(0,0.9,0.4),4,7,'gold',2))
    return P
def box(c,ax,ay,az,w,h,d,mat,front=None,ol=1.0,bev=0.12):
    """角を落とした箱。c=裏面の中心, az=表の向き"""
    c,ax,ay,az=[np.array(k,float) for k in (c,ax,ay,az)]; ax,ay,az=U(ax),U(ay),U(az); r=bev*min(w,h); R=[(-w/2+r,-h/2),(w/2-r,-h/2),(w/2,-h/2+r),(w/2,h/2-r),(w/2-r,h/2),(-w/2+r,h/2),(-w/2,h/2-r),(-w/2,-h/2+r)]
    V=[];b=min(2.5,d*0.3)
    for s,z in ((1,0),(1,d-b),(1-2*b/min(w,h),d)): V+=[c+ax*x*s+ay*y*s+az*z for x,y in R]
    Fc=[(i*8+j,i*8+(j+1)%8,(i+1)*8+(j+1)%8,(i+1)*8+j) for i in range(2) for j in range(8)]+[tuple(range(8))[::-1]]; V=np.array(V)
    P=[Part('box',V,Fc,mat,None,None,ol)]
    if (normals(V,Fc)*(V-c-az*d/2)).sum()<0: P[0].f=[f[::-1] for f in Fc]
    uv=np.array([(0.5+x/w,0.5+y/h) for x,y in R]); f=[tuple(range(8))]; vf=V[16:]
    if normals(vf,f)[0]@az<0: f=[f[0][::-1]]
    P.append(Part('boxf',vf,f,front or mat,uv,None,0.0)); return P
def grp(ps,g):
    for p in ps: p.grp=g
    return ps
def skirts():
    P=[]; zt=634
    def panel(nm,a0,a1,hem,flp=False):
        def f(u,v):
            v1=v; z=zt+(np.interp(u,[0,.5,1],hem)-zt)*v; a=a0+(a1-a0)*(0.5+(u-0.5)*(0.80+0.20*v)); x,y=skirt(a,np.clip((634-z)/122,0,1.05),2.5+2.0*np.sin(np.pi*u)*v); return (x,y,z)
        s=sheet('sk_'+nm,f,22,16,'sk_'+nm,'tealin',1.6); q=Paint(s[0].grid,TEAL,(768,768)); q.hang((.14,.30,.44,.60,.74,.88),0,.82,7,tones(TEAL,TK),len(nm),.12); q.border(6,'lrb'); q.fleur(q.loc((0.5,1),(0,22)),1.25)
        for m in (1,-1): o=(0,1) if m>0 else (1,1); q.line([q.loc(o,(m*x,y)) for x,y in smooth([(8,9),(14,14),(20,22)])],4,GOLD,True); q.line([q.loc(o,(m*x,y)) for x,y in smooth([(12,10),(20,12),(26,19)])],2.8,GOLD,True)
        q.save(T+'sk_%s.png'%nm); return s
    P+=panel('f',-0.40,0.40,(508,511,508)); P+=panel('b',np.pi-0.44,np.pi+0.44,(522,528,522))
    for m,n in ((1,'l'),(-1,'r')): P+=panel('s1'+n,*sorted((m*0.52,m*1.52)),(507,518,515) if m>0 else (515,518,507)); P+=panel('s2'+n,*sorted((m*1.60,m*2.62)),(517,522,512) if m>0 else (512,522,517))
    # 下の暗い布とフリル
    P+=sheet('under',lambda u,v:(*skirt(2*np.pi*u,v*0.92,-1.5),640-116*v),60,8,'tealsh',None,1.2,ol=0.0,closed=True)
    def fr(u,v):
        a=2*np.pi*u; w=np.sin(a*15+0.7*np.sin(a*4)); z0=547-57*v; k=np.clip((522-z0)/30,0,1)**1.3; x,y=skirt(a+0.05*k*np.cos(a*15),(634-z0)/122-0.09*(1-k),-5+k*(3+11*w)); return (x,y,z0+k*(3*w+4*np.sin(a*4)))
    s=sheet('frill',fr,241,9,'cream','creamsh',1.4,closed=True); P+=s; P+=sheet('frill_in',fr,241,9,'creamsh',None,1.4,closed=True,ol=0.0,out=lambda V:V*3)
    P+=sheet('frill2',lambda u,v:(lambda a:(*skirt(a,0.70+0.30*v,-9+6*v*np.sin(a*17+1)),540+(478-540)*v+3*v*np.sin(a*5+1)))(2*np.pi*u),205,7,'creamsh','creamsh',1.2,closed=True,ol=0.7)
    return P
def ring(z,g,wd,n=61,zf=None,mat='strap',nm='belt',trim=True):
    th=np.linspace(0,2*np.pi,n); zz=np.array([zf(t) if zf else z for t in th]); p=[]
    for t,q in zip(th,zz): x,y=skirt(t,np.clip((634-q)/122,0,1),g) if zf else sect(t,max(W(q),60)+g,max(F(q),56)+g,min(B(q),-41)-g); p.append((x,y,q))
    p=np.array(p); n_=np.stack([np.sin(th),np.cos(th),0.25*np.ones(n)],1); P=ribbon(nm,p,n_,wd,3,mat,0.9,True)
    if trim:
        for k in (wd/2-1,-wd/2+1): P+=ribbon(nm+'t',p+np.array([0,0,k]),n_,1.6,3.8,'gold',0.0,True)
    return P
def belts():
    P=ring(655,0.5,13,nm='corset',trim=False)+ring(641,7.5,19); P+=boxframe((6,F(641)+15,640),(1,0,0),(0,0,1),(0,1,0.1),36,30,5,3.5)
    zf=lambda t:610-6*np.cos(t)+7*np.sin(t)+13*np.cos(2*t); P+=ring(0,7.5,14,zf=zf,nm='belt2')
    return P
def pouch(th,z,w,h,d,nm,tilt=0.0,g=4,cart=False):
    x,y=skirt(th,np.clip((634-z)/122,0,1),g); az=U(np.array([np.sin(th),np.cos(th),0.42])); ax=U(np.cross([0,0,1.],az))*-1; ax=ax if ax@np.array([np.cos(th),-np.sin(th),0])>0 else -ax; ay=np.cross(az,ax); ay=ay if ay[2]>0 else -ay; r=tilt; ax,ay=ax*np.cos(r)+ay*np.sin(r),ay*np.cos(r)-ax*np.sin(r)
    c=np.array([x,y,z]); P=box(c,ax,ay,az,w,h,d,'leather','pch_'+nm,1.0,0.16)
    from PIL import Image as Im, ImageDraw as Dr
    k=6; im=Im.new('RGB',(int(w*k),int(h*k)),LEA); D=Dr.Draw(im); e=5*k; D.rounded_rectangle([k,k,w*k-k,h*k-k],8*k,outline=GOLD,width=4*k)
    if not cart:
        D.line([(k,h*k*0.86),(w*k-k,h*k*0.86)],fill=GOLD,width=3*k); X,Y=w*k/2,h*k*0.48; s=11*k
        D.polygon([(X,Y-s*1.2),(X+s*.32,Y-s*.32),(X+s,Y),(X+s*.32,Y+s*.32),(X,Y+s*1.2),(X-s*.32,Y+s*.32),(X-s,Y),(X-s*.32,Y-s*.32)],fill=GOLD)
        for q,r2 in ((0.16,0.68),(0.84,0.68)): D.ellipse([w*k*q-3*k,h*k*r2-3*k,w*k*q+3*k,h*k*r2+3*k],fill=GOLD)
    im.save(T+'pch_%s.png'%nm)
    if cart:
        for o in (-w*0.29,0,w*0.29):
            b=c+az*(d+5)+ax*o-ay*(h*0.36); up=ay; t=lambda a,b2,r1,m,o1=0.8:tube('cart',[(*(b+up*a),r1*.9,r1*.9),(*(b+up*(a+1.5)),r1,r1),(*(b+up*(b2-1.5)),r1,r1),(*(b+up*b2),r1*.85,r1*.85)],m,14,6,ref=az,ol=o1)
            P+=t(0,8,8,'gold')+t(8,30,7,'glow')+t(30,40,8,'gold')+t(40,46,3,'goldlit')
            P.append(gemq(b+up*19+az*7.2,az,4,6,'white',0.5))
    return P
def pouches():
    P=[pouch(-0.80,574,68,64,22,'r',0.10),pouch(0.72,570,72,68,20,'l',-0.08,cart=True),pouch(2.25,574,64,62,20,'b',0.10)]
    for ps in P:
        c=np.concatenate([p.v for p in ps]).mean(0)
        for p in ps: p.ctr=c   # 1個を1つの塊として動かす
    return sum(P,[])
TK=(.70,.48,1.26)   # 青緑の布のしわの濃さ
def PT(p):   # 黒いタイツ：ひざの裏とひざ下、足首に少しだけ寄るしわ
    q=Paint(p.grid,'#463a40',(768,1536)); cs=tones('#463a40',(.74,.54,1.22)); B=q.toward((0,-1,0),.66)
    q.crush(B,.66,3,.30,.09,5,cs,11); q.bunch(.86,.99,5,5,cs,13); q.save(T+'tightx.png')
def leg(m):
    pt=[(m*36,4,630,30,40),(m*46,5,560,38,44),(m*53,6,490,37,43),(m*54.5,3,440,33,39),(m*56,-1,390,27.5,34),(m*58,-6,350,25.5,31),(m*63,-8,325,26,30),(m*71,-11,300,29,30),(m*75,-13,268,29.5,29.5),(m*76,-14,230,25,25),(m*77,-14,205,20,20),(m*78,-14,180,19,19)]
    P=tube('leg%d'%m,pt,'tightx',26,44); PT(P[0]); a=np.array(pt); from scipy.interpolate import PchipInterpolator as PI; t_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a[:,:3],axis=0),axis=1))]; o=PI(t_,a)(np.linspace(t_[2],t_[-1],40)); q=np.stack([o[:,0]+m*(o[:,3]+0.9),o[:,1]+5,o[:,2]],1); P+=ribbon('stripe',q,np.tile([m*1.,0,0],(40,1)),6.5,1.4,'gold',0.35); return P
def lsec(m,z):
    t=np.array([(490,53,6,37,43),(440,54.5,3,33,39),(418,55.3,1,30.5,37),(390,56,-1,27.5,34)])[::-1]; return [np.interp(z,t[:,0],t[:,k]) for k in range(1,5)]
def thigh():
    P=[]; th=np.linspace(0,2*np.pi,41)
    for m,z,w,bt in ((1,419,18,0.35),(-1,446,18,0.15)):
        cx,cy,rx,ry=lsec(m,z); p=np.stack([m*cx+np.sin(th)*(rx+1),cy+np.cos(th)*(ry+1),z+2*np.sin(th)*m],1); n=np.stack([np.sin(th),np.cos(th),0*th],1); P+=ribbon('thb',p,n,w,2.4,'strap',0.9,True)
        t=bt*m; c=(m*cx+np.sin(t)*(rx+4),cy+np.cos(t)*(ry+4),z); az=np.array([np.sin(t),np.cos(t),0]); P+=boxframe(c,(az[1],-az[0],0),(0,0,1),az,20,21,3.6,2.6)
    # 右ももの銃ホルスター
    az=np.array([-0.84,0.54,0.05]); ax=U(np.cross([0,0,1.],az)); ay=np.cross(az,ax); c=np.array([-53-31,22,410.]); P+=box(c,ax,ay if ay[2]>0 else -ay,az,30,82,13,'leather','holst',1.0,0.2); P+=box(c+np.array([1,-1,48]),ax,ay if ay[2]>0 else -ay,az,21,34,12,'leather',None,1.0,0.35)
    from PIL import Image as Im, ImageDraw as Dr
    k=6; im=Im.new('RGB',(180,492),LEA); D=Dr.Draw(im); D.rounded_rectangle([5,5,175,487],34,outline=GOLD,width=20); X,Y,s=90,200,38
    D.polygon([(X,Y-s*1.5),(X+s*.3,Y-s*.3),(X+s,Y),(X+s*.3,Y+s*.3),(X,Y+s*1.5),(X-s*.3,Y+s*.3),(X-s,Y),(X-s*.3,Y-s*.3)],fill=GOLD); im.save(T+'holst.png')
    # 左腰の飾り
    P.append(gemq(np.array([92,4,446.]),(1,0.4,0),7,17,'goldlit',5)); P.append(gemq(np.array([91,4,466.]),(1,0.4,0),5,6,'gold',4)); return P
def boots(m):
    P=[]; X=m*79; y0=-14
    sh=tube('shaft%d'%m,[(X-m*1,y0,206,29,31),(X-m*1,y0,200,28.5,30.5),(X,y0,172,25,27),(X,y0,140,21,23),(X,y0,112,19,21),(X,y0,97,23.5,25),(X+m*1,y0,84,19.5,22),(X+m*2,y0+1,60,23,28),(X+m*3,y0+1,36,25,31)],'boot',26,40,wob=lambda u,v:0.02*np.sin(v*60)*np.clip((v-.55)/.1,0,1)*np.clip((.75-v)/.1,0,1)); P+=sh
    q=Paint(sh[0].grid,LEA,(1024,1024)); q.border(5,'t'); 
    for u in (0.19,0.31): q.line([(u,0.10),(u,0.62)],2.2)
    q.line(smooth([(0.17,0.03),(0.19,0.09),(0.25,0.115),(0.31,0.09),(0.33,0.03)]),2.4); q.line([(0.75,0),(0.75,0.8)],1.4,'#2c2226'); q.save(T+'boot.png')
    th=np.linspace(0,2*np.pi,41); n=np.stack([np.sin(th),np.cos(th),0*th],1); p=np.stack([X+np.sin(th)*28.5,y0+np.cos(th)*31,156+0*th],1); P+=ribbon('bstrap',p,n,28,3,'strap',0.9,True)+ribbon('bstt',p+np.array([0,0,13]),n,3.2,4.2,'gold',0.3,True)
    P+=boxframe((X,y0+35,156),(1,0,0),(0,0,1),(0,1,0),23,30,4,3)
    a=m*0.10; R=lambda p:(X+m*4+p[0]*np.cos(a)+(p[1]+20)*np.sin(a),p[1]*np.cos(a)-p[0]*np.sin(a),p[2])
    fw=I([(-46,14),(-40,22),(-20,25.5),(5,26),(30,28.5),(52,30),(68,27),(76,20),(80,11)]); fh=I([(-46,48),(-40,64),(-25,72),(-8,76),(8,72),(25,60),(45,50),(60,45),(72,36),(80,24)])
    def up(u,v):
        y=-46+126*v; t=np.pi*(u-0.5); k=np.sign(np.sin(t))*abs(np.sin(t))**0.8; h=max(np.cos(t),0)**0.62; return R((k*fw(y),y,19+(fh(y)-19)*h))
    s=sheet('foot%d'%m,up,24,34,'foot',out=lambda V:np.stack([V[:,0]*0+X+m*4,V[:,1],V[:,2]*0+14],1)); P+=s
    q=Paint(s[0].grid,LEA,(512,1024)); q.line([(u,0.70+0.05*np.sin(u*np.pi)) for u in np.linspace(0,1,30)],1.6,'#2c2226')
    for c in (0.30,0.70): q.line(smooth([(c-0.07,0.86),(c,0.80),(c+0.07,0.86)]),5,GOLD,'both')
    q.save(T+'foot.png')
    # 足首の帯
    ys=lambda t:14+np.cos(t)*0
    t=np.linspace(-1.75,1.75,24); p=np.array([R((np.sin(k)*28,-2+np.cos(k)*28,60+4*np.cos(k)-9*(1-np.cos(k)))) for k in t]); nn=np.stack([np.sin(t),np.cos(t)*0.7,0.75*np.cos(t)+0.1],1); P+=ribbon('astrap',p,nn,17,3,'strap',0.9)
    for k in (8,-8): P+=ribbon('astt',p+np.array([0,-k*0.4,k*0.8]),nn,2.6,4,'gold',0.0)
    k=0.55*m; c=R((np.sin(k)*31,-2+np.cos(k)*31,60)); az=U(np.array([np.sin(k),np.cos(k)*.7,0.7])); ax=U(np.cross([0,0,1.],az)); P+=boxframe(c,ax,np.cross(az,ax),az,19,20,3.4,2.6)
    # 靴底：前の厚底とかかと
    def prism(ol,z0,z1,mat='sole'):
        V=[R((x,y,z)) for z in (z0,z1) for x,y in ol]; k=len(ol); Fc=[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)]+[tuple(range(k))[::-1],tuple(range(k,2*k))]; V=np.array(V)
        if ((V-V.mean(0))*normals(V,Fc)).sum()<0: Fc=[f[::-1] for f in Fc]
        return Part('sole%d'%m,V,Fc,mat,None,None,1.0)
    o=smooth([(fw(y)+4,y) for y in (-6,5,30,52,68)]+[(18,79),(6,84)],3); P.append(prism(o+[(-x,y) for x,y in o[::-1]],0,22)); o=smooth([(26,-6),(27,-20),(24,-40),(12,-50)],4); P.append(prism(o+[(-x,y) for x,y in o[::-1]],0,40))
    e=smooth([(fw(y)+3,y) for y in (5,30,52,68)]+[(18,78),(6,83)],3); rg=[(x,y) for x,y in e]+[(-x,y) for x,y in e[::-1]]; tr=np.array([R((x,y,22.5)) for x,y in rg]); P+=ribbon('welt',tr,tr-np.array([X,30,22]),3,1.4,'gold',0.0)
    return P
def arm(m):
    P=[]; S=np.array([m*72,-20,768.]); E=np.array([m*124,-28,655.]); Wr=np.array([m*170,-26,565.]); d=U(E-S); e=U(Wr-E); L=np.linalg.norm(E-S)
    k=lambda t:S+d*t
    s=tube('sleeve%d'%m,[(*(k(-20)+np.array([-m*17,4,0])),5,12),(*(k(-15)+np.array([-m*11,3,0])),16,25),(*(k(-3)+np.array([-m*3,0,0])),22,31),(*k(18),23.5,31),(*k(44),25,32),(*k(58),28.5,34),(*k(66),27.5,33),(*k(74),22,29),(*k(100),21,28),(*k(L-2),20,27),(*(E+e*8),19,25)],'sleeve%d'%m,30,40,ref=(0,1,0),wob=lambda u,v:0.03*np.sin(v*34+np.sin(u*6.28)*2)*np.clip((v-.6)/.1,0,1),cap=False); P+=s
    q=Paint(s[0].grid,TEAL,(1024,1024)); cs=tones(TEAL,TK); q.crush(q.toward((0,1,0),.8),.84,4,.36,.20,6.5,cs,14); q.crush(q.toward((-m,.3,-.5),.45),.40,3,.26,.22,6,cs,15); q.gather(.60,1,9,(.08,.16),cs[:2],16,.012); o0=0.0 if m>0 else 0.5; us=[0.0,1.0] if m>0 else [0.5]
    for u in us:
        o=(u,0.36); g=lambda l:[q.loc(o,p) for p in l]; q.line([(u,0.05),(u,0.2)],5); q.line([(u,0.66),(u,1)],5)
        q.poly(g([(0,26),(8,8),(3,2),(-3,2),(-8,8)]),GOLD); q.poly(g([(0,-26),(6,-10),(3,-2),(-3,-2),(-6,-10)]),GOLD)
        for a in (1,-1): q.line(g([(a*x,y) for x,y in smooth([(3,0),(11,5),(17,1),(10,-4)])]),4.5,GOLD); q.line(g([(a*x,y) for x,y in smooth([(0,-30),(16,-22),(30,-16),(24,-6),(17,-4)])]),6.5,GOLD)
    q.line([(u,0.60) for u in np.linspace(0,1,30)],1.0,'#1b3a47'); q.save(T+'sleeve%d.png'%m)
    P+=tube('cuff%d'%m,[(*(E-e*2),23,27),(*(E+e*3),27,31.5),(*(E+e*20),28,32),(*(E+e*34),26,30),(*(E+e*38),20,23)],'cream',26,14,wob=lambda u,v:0.03*np.sin(u*6.28*3+v*4))
    ou=U(np.array([m*1.,0,0])-e*(e[0]*m)); c=E+e*14+ou*29; P+=box(c-ou*1+e*2,np.cross(ou,e),e,ou,13,34,3,'leather',None,0.9); P+=boxframe(c+ou*2.5-e*4,np.cross(ou,e),e,ou,18,24,4,3)
    P+=tube('fore%d'%m,[(*(E+e*20),18,19),(*(E+e*45),16.5,17.5),(*(E+e*80),12,13),(*Wr,9.5,11)],'skin',18,12)
    g=RB.glove(m,Wr,e); k=0.86
    for p in g: p.v=Wr+(p.v-Wr)*k
    h=HAND[m]; f=lambda q:Wr+(q-Wr)*k; HAND[m]=dict(h,fing=[[f(q) for q in r] for r in h['fing']],thumb=[f(q) for q in h['thumb']])
    P+=g; a=h['a']; P.append(gemq(f(Wr+h['e']*24+a*9.5),a,5,10,'gold',1.2)); P.append(gemq(f(Wr+h['e']*24+a*9.5),a,10,4,'gold',1.0)); return P
def build():
    G=[('shirt',shirt()),('jacket',jacket()),('collar',collar()),('harness',harness()),('skirt',skirts()),('belts',belts()),('pouch',pouches()),('thigh',thigh())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boots(m)),('arm%d'%m,arm(m))]
    return [p for g,ps in G for p in grp(ps,g)]
def specs():
    t=lambda n,mul='#9c9cb4':{'tex':T+n+'.png','mul':mul,'th':0.02}; M={n:t(n) for n in ('jk','collar','collarin','sleeve1','sleeve-1','sk_f','sk_b','sk_s1l','sk_s1r','sk_s2l','sk_s2r')}; M['tightx']=t('tightx','#a59aa8')
    M.update({'shirt':t('shirt','#d2bdb8'),'boot':t('boot','#a89098'),'foot':t('foot','#a89098'),'holst':t('holst','#a89098')}); M.update({'pch_'+n:t('pch_'+n,'#a89098') for n in 'rlb'})
    for n,b,s in (('teal',TEAL,'#1d3f4d'),('tealin','#234a59','#183543'),('tealsh','#1f4352','#173441'),('cream',CREAM,'#cdb5ac'),('creamsh','#bfa79f','#a38c87'),('strap',LEA,'#33282d'),('leather','#46383c','#30262a'),('black','#40343a','#2c2328'),('tights',TIGHT,'#30272c'),('sole','#372c31','#261d21'),('gold',GOLD,'#a9672a'),('goldlit','#f7c566','#c98334'),('gold_flat',GOLD,'#a9672a'),('golddark','#7a5428','#553a20'),('glow','#35d3dd','#22a9ba'),('white','#fffaf2','#dcc9c0'),('skin','#fdd6ba','#e0a084')): M[n]={'base':b,'shade':s,'th':0.02}
    return M
