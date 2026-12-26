# ジョンの服。単位は設定画01の画素：正面 x=px-320、左側面 y=680-px、z=893-py
import numpy as np, body as RB, wear as SW
from cloth import *; from cloth import path3; from facetex import smooth; from scipy.interpolate import CubicSpline
T='/tmp/jo_'; NAVY_='#2d2752'; BR='#66392f'; GOLD='#eaa63e'; ORG='#c4672c'; RED_='#c4243c'; MET='#8d8398'; CRM='#ecdccb'; HAND=RB.HAND; box=SW.box; sect=SW.sect; gemq=SW.gemq
I=lambda t:interp(t)
W=I([(480,72),(540,69),(560,67),(583,62),(620,66),(660,72),(700,78),(722,76),(738,58),(750,40),(768,29)]); F=I([(480,54),(540,55),(583,52),(620,55),(660,60),(690,57),(715,45),(740,32),(768,24)]); B=I([(480,-58),(540,-52),(583,-48),(620,-56),(660,-68),(700,-70),(725,-62),(745,-48),(768,-34)])
def torso(th,z,g=0): x,y=sect(th,W(z)+g,F(z)+g,B(z)-g); return np.array([x,y,z],float)
def at(x,z,g): th=SW.thx(lambda q,k:torso(q,k,g),z,abs(x)); p=torso(th*np.sign(x) if x else 0,z,g); return p
def nr(p,z): a=np.arctan2(p[0]/W(z),p[1]/F(z)); return U(np.array([np.sin(a)/W(z)*60,np.cos(a)/F(z)*60,.0]))
def shirt():
    s=sheet('shirt',lambda u,v:torso(2*np.pi*u+np.pi,770+(478-770)*v),52,40,'shirt',closed=True); q=Paint(s[0].grid,NAVY_,(1024,1024)); vz=lambda z:(770-z)/292; g=lambda l:[q.loc((.5,vz(z)),(x,0)) for x,z in l]
    cs=tones(NAVY_,NK)
    for m in (1,-1):
        for l in ([(20,600),(26,625),(34,655)],[(8,575),(16,600),(22,630)],[(24,690),(34,672),(46,662)],[(20,660),(30,645),(44,640)]): q.fold(g([(m*x,z) for x,z in l]),6,cs,m)
    q.poly(g([(-26,770),(26,770),(27,745),(15,724),(2,708),(-13,726),(-27,745)]),'#fcc795'); q.poly(g([(-26,770),(26,770),(14,752),(0,745),(-14,752)]),'#d6905e'); q.line(g([(-20,742),(-9,737),(-4,730)]),1.2,'#a8603f'); q.line(g([(20,742),(10,737),(5,730)]),1.2,'#a8603f')
    for m in (1,-1): q.line(g([(m*29,748),(m*17,725),(2,706)]),2.2,'#1a1534')
    q.line(g([(2,706),(0,640),(0,560)]),1.4,'#1a1534')
    for z in (686,): q.poly(g([(3+2.4*np.cos(a),z+2.4*np.sin(a)) for a in np.linspace(0,6.3,9)]),MET)
    q.save(T+'shirt.png'); return s
EDG=I([(570,25),(610,24),(650,22),(690,24),(712,29),(735,38),(754,36)])
def metal(q,w=5.5,c=CRM): q.border(w,'lrtb',c)
def star(q,o,k,c=CRM):
    g=lambda l:[q.loc(o,(x*k,y*k)) for x,y in l]; q.poly(g([(0,14),(2.2,3),(12,0),(2.2,-3),(0,-16),(-2.2,-3),(-12,0),(-2.2,3)]),c)
