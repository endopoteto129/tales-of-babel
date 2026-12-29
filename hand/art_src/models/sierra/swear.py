# シエラの服。単位と体は sona56/wear.py と同じ（x=本人の左+, y=前+, z=靴底から上+）。設定画 hand/art_src/concept/06_sierra.png
import numpy as np, wear as S, body as RB
from cloth import *; from cloth import path3; from facetex import smooth
T=S.T='/tmp/si_'; HAND=RB.HAND; I=lambda t:interp(t); sect=S.sect; torso=S.torso; jack=S.jack; thx=S.thx; box=S.box; grp=S.grp
CRM='#f6e6d0'; NAVY='#2b2c4c'; TEAL='#1f5c5c'; RED='#a32438'; GOLD='#eaa63e'; LEA='#5b3a2e'
S.TEAL=NAVY; S.LEA=LEA; S.CREAM=CRM; CT=(.88,.76,1.02); NT=(.68,.46,1.3)
def arcs(q,o,d,k=1.,c=GOLD):   # 裾の角の唐草
    for l,w in (([(8,10),(20,14),(26,30),(18,44)],5.),([(14,8),(34,12),(46,26),(40,38)],4.6),([(6,34),(12,50),(6,66)],4.)): q.line([q.loc(o,(d*x*k,y*k)) for x,y in smooth(l)],w*k**.5,c,True)
def vest():
    s=sheet('shirt',lambda u,v:torso(2*np.pi*u+np.pi,806+(612-806)*v,1.5*np.clip((700-(806+(612-806)*v))/60,0,1)),52,36,'shirt',closed=True); q=Paint(s[0].grid,TEAL,(1024,1024)); cs=tones(TEAL,(.70,.48,1.26)); vz=lambda z:(806-z)/194; g=lambda l:[q.loc((.5,vz(z)),(x,0)) for x,z in l]
    for m in (1,-1):
        for l in ([(18,690),(34,702),(54,706)],[(14,640),(20,664),(34,684)],[(40,622),(42,650),(50,676)]): q.fold(g([(m*x,z) for x,z in l]),6,cs,m)
        q.line(g([(m*x,z) for x,z in smooth([(26,770),(34,735),(31,700),(22,665),(20,630)])]),2.6,GOLD)
    q.poly(g([(-9,806),(9,806),(6,786),(0,774),(-6,786)]),'#fddccb'); q.line(g([(0,774),(0,612)]),1.6,'#123c3e')
    for z in (758,738,718,698,678,660): q.poly([q.loc((.5,vz(z)),(5+3*np.cos(a),3*np.sin(a))) for a in np.linspace(0,6.3,10)],GOLD)
    q.save(T+'shirt.png'); return s
EDG=I([(612,30),(650,30),(690,38),(735,46),(765,44),(785,38),(800,30)])
def coatup():
    zt,zb=800,620
    def f(u,v): z=zt+(zb-zt)*v; a=thx(jack if z>672 else torso,z,EDG(z)); th=a+(2*np.pi-2*a)*u; g=4.5; b=np.clip((712-z)/40,0,1); b=b*b*(3-2*b); p=jack(th,max(z,672),g)*(1-b)+torso(th,z,g+3)*b; return np.array([p[0],p[1],z])
    s=sheet('jk_up',f,72,34,'jk','redin',2.0); q=Paint(s[0].grid,CRM,(2048,1024)); cs=tones(CRM,CT)
    for m in (0,1):
        h=lambda l:[(1-u,v) if m else (u,v) for u,v in l]; sd=-1 if m else 1
        for l,w in (([(.21,.34),(.16,.44),(.09,.50)],7),([(.22,.44),(.18,.62),(.12,.76)],6),([(.28,.40),(.33,.50),(.40,.56)],7),([(.27,.98),(.29,.84),(.35,.72)],6),([(.12,.99),(.14,.88),(.20,.78)],6)): q.fold(h(l),w,cs,sd)
        q.line(h(smooth([(.33,.4),(.345,.7),(.36,1)])),2.6)
        for v in (.50,.64,.78): q.poly([q.loc(h([(0,v)])[0],((1 if not m else -1)*11+4*np.cos(a),4*np.sin(a))) for a in np.linspace(0,6.3,10)],GOLD)
    q.border(4.5,'lr'); q.save(T+'jk.png'); return s
