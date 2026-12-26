# アンジーの服。単位は設定画01の画素×1.25：x=(px-270), y=(632-px)（左側面図）, z=(887-py)
import numpy as np, body as RB, wear as SW
from cloth import *
from cloth import path3
from facetex import smooth
from shape import crystal
from scipy.interpolate import CubicSpline
T='/tmp/ag_'; NAVY_='#2b2850'; CREAM='#f9e7d2'; GOLD='#eaa63e'; PUR='#5e3272'; LIL='#b98abf'; RED_='#a8325a'; BRN='#74453a'
I=lambda t: interp(t); HAND=RB.HAND; gemq=SW.gemq; box=SW.box; sect=SW.sect
W=I([(560,72),(600,68),(640,59),(670,53),(686,51),(705,51),(735,56),(755,58),(775,60),(792,54),(803,38),(812,25),(842,19)])
F=I([(560,58),(640,55),(686,56),(705,60),(735,71),(752,73),(775,61),(792,48),(805,34),(815,26),(842,22)]); B=I([(560,-58),(640,-44),(686,-36),(720,-42),(760,-46),(785,-42),(805,-32),(820,-26),(842,-24)])
def torso(th,z,g=0): x,y=sect(th,W(z)+g,F(z)+g,B(z)-g); return np.array([x,y,z],float)
def bodice():
    s=sheet('bodice',lambda u,v:torso(2*np.pi*u+np.pi,812+(650-812)*v),56,36,'bodice',closed=True); q=Paint(s[0].grid,NAVY_,(1024,1024)); vz=lambda z:(812-z)/162; g=lambda l:[q.loc((0.5,vz(z)),(x,0)) for x,z in l]
    q.poly(g([(-24,812),(24,812),(30,775),(24,768),(0,736),(-24,768),(-30,775)]),CREAM); q.poly(g([(-27,764),(0,734),(27,764),(23,738),(12,722),(0,716),(-12,722),(-23,738)]),PUR)
    for m in (1,-1):
        q.line(g([(m*x,z) for x,z in smooth([(28,772),(14,750),(0,735)])]),3.4); q.line(g([(m*x,z) for x,z in smooth([(31,760),(28,740),(25,718),(23,695)])]),4.6); q.line(g([(m*6,808),(m*9,782),(m*7,758)]),0.7,'#c9a99c')
    for z in (722,706): q.line(g([(-13,z+7),(13,z-7)]),2.6); q.line(g([(13,z+7),(-13,z-7)]),2.6)
    q.line(g([(-8,728),(8,716)]),2.2); q.line(g([(8,728),(-8,716)]),2.2); q.save(T+'bodice.png'); return s
def capelet():
    P=[]; hz=I([(0,716),(.55,718),(.95,740),(1.5,752),(2.0,734),(2.45,738),(3.1416,702)]); 
    def f(u,v):
        k=2*u-1; sg=np.sign(k) if k else 1; a0=np.interp(v,[0,.25,1],[0.10,0.22,0.74]); a=np.pi-(np.pi-a0)*abs(k)  # u=.5 が背中
        zz=hz(max(a,.3)); z=824+(zz-824)*v; e=v**0.62; rx=26+108*e; yf=24+52*e; yb=-(27+52*e); x,y=sect(sg*a,rx,yf,yb,2.0); w=1+0.03*v*np.sin(a*7); return (x*w,y*w,z)
    s=sheet('capelet',f,81,22,'capelet','redl',2.4); q=Paint(s[0].grid,NAVY_,(2048,1024)); cs=tones(NAVY_,NK); q.hang((.09,.17,.30,.37,.44,.56,.63,.70,.83,.91),.10,.86,8,cs,3,.05); q.border(9,'lrb')
    for u,k in ((.5,1.35),(.235,1.15),(.765,1.15)): q.fleur(q.loc((u,1),(0,24)),k)
    for m in (0,1):
        o=(m,1); d=1 if m==0 else -1
        for l,w in (([(10,14),(22,20),(20,34),(10,40)],4.5),([(16,12),(34,14),(44,26)],4),([(8,52),(18,60),(16,74)],3.5)): q.line([q.loc(o,(d*x,y)) for x,y in smooth(l)],w,GOLD,True)
    q.save(T+'capelet.png'); P+=s
    def c(u,v):
        a0=0.30-0.16*v; a=a0+(2*np.pi-2*a0)*u; w=1-v; x,y=sect(a,27+3*w,26+2*w,-28-3*w,2.0,-2); return (x,y,816+26*w-6*w*np.cos(a)*0)
    s=sheet('collar',c,48,8,'collar','redl',2.2); q=Paint(s[0].grid,NAVY_,(1000,250)); q.border(5,'lrt'); q.save(T+'collar.png'); P+=s
    P+=brooch(np.array([0,56,796.]),(0,.92,.38),15,21,P); return P