def buckle(c,n,w,h): n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); return boxframe(np.array(c,float),a,(0,0,1),n,w,h,min(w,h)*.2,3.2) and [setattr(p,'mat','metlit' if p.mat=='gold' else p.mat) or p for p in boxframe(np.array(c,float),a,(0,0,1),n,w,h,min(w,h)*.2,3.2)]
def vest():
    P=[]; zt,zb=754,574; gv=5.5
    def f(u,v): z=zt+(zb-zt)*v; a=SW.thx(lambda q,k:torso(q,k,gv),z,EDG(z)); return torso(a+(2*np.pi-2*a)*u,z,gv)
    s=sheet('vest',f,72,30,'vest','navyin',2.2); P+=s; q=Paint(s[0].grid,BR,(2048,1024)); vz=lambda z:(zt-z)/(zt-zb); cs=tones(BR,(.70,.50,1.22))
    for m in (0,1):   # 革の胴着：わきと腰だけ
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]; sd=-1 if m else 1
        for l,w in (([(.23,.34),(.18,.44),(.13,.48)],6),([(.24,.42),(.21,.58),(.17,.66)],6),([(.27,.36),(.32,.48),(.37,.54)],6),([(.26,1),(.27,.88),(.31,.76)],6),([(.38,1),(.385,.88),(.42,.78)],6)): q.fold(f(l),w,cs,sd)
    for m in (0,1):
        d=1 if m==0 else -1; g=lambda l:[q.loc((m,vz(z)),(d*(x-23),0)) for x,z in l]
        q.line(g([(48,672),(37,652),(56,640),(56,574)]),4.2); q.line(g([(56,640),(66,652)]),4.2); q.line(g([(45,684),(53,676),(61,684)]),3.4); q.line(g([(47,712),(37,690),(41,672)]),2.4,'#3a1f1c')
        q.line(g([(66,700),(72,670),(84,650),(96,640)]),4.4)
    o=(.5,vz(690)); g=lambda l:[q.loc(o,(x,y)) for x,y in l]; q.poly(g([(0,54),(5,34),(20,30),(5,24),(4,4),(0,-36),(-4,4),(-5,24),(-20,30),(-5,34)]),GOLD); q.poly(g([(3,31),(8,29),(3,27)]),BR); q.poly(g([(-3,31),(-8,29),(-3,27)]),BR)
    for m in (1,-1):
        q.line(g([(m*x,y) for x,y in smooth([(3,-10),(10,8),(22,15),(40,16)])]),6,GOLD,True); q.line(g([(m*x,y) for x,y in smooth([(54,24),(47,0),(50,-20),(64,-42)])]),4.4); q.line(g([(m*x,y) for x,y in smooth([(46,-36),(32,-60),(24,-86)])]),3.8); q.line(g([(m*x,y) for x,y in smooth([(58,-44),(48,-64),(42,-86)])]),2.4,ORG)
    q.border(5.5,'lr'); q.border(4,'b'); q.save(T+'vest.png')
    # 大きく立てた襟
    def c(u,v):
        k=abs(2*u-1); sg=np.sign(2*u-1) if u!=.5 else 1; th=np.pi-(np.pi-.42)*k; w=1-v; bx,by=sect(sg*th,42,30,-46,2.0,-4); ex=np.interp(k,[0,.5,.8,1],[1.10,1.16,1.34,1.62]); e=w**1.1; r=1+(ex-1)*e; x=bx*r*(-1)*-1; y=by*(1+(ex-1)*e*(.75 if by>0 else .3)); z=np.interp(k,[0,.6,.85,1],[738,736,722,706])*v+np.interp(k,[0,.5,.8,1],[776,774,768,758])*w
        if k>.8: x=np.interp(k,[.8,1],[x,sg*(27+34*e)])
        if k>.8: y=np.interp(k,[.8,1],[y,np.interp(w,[0,1],[50,30])])
        return (x,y,z)
    s=sheet('collar',c,48,12,'collar','collarin',2.2); P+=s
    for n,b in (('collar',BR),('collarin',NAVY_)): q=Paint(s[0].grid,b,(2048,512)); q.border(6,'lrt'); q.save(T+n+'.png')
    # 胴の革帯と金具
    for z in (627,597):
        a0=SW.thx(lambda q,k:torso(q,k,8),z,34); th=np.linspace(a0,2*np.pi-a0,50); p=np.array([torso(t,z,8) for t in th]); n=np.array([nr(k,z) for k in p]); P+=ribbon('vb',p,n,13,2.4,'strap',.8)
        for m in (1,-1): e=at(m*37,z,10); P+=buckle(e,nr(e,z),24,17); 
    ln=[(-58,712),(-42,700),(-20,682),(0,666),(16,653),(27,644)]; p=path3(np.array([at(x,z,9) for x,z in ln]),24); n=np.array([nr(k,k[2]) for k in p]); P+=ribbon('sash',p,n,14,2.6,'strap',.9); e=at(5,662,11); az=nr(e,662); t=U(p[17]-p[14]); P+=met(boxframe(e,t,np.cross(az,t),az,18,19,3.6,3)); return P