def collar():
    P=[]
    def c(u,v):
        th=.50+(2*np.pi-1.0)*u; w=1-v; fr=np.clip((abs(u-.5)*2-.5)/.5,0,1); x0,y0=sect(th,33,24,-36,2.0,-4); zb=np.interp(abs(u-.5)*2,[0,.6,1],[796,792,776]); zt=np.interp(abs(u-.5)*2,[0,.5,.85,1],[834,832,828,822]); fl=w**1.2*(12+24*fr)
        return (x0+np.sin(th)*fl+np.sign(np.sin(th))*fr*w*12,y0+np.cos(th)*.8*fl-fr*w*2,zb+(zt-zb)*w)
    s=sheet('collar',c,48,12,'collar','collarin',2.2); P+=s
    for n,col in (('collar',NAVY),('collarin',RED)): q=Paint(s[0].grid,col,(1024,256)); q.border(5,'lrt'); q.save(T+n+'.png')
    def sc(u,v): w=1-v; th=.16+(2*np.pi-.32)*u; x,y=sect(th,21+2*w+4*v,21+2*w+3*v,-25,2.0,-3); return (x,y,790+27*w)
    s=sheet('stand',sc,36,8,'stand','navyin',1.4); q=Paint(s[0].grid,TEAL,(512,128)); q.border(3.2,'lrt'); q.save(T+'stand.png'); P+=s
    c0=np.array([0,40,776.]); P.append(S.gemq(c0,(0,.95,.3),7,9,'gold',4)); p=path3([(-20,42,770),(-8,48,758),(8,48,758),(20,42,770)],16); P+=ribbon('chain',p,np.tile([0,1.,.2],(16,1)),3,1.6,'gold',.4); return P
def capelet():
    hz=I([(0,706),(.7,704),(1.2,700),(1.6,698),(2.1,712),(2.6,734),(3.1416,726)])
    def f(u,v):
        k=2*u-1; sg=np.sign(k) if k else 1; a0=np.interp(v,[0,.3,1],[.55,.62,.80]); a=np.pi-(np.pi-a0)*abs(k); z=803+(hz(a)-803)*v; e=v**.62; rx=30+108*e; yf=25+45*e; yb=-(32+47*e); x,y=sect(sg*a,rx,yf,yb,2.1); w=1+.022*v*np.sin(a*8); return (x*w,y*w,z)
    s=sheet('capelet',f,81,22,'capelet','redin',2.4); q=Paint(s[0].grid,CRM,(2048,900)); cs=tones(CRM,CT); q.hang((.08,.16,.25,.33,.42,.58,.67,.75,.84,.92),.12,.80,7,cs,3,.05)
    us=np.linspace(0,1,120); bd=lambda k,c:q.poly([(u,1) for u in us]+[(u,1-(k+3*np.sin(u*np.pi*10)**2)/q.LV(u)) for u in us[::-1]],c); bd(21,GOLD); bd(17,NAVY); q.border(4.5,'b'); q.border(5,'lr')
    for u in (.175,.825):   # 袖の緑の十字
        for w,h in ((27,9.),(9.,27)): q.poly([(u+a*w/2/q.LU(.55),.55+b*h/2/q.LV(u)) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))],'#1f7a6c')
    o=(.5,.42); g=lambda l:[q.loc(o,p) for p in l]; q.poly(g([(0,26),(6,10),(2,-2),(0,-26),(-2,-2),(-6,10)]),GOLD)
    for m in (1,-1): q.line(g([(m*x,y) for x,y in smooth([(2,-8),(11,0),(17,10),(12,16)])]),5,GOLD,True)
    q.save(T+'capelet.png'); return s
def CS(t,z,g=0.):   # 腰から下のコートの断面
    v=np.clip((640-z)/500,0,1.05); k=1+(.010+.05*v)*np.sin(abs(t)*6+.8)*min(1,v*2.5); q=lambda l:np.interp(z,[120,300,490,560,600,640],l)+g; x,y=sect(t,q([182,140,107,97,84,64])*k,q([104,82,63,59,57,54])*k,-q([150,108,68,58,52,44])*k,2.05); return x,y