def brooch(c,n,w,h,_=None):
    n=U(np.array(n,float)); P=[gemq(c,n,w,h,'gold',3),gemq(c+n*2.2,n,w*.62,h*.66,'gem',4)]; a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); V=np.array([c+n*6.3,c+n*2.6+b*h*.6,c+n*2.6+a*w*.56])
    f=[(0,1,2)]; f=f if normals(V,f)[0]@n>0 else [(0,2,1)]; P.append(Part('gemlit',V,f,'gemlit',None,None,0.0)); return P
# ---------- 腰から下
def pan(E,g=0):   # 前の縁、張り出し、後ろの縁の3本の曲線から面を張る
    C_=[path3(np.array(e,float),40) for e in E]
    def f(u,v): i=v*39; k=int(min(i,38)); t=i-k; q=np.array([c[k]*(1-t)+c[k+1]*t for c in C_]); return CubicSpline([0,.5,1],q)(u)
    return f
def coat():
    P=[]
    for m,n in ((1,'l'),(-1,'r')):
        M=lambda l:[(m*x,y,z) for x,y,z in l]
        lo=pan([M([(32,53,672),(60,42,560),(90,16,470),(131,-14,359),(160,-34,259),(170,-62,150)]),M([(60,2,672),(100,-28,540),(150,-70,420),(196,-114,330),(232,-146,262)]),M([(10,-46,672),(52,-80,540),(92,-112,430),(124,-136,340),(148,-148,285)])])
        up=pan([M([(38,56,674),(70,50,570),(100,30,500),(131,8,443)]),M([(63,2,674),(112,-28,560),(165,-76,460),(212,-124,384)]),M([(6,-48,674),(42,-88,570),(84,-114,500),(126,-130,446)])])
        fo=lambda f,am,k:(lambda u,v:(lambda p:p+U(np.array([p[0],p[1]*1.1,0])+1e-6)*am*v**1.3*np.sin(u*np.pi*k+.6))(f(u,v)))
        for nm,f,am,k,bw in (('lo',fo(lo,9,5),0,0,9),('up',fo(up,7,4),0,0,8)):
            s=sheet('coat_%s%s'%(nm,n),f,40,30,'coat_%s%s'%(nm,n),'redl',2.6,out=lambda V:V*0+np.array([m*20,-20,0])); 
            for p in s: p.sd=m
            q=Paint(s[0].grid,NAVY_,(1024,1024)); cs=tones(NAVY_,NK); q.hang((.13,.25,.40,.55,.70,.85),0,.84,13,cs,5+len(nm),.06); q.border(bw,'lrb'); 
            for uu,d in ((0,1),(1,-1),(.5,1),(.5,-1)):
                o=(uu,1); 
                for l,w in (([(16,14),(30,24),(34,44),(26,58)],6.5),([(22,12),(48,16),(62,34),(56,46)],6),([(12,40),(20,56),(14,74)],5)): q.line([q.loc(o,(d*x,y)) for x,y in smooth(l)],w,GOLD,True)
                q.poly([q.loc(o,(d*x,y)) for x,y in ((26,66),(34,82),(42,68),(34,58))],GOLD)
            q.save(T+'coat_%s%s.png'%(nm,n)); P+=s
    # 前で斜めに重なる布（左腰から右下へ）
    f=pan([[(34,62,670),(20,72,600),(-14,86,540),(-60,88,470),(-130,36,448)],[(4,68,670),(-14,72,600),(-44,76,556),(-84,74,506),(-138,26,474)],[(-38,60,670),(-54,54,606),(-74,48,576),(-100,46,540),(-140,14,502)]])
    s=sheet('coat_wrap',f,16,24,'coat_wrap','redl',2.2); q=Paint(s[0].grid,NAVY_,(512,512)); q.hang((.25,.5,.75),0,.95,9,tones(NAVY_,NK),7); q.border(8,'lb'); q.save(T+'coat_wrap.png'); P+=s; return P