def met(P):
    for p in P: p.mat='metlit' if p.mat.startswith('gold') else p.mat
    return P
def pauldron(m):
    X=I([(0,62),(.25,84),(.5,110),(.75,134),(1,150)]); Zp=I([(0,745),(.25,749),(.5,741),(.75,720),(1,684)])
    def f(u,v): k=2*u-1; e=.72+.28*v; return (m*(X(v)-13*k*k*(.4+v)),-16+k*57*e,Zp(v)+3-20*abs(k)**2.2*(.7+.4*v)+4*np.cos(k*4.5)*v)
    s=sheet('pauld%d'%m,f,26,16,'plate%d'%m,'strapd',4.0,out=lambda V:np.tile([m*88,-20,690.],(len(V),1)),ol=1.3); q=Paint(s[0].grid,MET,(1024,768)); q.border(9,'lrb',CRM); q.border(12,'t',CRM); star(q,(.5,.56),1.9); q.save(T+'plate%d.png'%m); P=s
    for y,v in ((.06,.16),(.94,.16)): c=np.array(f(y,v)); P.append(gemq(c+U(c-np.array([m*88,-20,690.]))*1.5,c-np.array([m*88,-20,690.]),4,4,'metlit',2.5))
    e=at(m*50,706,9); P+=box(e,(1,0,-.5*m),(.5*m,0,1),nr(e,706),24,13,4,'metlit'); return P
def SK(t,z,g):
    k=np.clip((545-z)/100,0,1); return sect(t,W(max(z,480))+g+16*k,F(max(z,480))+g+8*k,B(max(z,480))-g-8*k)
def belts():
    P=[]; th=np.linspace(0,2*np.pi,61); p=np.array([torso(t,552,6) for t in th]); n=np.array([nr(k,552) for k in p]); P+=ribbon('belt',p,n,31,3.4,'strap',1.0,True)
    for k in (13.6,-13.6): P+=ribbon('beltt',p+np.array([0,0,k]),n,2.6,4.2,'orange',0,True)
    e=at(5,552,9); P+=met(boxframe(e,(1,0,0),(0,0,1),(0,1,0),38,35,6,4)); P+=box(e-np.array([14,0,0]),(1,0,0),(0,0,1),(0,1,0),16,3.4,3.5,'metlit')
    zz=lambda t:524+17*np.sin(t); p=np.array([(*SK(t,zz(t),11),zz(t)) for t in th]); n=np.stack([np.sin(th),np.cos(th),0*th],1); P+=ribbon('belt2',p,n,18,3,'strap',.9,True)
    c=np.array([-28,*SK(-.45,520,16)[1:],0]); y=SK(-.42,520,16)[1]; P+=box((-28,y-3,543),(1,0,0),(0,0,1),(0,1,0),11,34,4,'orange'); P+=box((-28,y-1,525),(1,0,0),(0,0,1),(0,1,0),9,14,4,'metlit'); a=np.linspace(0,2*np.pi,25); q=np.stack([-28+np.sin(a)*12,y+3+0*a,509+np.cos(a)*12],1); P+=tube('ring',[(*k,2.6,2.6) for k in q],'metlit',8,25,ref=(0,1,0),cap=False); return P
def pan(E):
    C_=[path3(np.array(e,float),40) for e in E]
    def f(u,v): i=v*39; k=int(min(i,38)); t=i-k; return CubicSpline([0,.5,1],np.array([c[k]*(1-t)+c[k+1]*t for c in C_]))(u)
    return f