def coat():
    P=[]
    for m,n in ((1,'l'),(-1,'r')):
        hem=lambda u:np.interp(u,[0,.10,.30,.45,.62,.80,.92,1],[176,150,196,172,146,206,190,176])
        def f(u,v,m=m):
            z=638+(hem(u)-638)*v; vv=(638-z)/500; a0=.42+.10*vv; a1=np.pi-.02-.20*np.clip((430-z)/240,0,1)**.9; a=a0+(a1-a0)*u; x,y=CS(a,z,4); return (m*x,y,z)
        s=sheet('coat_'+n,f,58,34,'coat_'+n,'redin',2.6,out=lambda V:np.stack([V[:,0]*0,V[:,1]*0-5,V[:,2]],1)); P+=s
        q=Paint(s[0].grid,CRM,(1536,1536)); cs=tones(CRM,CT); q.hang((.08,.18,.28,.40,.50,.60,.71,.82,.93),0,.80,11,cs,5,.05)
        us=np.linspace(0,1,120); bz=lambda u:np.interp(u,[0,.16,.32,.45,.58,.72,.86,1],[104,62,30,58,96,54,22,16])   # 裾の紺の切り替え
        for k,c in ((5,GOLD),(0,NAVY)): q.poly([(u,1) for u in us]+[(u,1-(bz(u)+k)/q.LV(u)) for u in us[::-1]],c)
        q.border(6,'lrb'); arcs(q,(0,1),1,1.15); arcs(q,(.58,1),1,1.0); arcs(q,(.58,1),-1,1.0)
        q.line(smooth([(.70,0),(.72,.35),(.80,.60),(.985,.72)]),3.4); q.line(smooth([(.30,0),(.31,.4),(.33,.9)]),2.6)
        for v in (.10,.21,.32,.43): q.poly([q.loc((0,v),(16+5*np.cos(a),5*np.sin(a))) for a in np.linspace(0,6.3,10)],GOLD)
        o=(1,.88); q.line([q.loc((1,1),(-x,y)) for x,y in smooth([(4,90),(14,66),(22,40),(14,26)])],5,GOLD,True); q.line([q.loc((1,1),(-x,y)) for x,y in smooth([(4,60),(26,52),(38,34)])],4.5,GOLD,True); q.save(T+'coat_%s.png'%n)
        def l(u,v,m=m):   # 赤い裏布
            z=620+(np.interp(u,[0,.2,.4,.6,.8,1],[214,170,206,160,196,150])-620)*v; a=.66+(np.pi-.60)*u; x,y=CS(a,z,-8-10*v); return (m*x,y,z)
        s=sheet('lin_'+n,l,44,20,'lin','redin',1.4,out=lambda V:np.stack([V[:,0]*0,V[:,1]*0-5,V[:,2]],1)); P+=s
        if m>0: q=Paint(s[0].grid,RED,(700,700)); q.hang((.1,.25,.4,.55,.7,.85),.05,.95,10,tones(RED),9); q.save(T+'lin.png')
    return P
def belts():
    P=[]; th=np.linspace(0,2*np.pi,61); n=np.stack([np.sin(th),np.cos(th),0*th+.15],1)
    def rg(zf,wd,g,nm='belt'):
        p=np.array([(*CS(t,min(zf(t),640),g),zf(t)) for t in th]); 
        for i,t in enumerate(th): p[i,:2]=sect(t,60+g+(640-min(zf(t),640))*.2,54+g+(640-min(zf(t),640))*.1,-43-g-(640-min(zf(t),640))*.2)
        return p,ribbon(nm,p,n,wd,3.2,'strap',.9,True)
    p,o=rg(lambda t:645,20,10); P+=o; P+=boxframe((0,p[0][1]+4,645),(1,0,0),(0,0,1),(0,1,.1),33,28,4.5,3.4)
    zf=lambda t:614-9*np.cos(t)+16*np.sin(t); p,o=rg(zf,13,11,'belt2'); P+=o; P+=boxframe((-24,p[57][1]+4,zf(-.4)),(1,0,0),(0,0,1),(0,1,.1),20,20,3.4,3)
    a=.42; x,y=sect(a,78,72,-60); c=np.array([x,y+2,588.]); az=U(np.array([np.sin(a),np.cos(a),0])); P+=S.disc(c,az,11,'gold',1.,24,4) if hasattr(S,'disc') else [S.gemq(c,az,11,11,'gold',4)]; P.append(S.gemq(c+az*3,az,7,7,'white',2)); P.append(S.gemq(c-np.array([0,0,22]),az,5,12,'goldlit',3)); return P