def under():
    P=[]; hz=I([(0,518),(.45,506),(.85,452),(1.2,380),(1.7,300),(2.2,250),(2.7,226),(3.1416,216)]); Rr=I([(0,56),(.45,62),(.9,92),(1.3,120),(1.9,150),(2.5,150),(3.1416,146)])
    def f(g,am,k,dz):
        def h(u,v):
            a=2*np.pi*u+np.pi; b=abs((a+np.pi)%(2*np.pi)-np.pi); z1=hz(b)+dz; z=644+(z1-644)*v; w=np.sin(a*k)+.35*np.sin(a*k*2+1); e=v**.85; r=46+(Rr(b)-46)*e+g+am*np.interp(b,[0,.6,1.2],[.45,.6,1])*v**1.1*w; yo=8*(np.cos(a)>0)*np.cos(a)*v; return (np.sin(a)*(r+8),np.cos(a)*r*.98+yo+4,z+am*.5*v*np.cos(a*k+.5))
        return h
    P+=sheet('ruf1',f(0,15,13,0),233,18,'ruf','rufin',2.0,closed=True); P+=sheet('ruf2',f(-9,11,11,-26),199,14,'creamsh','rufin',2.0,closed=True,ol=.7)
    q=Paint(P[0].grid,CREAM,(2048,512))   # ひだの谷に藤色の影を描く
    for i in range(13):
        for d,wd,v0,c in ((0,.017,.18,LIL),(.030,.006,.55,'#d9b3cc')): u=((-.25+i)/13+d-.5)%1; q.poly([(u,v0),(u+wd,1),(u-wd,1)],c)
    q.save(T+'ruf.png')
    # 内側：横は藤色、背中の中央は紫と赤の裏地（別の布を重ねると、引いた足の太ももが突き抜ける）
    q=Paint(P[0].grid,'#b48cbc',(1536,512)); D='#7a3f78'; R='#a8305a'
    for a,b,c in ((-.17,.17,R),(-.105,.105,D)):
        for o in (0,1): q.poly([(o+a*.55,0),(o+b*.55,0),(o+b,1),(o+a,1)],c)
    q.hang((.20,.26,.32,.38,.62,.68,.74,.80),.1,.97,13,tones('#b48cbc',(.80,.64,1.)),12); q.hang((.03,.07,.93,.97),.1,.95,11,tones(D,(.74,.55,1.)),13); q.hang((.125,.15,.85,.875),.2,.95,9,tones(R,(.74,.55,1.)),14); q.save(T+'rufin.png')
    # 背中の紫の垂れ布
    def bk(u,v):
        k=2*u-1; w=np.interp(v,[0,.3,.75,1],[12,34,60,68]); z=650+((176+70*abs(k)**1.1)-650)*v; return (k*w,-(46+118*v**.8)+10*k*k*v,z)
    s=sheet('coat_back',bk,24,30,'coat_back','redl',2.4); q=Paint(s[0].grid,PUR,(1024,1024)); q.hang((.12,.28,.42,.58,.72,.88),0,.95,13,tones(PUR,(.74,.55,1.2)),8); q.border(9,'b'); q.fleur(q.loc((.5,1),(0,62)),3.0); q.poly([q.loc((.5,1),p) for p in ((0,210),(7,184),(0,160),(-7,184))],GOLD); q.save(T+'coat_back.png'); P+=s; return P
def SK(t,z,g):   # 腰回りの断面（ベルト用）
    k=np.clip((660-z)/110,0,1); x,y=sect(t,W(max(z,650))+g+30*k,F(max(z,650))+g+20*k,B(max(z,650))-g-32*k); return x,y
def ring(zf,g,wd,nm,mat='brown',trim=True,n=61):
    th=np.linspace(0,2*np.pi,n); p=np.array([(*SK(t,zf(t),g),zf(t)) for t in th]); nn=np.stack([np.sin(th),np.cos(th),.2+0*th],1); P=ribbon(nm,p,nn,wd,3,mat,0.9,True)
    if trim:
        for k in (wd/2-1.2,-wd/2+1.2): P+=ribbon(nm+'t',p+np.array([0,0,k]),nn,2.2,3.8,'gold',0.0,True)
    return P,p,nn