def skirt():
    P=[]
    def fl(a0,a1,z1a,z1b,nm,g=8,w=22):
        def f(u,v): t=a0+(a1-a0)*u; z=530+(z1a+(z1b-z1a)*u-530)*v; x,y=SK(t,z,g+7*v); return (x,y,z)
        s=sheet(nm,f,w,16,nm,'strapd',2.8); q=Paint(s[0].grid,BR,(768,512)); q.hang((.22,.4,.6,.78),0,.8,7,tones(BR,(.70,.50,1.22)),4); q.border(8,'lrb'); 
        for u in (.12,.88): q.poly([q.loc((u,.88),(3*np.cos(a),3*np.sin(a))) for a in np.linspace(0,6.3,9)],CRM)
        q.save(T+nm+'.png'); return s
    P+=fl(.62,2.75,448,430,'flapl'); P+=fl(-.86,-.36,424,414,'flapr',7,8)
    wv=lambda f,am,k:(lambda u,v:(lambda p:p+U(np.array([p[0],p[1],0])+1e-6)*am*v*np.sin(u*np.pi*k+.8))(f(u,v)))
    b=wv(pan([[(-66,48,520),(-98,44,400),(-128,34,300),(-150,22,192)],[(-88,-8,520),(-126,-16,400),(-156,-26,320),(-170,-34,236)],[(-34,-70,520),(-56,-86,420),(-60,-94,360),(-42,-92,312)]]),7,6); s=sheet('red_b',b,40,28,'red_b','redd',2.2); q=Paint(s[0].grid,RED_,(1024,1024)); q.hang((.14,.3,.44,.6,.75,.88),0,.96,10,tones(RED_,(.76,.55,1.16)),5,.05); q.border(5.5,'lb'); q.save(T+'red_b.png'); P+=s
    a=wv(pan([[(-28,66,520),(-46,68,440),(-62,66,380),(-74,64,326)],[(-60,60,520),(-86,62,420),(-108,58,340),(-124,54,288)],[(-86,22,520),(-114,30,420),(-138,32,340),(-148,32,268)]]),4,4); s=sheet('red_a',a,30,26,'red_a','redd',2.2); q=Paint(s[0].grid,RED_,(1024,1024)); q.hang((.16,.32,.5,.68,.84),0,.92,9,tones(RED_,(.76,.55,1.16)),6,.05); q.border(9,'b'); q.border(4.5,'l'); q.fleur(q.loc((.42,1),(0,42)),2.0); q.line([q.loc((.42,1),p) for p in smooth([(-44,8),(-24,26),(0,34),(26,26),(48,8)])],4.5); q.save(T+'red_a.png'); P+=s; return P
def pouch(c,n,w,h,d,mt='strap'):
    n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); c=np.array(c,float); P=box(c,a,b,n,w,h,d,'strap'); P+=box(c+n*(d-1)+b*h*.22,a,b,n,w+3,h*.60,2.6,'orange'); P+=box(c+n*2+b*h*.24,a,b,n,w-2,h*.52,d+3,'strap',None,.0); P+=box(c+n*(d+5)-b*h*.08,a,b,n,8,15,3,'metlit')
    for p in P: p.ctr=c
    return P
NK=(.62,.40,1.36)   # 紺の布のしわの濃さ
def leg(m):
    pt=[(m*33,0,505,38,52),(m*38,-2,470,42,54),(m*46,-3,420,42,52),(m*54,-5,370,41,50),(m*63,-9,320,42,51),(m*71,-13,280,46,54),(m*75,-15,250,49,54),(m*76,-16,228,44,49),(m*77,-17,210,37,41),(m*78,-18,196,32,36),(m*78,-18,185,28,31)]
    s=tube('leg%d'%m,pt,'pants%d'%m,34,54,wob=lambda u,v:(.05*np.sin(v*34+np.sin(u*6.28)*2.2)+.03*np.sin(u*6.28*3+v*20))*np.clip((v-.42)/.2,0,1)*np.clip((1-v)/.08,0,1)+.018*np.sin(v*22+u*12)*np.clip((v-.12)/.2,0,1)); q=Paint(s[0].grid,NAVY_,(1024,1024))
    cs=tones(NAVY_,NK); FR=q.toward((0,1,0),.45); BK=q.toward((0,-1,0),.5)
    q.crush(FR,.06,4,.30,.16,10,cs,21); q.crush(BK,.52,4,.38,.16,10,cs,22); q.crush(FR,.62,3,.26,.10,9,cs,23); q.bunch(.66,.95,10,10,cs,24)
    q.save(T+'pants%d.png'%m); P=s
    X=m*(47 if m<0 else 47); th=np.linspace(0,2*np.pi,41); z=392; p=np.stack([m*50+np.sin(th)*45,-4+np.cos(th)*54,z-6*np.sin(th)*m],1); P+=ribbon('thb',p,np.stack([np.sin(th),np.cos(th),0*th],1),18,3,'strap',.9,True)
    if m>0: P+=pouch((94,-6,368),(1,.12,0),40,46,14); P+=met(boxframe((82,40,392),U(np.array([.62,-.78,0])),(0,0,1),U(np.array([.78,.62,0])),22,24,4,3))
    return P