def satchel():
    ps=S.pouch(-1.22,500,78,70,30,'r',.06,-12); P=[]
    c=np.concatenate([p.v for p in ps]).mean(0)
    from PIL import Image as Im, ImageDraw as Dr
    k=6; w,h=78,70; im=Im.new('RGB',(w*k,h*k),LEA); D=Dr.Draw(im); D.rectangle([0,0,w*k,h*k*.62],fill='#6b4636'); D.line([(0,h*k*.62),(w*k,h*k*.62)],fill='#38221c',width=10); D.rounded_rectangle([k,k,w*k-k,h*k-k],8*k,outline=GOLD,width=3*k); X,Y=w*k/2,h*k*.44; r=17*k
    D.polygon([(X,Y-r*1.15),(X+r,Y),(X,Y+r*1.15),(X-r,Y)],fill=GOLD); D.polygon([(X,Y-r*.9),(X+r*.78,Y),(X,Y+r*.9),(X-r*.78,Y)],fill=CRM); D.rectangle([X-2.6*k,Y-8*k,X+2.6*k,Y+8*k],fill='#1f7a6c'); D.rectangle([X-8*k,Y-2.6*k,X+8*k,Y+2.6*k],fill='#1f7a6c')
    for q in (.2,.8): D.rectangle([w*k*q-3*k,h*k*.5,w*k*q+3*k,h*k*.76],fill='#38221c'); D.rectangle([w*k*q-4*k,h*k*.58,w*k*q+4*k,h*k*.68],outline=GOLD,width=8)
    im.save(T+'pch_r.png'); P+=ps
    for p in P: p.ctr=c
    # 左肩から右腰へ渡る革帯（前と背中）
    fr=np.array([(44,0,806),(38,42,778),(14,74,734),(-22,70,690),(-56,54,650),(-84,40,590),(-100,38,540)],float); bk=np.array([(44,0,806),(38,-48,784),(10,-66,735),(-26,-62,690),(-58,-46,648),(-92,-10,590),(-112,16,540)],float)
    for l,s_ in ((fr,1),(bk,-1)):
        p=path3(l,34); n=np.array([U(np.array([q[0]*.5,s_*50.,50 if i<4 else 5.])) for i,q in enumerate(p)]); P+=ribbon('sling',p,n,9,2.6,'strap',.8)
    return P
def leg(m):
    pt=[(m*36,4,630,31,41),(m*46,5,560,39,45),(m*53,6,490,37.5,43.5),(m*54.5,3,440,33.5,39.5),(m*56,-1,390,28.5,35),(m*58,-6,350,26.5,32),(m*63,-8,325,27,31),(m*71,-11,300,29.5,30.5),(m*75,-13,262,29.5,29.5),(m*76,-14,230,25,25),(m*78,-14,190,19,19)]
    P=tube('leg%d'%m,pt,'pants',26,44); q=Paint(P[0].grid,TEAL,(768,1400)); cs=tones(TEAL,(.70,.48,1.26)); q.crush(q.toward((0,1,0),.15),.12,4,.28,.12,7,cs,31); q.crush(q.toward((0,-1,0),.66),.66,4,.30,.10,6,cs,11); q.crush(q.toward((0,1,0),.62),.62,3,.26,.08,5,cs,12); q.save(T+'pants.png')
    from scipy.interpolate import PchipInterpolator as PI
    a=np.array(pt); t_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a[:,:3],axis=0),axis=1))]; o=PI(t_,a)(np.linspace(t_[1],t_[-2],40)); r=np.stack([o[:,0]+m*(o[:,3]+.9),o[:,1]+5,o[:,2]],1); P+=ribbon('stripe',r,np.tile([m*1.,0,0],(40,1)),6,1.4,'gold',.35)
    if m>0:
        th=np.linspace(0,2*np.pi,41); cx,cy,rx,ry=S.lsec(1,440); p=np.stack([cx+np.sin(th)*(rx+2),cy+np.cos(th)*(ry+2),440+2*np.sin(th)],1); P+=ribbon('thb',p,np.stack([np.sin(th),np.cos(th),0*th],1),16,2.8,'strap',.9,True); P+=boxframe((cx+6,cy+ry+5,440),(1,0,0),(0,0,1),(.1,1,0),20,21,3.4,2.6)
    return P
def boots(m):
    P=[p for p in S.boots(m)]; X=m*77
    s=tube('shaftu%d'%m,[(X,-13,282,33,34),(X,-13,278,35,36),(X,-13,262,33.5,35),(X,-13,243,31,33),(X,-13,238,27,29),(X,-13,200,27.5,29.5)],'boottop',26,14); q=Paint(s[0].grid,LEA,(800,320)); q.poly([(0,.52),(1,.52),(1,.60),(0,.60)],GOLD); q.poly([(0,0),(1,0),(1,.07),(0,.07)],GOLD); q.save(T+'boottop.png'); return P+s