def belts():
    P,_,_=ring(lambda t:686,2,18,'belt',trim=False); y=F(686)+6; P+=boxframe((0,y+1,686),(1,0,0),(0,0,1),(0,1,0),26,22,4,4)
    for m in (1,-1): a=m*.36; c=np.array([*SK(a,686,5),686.]); az=np.array([np.sin(a),np.cos(a),0]); P+=box(c,(az[1],-az[0],0),(0,0,1),az,8,20,4,'gold')
    for m,nm,am in ((-1,'beltx1',38),(1,'beltx2',34)):
        q,p,nn=ring(lambda t:652+m*-am*-np.sin(t)*-1 if False else 652-am*m*-1*np.sin(t)*-1,14+2*m,11,nm); P+=q
        for t in (.5,.82): i=int(((m*t)%(2*np.pi))/(2*np.pi)*60); tn=U(p[(i+1)%61]-p[i-1]); az=U(nn[i]); P+=boxframe(p[i]+az*3,tn,np.cross(az,tn),az,13,17,3,2.6)
    return P
def book():
    c=np.array([88,30,580.]); az=U(np.array([.80,.56,.22])); ax=U(np.cross([0,0,1.],az)); ay=np.cross(az,ax); r=-.16; ax,ay=ax*np.cos(r)+ay*np.sin(r),ay*np.cos(r)-ax*np.sin(r); from PIL import Image as Im, ImageDraw as Dr
    k=6; w,h=50,70; im=Im.new('RGB',(w*k,h*k),'#6b3b34'); D=Dr.Draw(im); D.rectangle([k,k,w*k-k,h*k-k],outline=GOLD,width=int(2.6*k)); X,Y,s=w*k/2+k*2,h*k/2,14*k
    D.line([(X,Y-s*1.3),(X,Y+s*1.3)],fill=GOLD,width=int(2.4*k)); D.line([(X-s,Y),(X+s,Y)],fill=GOLD,width=int(2.4*k)); D.polygon([(X,Y-s*1.25),(X+s*.9,Y),(X,Y+s*1.25),(X-s*.9,Y)],outline=GOLD,width=int(2.2*k)); D.rectangle([4*k,k,6.4*k,h*k],fill=GOLD)
    for x in (0,1):
        for y in (0,1): e=lambda a,b:((a if x==0 else w-a)*k,(b if y==0 else h-b)*k); D.polygon([e(0,0),e(12,0),e(0,12)],fill=GOLD)
    im.save(T+'book.png'); P=box(c,ax,ay,az,w,h,20,'brown','book',1.0,.05); P+=box(c+az*4+ax*(w/2-1),ax,ay,az,3,h-8,12,'cream',None,0.0); P+=box(c+az*8-ax*(w/2),ay,-ax,az,12,10,6,'gold')
    for p in P: p.ctr=c
    return P
def leg(m):
    pt=[(m*34,4,612,34,42),(m*37,5,560,35,41),(m*42,5,500,32,38),(m*46,4,440,29,34),(m*51,4,370,24.5,29),(m*55,4,318,22.5,27),(m*57,2,275,23,27),(m*57.5,0,235,24,27),(m*58,-2,200,24,26)]
    return tube('leg%d'%m,pt,'skin',26,36)
def strap():
    th=np.linspace(0,2*np.pi,41); cx,cy,rx,ry=-44.5,4.5,30.5,36; z=461; p=np.stack([cx+np.sin(th)*rx,cy+np.cos(th)*ry,z+0*th],1); P=ribbon('thb',p,np.stack([np.sin(th),np.cos(th),0*th],1),14,2.4,'navy',0.9,True)
    a=-.05; c=np.array([cx+np.sin(a)*(rx+3),cy+np.cos(a)*(ry+3),z]); P+=boxframe(c,(1,0,0),(0,0,1),(0,1,0),13,20,3.4,2.6); P+=crystal(c+np.array([0,1,-11]),c+np.array([0,1,-40]),13,('goldlit','gold','goldd'),4); return P