def boots(m):
    P=[]; X=m*80; s=tube('shaft%d'%m,[(X-m*2,-18,206,37,41),(X-m*2,-18,200,36,40),(X-m*1,-18,160,32,35),(X,-19,125,29,32),(X+m*1,-19,100,26,28.5),(X+m*2,-18,84,27,29),(X+m*2,-17,66,27,31),(X+m*3,-15,40,27,34)],'boot',28,34,wob=lambda u,v:.035*np.sin(v*44)*np.clip((v-.55)/.1,0,1)*np.clip((.9-v)/.1,0,1)); P+=s; q=Paint(s[0].grid,NAVY_,(1024,1024)); q.border(6,'t')
    for u in (.12,.38,.62,.88): q.line([(u,0),(u,.75)],2.6 if u in(.12,.38) else 2.0,GOLD if u in(.12,.38) else ORG)
    q.save(T+'boot.png'); a=m*.27; R=lambda p:(X+m*3+p[0]*np.cos(a)+(p[1]+16)*np.sin(a),-16+(p[1]+16)*np.cos(a)-p[0]*np.sin(a),p[2])
    fw=I([(-54,10),(-49,20),(-40,26),(-16,29),(12,31),(38,35),(62,35),(80,29),(90,18),(95,8)]); ft=I([(-54,52),(-48,68),(-30,76),(-8,78),(10,68),(30,56),(50,48),(70,43),(84,37),(95,26)])
    def up(u,v): y=-54+149*v; t=np.pi*(u-.5); k=np.sign(np.sin(t))*abs(np.sin(t))**.82; h=max(np.cos(t),0)**.55; return R((k*fw(y),y,18+(ft(y)-18)*h))
    s=sheet('foot%d'%m,up,26,34,'foot',out=lambda V:np.stack([V[:,0]*0+X+m*8,V[:,1],V[:,2]*0+20],1)); P+=s; q=Paint(s[0].grid,NAVY_,(512,1024)); q.poly([(0,.99),(0,.80)]+smooth([(0,.80),(.25,.845),(.5,.86),(.75,.845),(1,.80)])+[(1,.99)],GOLD); q.poly([(0,1),(0,.86)]+smooth([(0,.86),(.25,.90),(.5,.915),(.75,.90),(1,.86)])+[(1,1)],NAVY_); q.line(smooth([(.12,.62),(.32,.70),(.30,.60),(.42,.76)]),6,GOLD,True); q.line(smooth([(.88,.62),(.68,.70),(.70,.60),(.58,.76)]),6,GOLD,True); q.line([(u,.05) for u in np.linspace(0,1,20)],5); q.save(T+'foot.png')
    ys=[-58,-52,-44,-20,8,36,62,82,94,101]; ring=smooth([(fw(np.clip(y,-54,95))+4 if -58<y<101 else 9,y) for y in ys],3); ring=ring+[(-w,y) for w,y in ring[::-1]]; V=[];n=len(ring)
    for z in (0,20): V+=[R((x,y,z if not(z==0 and -6<y<16) else 7)) for x,y in ring]
    Fc=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))]; V=np.array(V); c=V.mean(0); Fc=Fc if ((V-c)*normals(V,Fc)).sum()>0 else [f[::-1] for f in Fc]; P.append(Part('sole%d'%m,V,Fc,'sole',None,None,1.0))
    tr=np.array([R((x,y,20.2)) for x,y in ring+ring[:1]]); P+=ribbon('welt',tr,tr-np.array([X,16,20]),3.4,1.6,'orange',0,True)
    for i in range(0,n,2):   # 底の溝
        x,y=ring[i]; o=np.array(R((x,y,6.5))); d=U(o-np.array([*R((0,y*.8,0))[:2],6.5])); P+=box(o-d*1.5,(-d[1],d[0],0),(0,0,1),d,3.6,12,2.2,'soled',None,0)
    th=np.linspace(0,2*np.pi,41); nn=np.stack([np.sin(th),np.cos(th),0*th],1)
    def st(z,tl,rx,ry,y0,w,trim=True):
        p=np.stack([X+np.sin(th)*rx,y0+np.cos(th)*ry,z+tl*np.cos(th)],1); o=ribbon('bstrap',p,nn,w,3,'strap',.9,True)
        if trim: o+=ribbon('bstrapt',p+np.array([0,0,w/2-1.5]),nn,2.8,3.8,'orange',0,True)
        return o
    P+=st(182,0,36.5,39.5,-18,23)+st(126,1,31.5,34.5,-19,26)+st(68,-11,30.5,35,-14,22); t=m*.5; az=np.array([np.sin(t),np.cos(t),0]); P+=met(boxframe((X+np.sin(t)*34,-19+np.cos(t)*37,127),(az[1],-az[0],0),(0,0,1),az,31,33,5.5,4))
    def pl(cx,cy,cz,pts,k,nm,tilt,st_=1.0,bw=4.5):   # 反った金属板
        def f(u,v): x0,x1=pts(v); x=x0+(x1-x0)*u; h=v; return (cx+x,cy-k*x*x-tilt[0]*v,cz+tilt[1]*(.5-v)*2)
        s=sheet(nm,f,14,16,nm,'strapd',3.2,out=lambda V:V*np.array([1,0,1])+np.array([0,cy-60,0]),ol=1.2); q=Paint(s[0].grid,MET,(512,512)); q.border(bw,'lrtb',CRM); star(q,(.5,.45),st_); q.save(T+nm+'.png'); return s
    P+=pl(X-m*2,36,195,lambda v:(-np.interp(v,[0,.42,.55,1],[2,33,30,2]),np.interp(v,[0,.42,.55,1],[2,33,30,2])),.012,'knee',(12,30),1.1)
    cc=np.array(R((0,28,66))); s=pl(cc[0],cc[1],cc[2],lambda v:(-np.interp(v,[0,.5,1],[17,14,19]),np.interp(v,[0,.5,1],[17,14,19])),.018,'instep',(-20,11),.7,4); P+=s; return P