def arm(m):
    P=[]; Sh=np.array([m*72,-20,768.]); E=np.array([m*124,-28,655.]); Wr=np.array([m*170,-26,565.]); d=U(E-Sh); e=U(Wr-E); L=np.linalg.norm(E-Sh); k=lambda t:Sh+d*t; h=lambda t:E+e*t
    s=tube('sleeve%d'%m,[(*(k(-20)+np.array([-m*17,4,0])),5,12),(*(k(-15)+np.array([-m*11,3,0])),16,25),(*(k(-3)+np.array([-m*3,0,0])),22,31),(*k(18),24,31),(*k(50),24,29),(*k(90),23.5,28),(*k(L-2),24,29),(*h(10),23.5,28),(*h(26),22,26),(*h(32),19,22)],'sleeve%d'%m,30,40,wob=lambda u,v:.03*np.sin(v*34+np.sin(u*6.28)*2)*np.clip((v-.5)/.1,0,1),cap=False); q=Paint(s[0].grid,CRM,(900,900)); cs=tones(CRM,CT); q.crush(q.toward((0,1,0),.8),.78,5,.34,.20,7,cs,14); q.crush(q.toward((-m,.3,-.5),.45),.45,3,.26,.2,6,cs,15); q.save(T+'sleeve%d.png'%m); P+=s
    s=tube('cuff%d'%m,[(*h(12),24,28),(*h(15),29,34),(*h(34),29.5,34),(*h(54),32,37),(*h(57),30,35),(*h(54),22,26)],'cuffn',26,18,cap=False); q=Paint(s[0].grid,NAVY,(900,360)); us=np.linspace(0,1,30); q.line([(u,.13) for u in us],4); q.line([(u,.70) for u in us],5); u=q.toward((m*1.,.5,0),.4); q.line([q.loc((u,.45),p) for p in smooth([(-14,-8),(-4,8),(6,-4),(16,9)])],4,GOLD,'both'); q.save(T+'cuffn.png'); P+=s
    P+=tube('fore%d'%m,[(*h(24),17,18),(*h(45),16,17),(*h(80),12,13),(*Wr,9.5,11)],'skin',18,12); P+=tube('cuffg%d'%m,[(*h(74),13.5,15),(*h(78),15.5,17),(*h(88),14,15.5),(*h(100),11.5,13)],'glove',18,8); ax=U(np.cross(e,[0,1,0])); by=np.array([0,1.,0]); th=np.linspace(0,2*np.pi,25); p=h(90)+np.outer(np.cos(th)*13.5,ax)+np.outer(np.sin(th)*15,by); P+=ribbon('cuffs',p,p-h(90),5,2,'strap',.6,True)
    g=RB.glove(m,Wr,e); K=.86
    for p in g: p.v=Wr+(p.v-Wr)*K; p.mat='glove'
    H=HAND[m]; f=lambda q:Wr+(q-Wr)*K; HAND[m]=dict(H,fing=[[f(q) for q in r] for r in H['fing']],thumb=[f(q) for q in H['thumb']]); return P+g
def build():
    G=[('shirt',vest()),('jacket',coatup()),('collar',collar()),('capelet',capelet()),('coat',coat()),('belts',belts()),('satchel',satchel())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boots(m)),('arm%d'%m,arm(m))]
    return [p for g,ps in G for p in grp(ps,g)]
def specs():
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.02}; M={n:t(n,'#cdb3b0') for n in ('jk','capelet','coat_l','coat_r','sleeve1','sleeve-1')}; M.update({n:t(n,'#8f8cb0') for n in ('collar','cuffn','shirt','pants','stand')}); M['collarin']=t('collarin','#a07090'); M['lin']=t('lin','#a07090'); M.update({n:t(n,'#a89098') for n in ('boot','foot','boottop','pch_r')})
    for n,b,s in (('navy',NAVY,'#1b1736'),('navyin','#212240','#16152c'),('redin','#8c1d33','#5c132a'),('cream',CRM,'#cdb0a8'),('creamsh','#cdb5a4','#a38c87'),('strap',LEA,'#3b2523'),('leather','#4f3228','#33201d'),('black','#40343a','#2c2328'),('glove','#4e342d','#32211f'),('sole','#3a2621','#271a18'),('gold',GOLD,'#a9672a'),('goldlit','#f7c566','#c98334'),('gold_flat',GOLD,'#a9672a'),('golddark','#7a5428','#553a20'),('glow','#35d3dd','#22a9ba'),('white','#fffaf2','#dcc9c0'),('skin','#fdd6ba','#e0a084')): M[n]={'base':b,'shade':s,'th':.02}
    return M