def boots(m):
    P=[]; X=m*59
    sh=tube('shaft%d'%m,[(X,0,258,24,27),(X,0,240,26.5,29.5),(X,-1,200,26,28),(X,-2,160,22,25),(X+m*1,-3,124,17.5,20.5),(X+m*1,-3,108,17,20),(X+m*2,-4,88,17,21),(X+m*2,-4,64,17.5,24)],'boot',26,34); P+=sh; q=Paint(sh[0].grid,NAVY_,(1024,1024)); vz=lambda z:(258-z)/194; g=lambda l:[q.loc((.25,vz(z)),(x,0)) for x,z in l]
    zs=np.linspace(214,116,5)
    for a,b in zip(zs[:-1],zs[1:]):
        c=(a+b)/2
        for s in (1,-1): q.line(g([(0,a),(s*10,c),(0,b)]),2.8)
    q.save(T+'boot.png')
    # 折り返しの履き口：前が割れて角が立つ
    def cf(u,v): a=.10+(2*np.pi-.20)*u; f=np.exp(-((abs(a-np.pi)-(np.pi-.55))/.45)**2); r=1+.10*v+.10*v*f; return (X+np.sin(a)*(29+2*v)*r,np.cos(a)*(32+2*v)*r,262-(34+14*f)*v)
    s=sheet('cuff%d'%m,cf,40,8,'cuffb','redl',2.0); q=Paint(s[0].grid,NAVY_,(1024,256)); q.border(5.5,'lrb'); q.save(T+'cuffb.png'); P+=s; P+=brooch(np.array([X,33,226.]),(0,1,.05),8,17)
    th=np.linspace(0,2*np.pi,41); st=lambda z0,am,r,w:ribbon('ank',np.stack([X+m*1.5+np.sin(th)*r,-3+np.cos(th)*(r+3.5),z0+am*np.sin(th)],1),np.stack([np.sin(th),np.cos(th),0*th],1),w,2.6,'gold',.6,True)
    P+=st(96,16,18.5,6)+st(94,-16,18.8,6); a=m*.06; R=lambda p:(X+m*2+p[0]*np.cos(a)+p[1]*np.sin(a),p[1]*np.cos(a)-p[0]*np.sin(a),p[2])
    fw=I([(-30,10),(-24,17),(-8,19),(12,19.5),(35,23),(52,24),(66,20),(76,12),(80,5)]); ft=I([(-30,78),(-22,86),(-8,88),(6,78),(22,60),(40,42),(58,31),(72,24),(80,16)]); fb=I([(-30,46),(-10,42),(8,24),(26,9),(40,5),(80,5)])
    def up(u,v): y=-30+110*v; t=np.pi*(u-.5); k=np.sign(np.sin(t))*abs(np.sin(t))**.85; h=max(np.cos(t),0)**.62; return R((k*fw(y),y,fb(y)+(ft(y)-fb(y))*h))
    s=sheet('foot%d'%m,up,24,34,'foot',out=lambda V:np.stack([V[:,0]*0+X+m*2,V[:,1],V[:,2]*0+30],1)); P+=s; q=Paint(s[0].grid,NAVY_,(512,1024)); q.line(smooth([(.16,.80),(.5,.90),(.84,.80)]),4.5); q.border(6,'lr'); q.save(T+'foot.png')
    ys=np.linspace(-30,82,26); V=[];Fc=[]   # 靴底：かかとから爪先へ反る板
    for y in ys:
        for x,dz in ((-1,0),(1,0),(1,-5),(-1,-5)): V.append(R((x*(fw(min(y,79))+2),y,fb(min(y,80))+dz)))
    for i in range(len(ys)-1): Fc+=[(i*4+k,i*4+(k+1)%4,i*4+4+(k+1)%4,i*4+4+k) for k in range(4)]
    V=np.array(V); c=V.reshape(-1,4,3).mean(1).repeat(4,0); Fc=Fc if (normals(V,Fc)*(V-c)).sum()>0 else [f[::-1] for f in Fc]; P.append(Part('sole',V,Fc,'gold',None,None,.8))
    P+=tube('heel',[(*R((0,-20,44)),15,12),(*R((0,-21,26)),10,9),(*R((0,-22,8)),8,7.5),(*R((0,-22,0)),8.5,8)],'gold',16,8,ref=(0,1,0)); return P