def arm(m):
    S=np.array([m*88,-8,706.]); E=np.array([m*143,-12,603.]); Wr=np.array([m*203,-14,492.]); d=U(E-S); e=U(Wr-E); k=lambda t:E+e*t; P=[]
    s=tube('sleeveu%d'%m,[(*(S-d*22+np.array([-m*14,0,-6])),8,14),(*(S-d*6+np.array([0,0,-4])),23,31),(*(S+d*20),31,39),(*(S+d*60),33,39),(*(S+d*90),32,36),(*(S+d*104),33,37)],'sleeve%d'%m,28,26,wob=lambda u,v:.03*np.sin(v*26+np.sin(u*6.28)*2)*np.clip((v-.4)/.2,0,1),cap=False); q=Paint(s[0].grid,NAVY_,(768,768)); cs=tones(NAVY_,NK); q.crush(q.toward((-m,.3,-.5),.5),.40,4,.32,.34,9,cs,25+m); q.crush(q.toward((0,1,0),.9),.86,3,.34,.16,8,cs,28+m); u0=0 if m>0 else .5
    for uu in {u0,u0+1 if m>0 else .5}: q.poly([q.loc((uu,.72),p) for p in ((-16,16),(0,8),(12,22),(6,-8),(-6,-30),(-8,-6))],GOLD)
    q.save(T+'sleeve%d.png'%m); P+=s; s=tube('sleevec%d'%m,[(*(E-e*22),32,36),(*(E-e*18),37,41),(*(E-e*6),38,42),(*(E-e*2),35.5,39),(*(E+e*2),38,41.5),(*(E+e*12),37,40),(*(E+e*16),32,34)],'scuff',28,18); P+=s; q=Paint(s[0].grid,NAVY_,(768,384)); q.line([(u,.12) for u in np.linspace(0,1,30)],4.5); q.line([(u,.55) for u in np.linspace(0,1,30)],2.5); q.save(T+'scuff.png')
    P+=tube('fore%d'%m,[(*k(4),27,30),(*k(26),28,31),(*k(50),26,28.5),(*k(80),21,23),(*k(108),16,18)],'skin',22,16); s=tube('cuffb%d'%m,[(*k(38),27.2,29.8),(*k(41),28.4,31),(*k(60),26,28.4),(*k(92),20.5,22.6)],'wrap',24,14); P+=s; q=Paint(s[0].grid,'#f6e8d2',(768,512))
    for i in range(5): q.line([(u,.10+i*.2+.06*np.sin(2*np.pi*u+1+i*.3)) for u in np.linspace(0,1,30)],1.7,'#7d6660')
    q.save(T+'wrap.png'); P+=tube('cuffg%d'%m,[(*k(86),22,24),(*k(89),25,27),(*k(104),23.5,25),(*k(118),20.5,22.5),(*k(126),18,20)],'navy',22,12)
    th=np.linspace(0,2*np.pi,31); ax=U(np.cross(e,[0,1,0])); ax=ax*np.sign(ax[0]*m); by=np.array([0,1.,0]); p=k(117)+np.outer(np.cos(th)*21.5,ax)+np.outer(np.sin(th)*23.5,by); P+=ribbon('cuffs',p,p-k(117),9,2.4,'strap',.7,True)
    def br(u,v): a=(u-.5)*2.5; r=1.0+.10*np.cos(v*np.pi*2)*.6; t=84+34*v; rr=np.interp(v,[0,1],[27.5,25])*r; return k(t)+ax*np.cos(a)*rr+by*np.sin(a)*(rr+1.5)
    s=sheet('cuffp%d'%m,br,18,8,'bracer','strapd',3.0,out=lambda V:k(0)+np.outer((V-k(0))@e,e),ol=1.1); q=Paint(s[0].grid,MET,(512,384)); q.border(5.5,'lrtb',CRM); q.line([(.42,0),(.42,1)],5,CRM); q.save(T+'bracer.png'); P+=s
    g=RB.glove(m,Wr,e); K=1.12; h=HAND[m]; f=lambda q:Wr+(q-Wr)*K; HAND[m]=dict(h,fing=[[f(q) for q in r] for r in h['fing']],thumb=[f(q) for q in h['thumb']]); h=HAND[m]
    for p in g:
        if p.name.startswith(('hand','glove')): p.v=f(p.v); p.mat='skin' if p.name.startswith('hand') else 'navy'; P.append(p)
    a,b=h['a'],h['b']
    def hp(u,v): x=(u-.5)*2; w=np.interp(v,[0,.5,1],[14,13,17]); t=np.interp(v,[0,1],[14,44])-7*(v>.5)*(1-abs(x))*(v-.5)*2; return Wr+e*t+b*x*w+a*(11.5-3.2*x*x)
    s=sheet('hplate%d'%m,hp,12,10,'hplate','strapd',2.6,out=lambda V:np.tile(Wr+e*28,(len(V),1)),ol=1.0); q=Paint(s[0].grid,MET,(384,384)); q.border(4.2,'lrtb',CRM); q.save(T+'hplate.png')
    for p in s: p.name='stud'
    return P+s
def build():
    P0=pouch((-88,14,500),(-.86,.5,0),52,54,22); G=[('torso',shirt()),('vest',vest()),('belts',belts()),('red',skirt()),('pouch',P0)]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boots(m)),('pauld%d'%m,pauldron(m)),('arm%d'%m,arm(m))]
    return [p for g,ps in G for p in SW.grp(ps,g)]
def specs():
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.02}; M={n:t(n,'#8f89b2') for n in ('shirt','collarin','pants1','pants-1','boot','foot','sleeve1','sleeve-1','scuff')}; M.update({n:t(n,'#a58896') for n in ('vest','collar','flapl','flapr')}); M.update({n:t(n,'#a07090') for n in ('red_a','red_b')}); M.update({n:t(n,'#aba0b4') for n in ('plate1','plate-1','knee','instep','bracer','hplate')}); M['wrap']=t('wrap','#c4a4a4')
    for n,b,s in (('navy',NAVY_,'#1b1736'),('navyin','#231d42','#17132c'),('strap',BR,'#452524'),('strapd','#472826','#301a1c'),('orange',ORG,'#8a4426'),('gold',GOLD,'#a9672a'),('metlit',CRM,'#a8949a'),('redd','#8e1b38','#5e1230'),('sole','#4b3450','#30213a'),('soled','#35243c','#241829'),('brown',BR,'#452524')): M[n]={'base':b,'shade':s,'th':.02}
    return M