NK=(.52,.34,1.55)   # 紺の布のしわの濃さ
def arm(m):
    S=np.array([m*76,-4,794.]); E=np.array([m*131,-12,690.]); Wr=np.array([m*199,-22,574.]); d=U(E-S); e=U(Wr-E); k=lambda t:E+e*t; P=[]
    P+=tube('sleeveu%d'%m,[(*(S-d*24+np.array([-m*14,2,0])),8,14),(*(S-d*6),21,26),(*(S+d*24),23,27),(*(S+d*44),23,26),(*(S+d*50),20,23)],'navy',26,18,cap=False)
    s=tube('sleeve%d'%m,[(*(S+d*36),22,25),(*(S+d*70),24,28),(*(E-e*8),29,33),(*k(20),34,37),(*k(44),35,38),(*k(62),28,31),(*k(74),17,20)],'sleeve',34,34,wob=lambda u,v:.04*np.sin(u*6.28*7)*np.clip((v-.6)/.25,0,1)+.03*np.sin(u*6.28*5)*np.clip((.35-v)/.3,0,1)); P+=s; q=Paint(s[0].grid,CREAM,(1024,1024)); q.gather(1,-1,15,(.16,.34),('#ecd3cf','#cfa9b6'),9,.013); q.gather(.02,1,13,(.16,.36),('#ecd3cf','#cfa9b6'),10,.013); q.crush(q.toward((0,1,0),.5),.47,3,.30,.18,7,('#ecd3cf','#cfa9b6'),11)
    for u in (0,.25,.5,.75,1):
        g=lambda l:[q.loc((u,.60),p) for p in l]; q.line(g([(0,24),(15,0),(0,-24),(-15,0),(0,24)]),4.6); q.line(g([(0,11),(0,-11)]),3.4)
    for u in np.linspace(.03,.97,9): q.line([(u,1),(u+.01,.93),(u+.005,.86)],2.0,'#c9a3b8',True)
    q.save(T+'sleeve%d.png'%m); s[0].mat='sleeve%d'%m
    c=tube('cuffw%d'%m,[(*k(70),17,19.5),(*k(73),20.5,23),(*k(82),18.5,21),(*k(104),15,17.5),(*k(116),16.5,19),(*k(119),14,16)],'wcuff',26,16); P+=c; q=Paint(c[0].grid,NAVY_,(512,256))
    for v in (.09,.90): q.line([(u,v) for u in np.linspace(0,1,40)],6.5)
    for u in (0,.5,1): q.poly([q.loc((u,.5),p) for p in ((0,14),(6,0),(0,-14),(-6,0))],GOLD)
    q.save(T+'wcuff.png'); g=RB.glove(m,Wr,e); K=.86; h=HAND[m]; f=lambda q:Wr+(q-Wr)*K; HAND[m]=dict(h,fing=[[f(q) for q in r] for r in h['fing']],thumb=[f(q) for q in h['thumb']])
    for p in g:   # 素手：手袋の部品は肌色にする
        if p.name.startswith(('hand','glove')):
            p.v=f(p.v-(p.n*.9 if p.name.startswith('glove') else 0)); p.mat='skin'; P.append(p)
    return P
def build():
    G=[('torso',bodice()),('capelet',capelet()),('coat',coat()),('under',under()),('belts',belts()),('book',book()),('thigh',strap())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boots(m)),('arm%d'%m,arm(m))]
    return [p for g,ps in G for p in SW.grp(ps,g)]
def specs():
    t=lambda n,mul='#9590b4':{'tex':T+n+'.png','mul':mul,'th':.02}; M={n:t(n) for n in ('bodice','capelet','collar','coat_lol','coat_lor','coat_upl','coat_upr','coat_wrap','boot','cuffb','foot','wcuff')}; M.update({'ruf':t('ruf','#c8a6bc'),'rufin':t('rufin','#a888b0'),'coat_back':t('coat_back','#9a88b0'),'book':t('book','#a08890'),'sleeve1':t('sleeve1','#c8a6bc'),'sleeve-1':t('sleeve-1','#c8a6bc')})
    for n,b,s in (('navy',NAVY_,'#1c1a3a'),('cream',CREAM,'#cfaec0'),('creamsh','#dcbcc8','#b592b0'),('lilac',LIL,'#8f63a0'),('redl',RED_,'#772048'),('redd','#7c2148','#5a1838'),('brown',BRN,'#4c2c2c'),('strap',BRN,'#4c2c2c'),('leather','#6b3b34','#472626'),('gem','#a63be0','#6a1fa8'),('gemlit','#f3c8ff','#d58af5')): M[n]={'base':b,'shade':s,'th':.02}
    return M
