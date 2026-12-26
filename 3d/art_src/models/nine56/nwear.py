# ナインの服。単位は設定画01の画素：正面 x=px-296、左側面 y=645-px、z=893-py
import numpy as np, body as RB, wear as SW, nhead as NH
from cloth import *; from cloth import path3; from facetex import smooth
T='/tmp/ni_'; CRM='#fdeed8'; ORG='#ee5a1e'; BR='#6e3b30'; YL='#f6b93c'; LIN='#ffe6b8'; HAND=RB.HAND; box=SW.box; sect=SW.sect
I=lambda t:interp(t)
W=I([(480,46),(548,45),(575,46),(610,48),(632,48),(645,42),(655,28),(665,21),(700,20)]); F=I([(480,38),(548,38),(590,40),(615,39),(640,30),(655,23),(665,20),(700,19)]); B=I([(480,-34),(548,-32),(600,-38),(640,-35),(655,-27),(665,-23),(700,-22)])
def torso(th,z,g=0): x,y=sect(th,W(z)+g,F(z)+g,B(z)-g); return np.array([x,y,z],float)
def nr(p,z): a=np.arctan2(p[0]/W(z),p[1]/F(z)); return U(np.array([np.sin(a)/W(z)*40,np.cos(a)/F(z)*40,0.]))
EDG=I([(530,20),(560,20),(595,20),(620,28),(650,36)])
def top():
    P=[]; s=sheet('blouse',lambda u,v:torso(2*np.pi*u+np.pi,666+(510-666)*v),44,28,'blouse',closed=True); q=Paint(s[0].grid,CRM,(1024,1024)); g=lambda l:[q.loc((.5,(666-z)/156),(x,0)) for x,z in l]
    for x in (-7,7): q.line(g([(x,650),(x,540)]),.9,'#cfae9c')
    for z in (609,581): q.poly(g([(3.2*np.cos(a),z+3.2*np.sin(a)) for a in np.linspace(0,6.3,10)]),YL)
    q.save(T+'blouse.png'); P+=s
    def f(u,v): z=656+(534-656)*v; a=SW.thx(lambda q,k:torso(q,k,3.5),z,min(EDG(z),W(z)*.86)); return torso(a+(2*np.pi-2*a)*u,z,3.5)
    s=sheet('vest',f,56,22,'vest','orgd',2.0); P+=s; q=Paint(s[0].grid,ORG,(1024,768)); vz=lambda z:(656-z)/122
    for m in (0,1): d=1 if m==0 else -1; q.line([(m+d*.026,v) for v in np.linspace(0,.55,20)],2.2,LIN); o=(m,vz(572)); q.poly([q.loc(o,(d*15+7*np.cos(a),9*np.sin(a))) for a in np.linspace(0,6.3,16)],LIN); q.poly([q.loc(o,(d*15+2.6*np.cos(a),3.6*np.sin(a))) for a in np.linspace(0,6.3,12)],YL)
    q.save(T+'vest.png')
    # 背中のセーラー襟
    def sl(u,v):
        k=2*u-1; x=k*np.interp(v,[0,1],[50,60]); zb=np.interp(abs(k),[0,.42,1],[610,588,622]); zt=np.interp(abs(k),[0,.4,1],[656,658,652]); z=zt+(zb-zt)*v; y=B(min(z,640))-6-4*v+16*abs(k)**2.6*(1-.2*v)+(1-v)*6*(1-abs(k)); return (x,y,z)
    s=sheet('sailor',sl,40,12,'sailor','orgd',2.2,out=lambda V:V*np.array([1,0,1])+np.array([0,40,0])); P+=s; q=Paint(s[0].grid,ORG,(1024,512)); q.line([(u,1-5.5/q.LV(u)) for u in np.linspace(.04,.96,60)],2.4,LIN); q.line([(.05,v) for v in np.linspace(0,.93,20)],2.4,LIN); q.line([(.95,v) for v in np.linspace(0,.93,20)],2.4,LIN)
    for d in (1,-1): q.poly([q.loc((.5,.9),(d*18+x,y)) for x,y in ((0,7),(5,0),(0,-7),(-5,0))],LIN)
    q.save(T+'sailor.png'); P+=NH.flower((0,-50,632),(0,-1,.08),15,grp='top')
    # 首のひだ襟
    def nk(u,v): a=2*np.pi*u+np.pi; w=1-v; r=22+3*(1-w)+15*w**1.6+2.6*w*np.sin(a*13); return (np.sin(a)*r,np.cos(a)*r*.96-2,654+21*w**.8+1.5*w*np.cos(a*13)+3*w*np.cos(a)*-1)
    P+=sheet('frneck',nk,157,8,'cream','creamsh',1.6,closed=True)
    # 胸の大きなリボン
    c=np.array([0,38,638.]); pt=[]
    for m in (1,-1):
        M=lambda l:[(m*x,y,z) for x,y,z in l]
        pt+=[(M([(2,0,0),(20,8,1),(42,4,3)]),[14,34,36]),(M([(2,-1,-6),(16,3,-32),(34,5,-62)]),[10,27,36])]
    P+=NH.bow(c,(0,1,.05),pt,'org','top'); P+=NH.flower(c+np.array([0,10,0]),(0,1,.1),14,grp='top')
    for m in (1,-1): P+=ribbon('fold',path3(np.array([(m*8,46.5,638),(m*16,49,638),(m*24,48.6,639)],float),6),np.tile([0,1,0.],(6,1)),np.array([1,2.4,3,2.4,1.6,.4]),.6,'orgd',0)
    return P
def sk(th,z,g=0):
    v=np.clip((530-z)/150,0,1.4); e=v**.9; return sect(th,46+100*e+g,39+50*e+g,-(34+104*e)-g,2.0)
def skirt():
    P=[]; wv=lambda a,k,am,v:1+am*v*np.sin(a*k)
    def ov(u,v):
        z=532+((388-4*np.cos(2*np.pi*u*5))-532)*v; a0=.42+.02*v; a=a0+(2*np.pi-2*a0)*u; x,y=sk(a,z,3); k=1+.045*v*(abs(((u*9)%1)-.5)*4-1); return (x*k,y*k,z)
    s=sheet('sk_over',ov,145,18,'sk_over','orgd',2.4); P+=s; q=Paint(s[0].grid,ORG,(3072,768)); 
    for o,w in ((7,2.6),(13,1.8)): q.line([(u,1-o/q.LV(u)) for u in np.linspace(0,1,160)],w,LIN)
    for m in (0,1): q.line([(m+(1 if m==0 else -1)*7/q.LU(v),v) for v in np.linspace(0,1,40)],2.4,LIN)
    for i in range(9):
        o=((i+.5)/9,1); g=lambda l:[q.loc(o,(x,y+18)) for x,y in l]; q.poly(g([(0,2),(6,14),(0,30),(-6,14)]),LIN); q.poly(g([(0,8),(2,14),(0,21),(-2,14)]),YL)
        for d in (1,-1): q.poly(g([(d*3,2),(d*16,8),(d*19,20),(d*8,14)]),LIN); q.poly(g([(d*8,0),(d*26,2),(d*31,10),(d*18,9)]),LIN)
    for i in range(1,9): q.poly([(i/9-.004,1),(i/9,.25),(i/9+.010,1)],'#b93c1c')
    q.gather(0,1,34,(.22,.5),('#d24a1a','#b0381a'),7,.0045,.006)
    q.save(T+'sk_over.png')
    def un(u,v): a=2*np.pi*u+np.pi; z=534+(376-534)*v; x,y=sk(a,z,-8); k=1+.03*v*np.sin(a*15); return (x*k,y*k,z)
    s=sheet('sk_under',un,120,14,'sk_under','creamsh',1.6,closed=True); P+=s; q=Paint(s[0].grid,CRM,(2048,512))
    for u in np.linspace(.44,.56,5): q.poly([(u-.0006,.12),(u+.003,1),(u-.003,1)],'#cda99a')
    q.gather(1,-1,30,(.35,.8),('#ecd2c4','#cda99a'),8,.006,.004)
    q.save(T+'sk_under.png')
    def fr(u,v): a=2*np.pi*u+np.pi; z=384+(347-384)*v; x,y=sk(a,min(z,384),0); k=.955+.075*v+.05*v*np.sin(a*17); return (x*k,y*k,z+2.5*v*np.cos(a*17))
    s=sheet('sk_frill',fr,205,8,'sk_frill','dark',2.0,closed=True); P+=s; q=Paint(s[0].grid,CRM,(2048,256))
    for i in range(17): u=(i+.25+.5)/17%1; q.poly([(u,.1),(u+.012,1),(u-.012,1)],'#c79f98')
    q.save(T+'sk_frill.png')
    def pe(u,v): a=2*np.pi*u+np.pi; z=374+(328-374)*v; x,y=sk(a,384,-16); k=1+.03*np.sin(a*19)*v; return (x*k,y*k,z+2*np.sin(a*19))
    P+=sheet('sk_pet',pe,170,6,'dark','dark',1.6,closed=True); return P
def belts():
    P=[]; th=np.linspace(0,2*np.pi,49); p=np.array([torso(t,546,5) for t in th]); n=np.array([nr(k,546) for k in p]); P+=ribbon('belt',p,n,27,3,'strap',1.0,True)
    for k in (12,-12): P+=ribbon('beltt',p+np.array([0,0,k]),n,1.8,3.7,'strapd',0,True)
    P+=boxframe((0,46.5,546),(1,0,0),(0,0,1),(0,1,0),27,25,4,3)
    for m in (1,-1): t=m*.86; e=torso(t,546,8); P+=box(e,(np.cos(t),-np.sin(t),0),(0,0,1),nr(e,546),8,31,2.5,'strap')
    c=np.array([0,-42,540.]); pt=[]   # 後ろの大きなリボン
    for m in (1,-1): M=lambda l:[(m*x,y,z) for x,y,z in l]; pt+=[(M([(2,0,0),(24,-8,-2),(50,-6,-8)]),[14,30,34]),(M([(2,-2,-6),(16,-30,-44),(38,-58,-86)]),[12,28,42])]
    P+=NH.bow(c,(0,-1,.3),pt,'cream','belts'); P+=box(c+np.array([0,2,0]),(-1,0,0),(0,0,1),(0,-1,0),13,17,9,'cream'); return P
def pouch():
    n=U(np.array([.78,.58,.26])); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); r=.14; a,b=a*np.cos(r)+b*np.sin(r),b*np.cos(r)-a*np.sin(r); c=np.array([80,42,480.]); P=box(c,a,b,n,52,60,16,'strap'); P+=box(c+n*14-b*8,a,b,n,46,38,3,'gold'); P+=box(c+n*14.6-b*7.5,a,b,n,40,33,3.2,'strap',None,0); P+=box(c+n*15+b*13,a,b,n,56,36,4,'gold'); P+=box(c+n*15.6+b*15,a,b,n,50,32,4.4,'strap',None,0); P+=NH.flower(c+n*22-b*2,n,14,grp='pouch')
    q=c+n*22-b*16
    for i in range(3): P.append(SH_ball(q-b*(i*8),3.6 if i<2 else 5))
    P+=tube('tassel',[(*(q-np.array([0,0,20.])),4,4),(*(q-np.array([0,0,28.])),7,7),(*(q-np.array([-1,-1,56.])),10,10)],'gold',10,8,wob=lambda u,v:.10*np.sin(u*6.28*6)*v)
    for p in P: p.ctr=c
    return P
def SH_ball(c,r): from hairs import lathe; return lathe(np.array(c,float),(0,1,0),[(.1,-r),(r*.7,-r*.7),(r,0),(r*.7,r*.7),(.1,r)],'gold',10,.6)
def shorts(m):   # スカートの下の短いズボン。座ったり走ったりして裾が上がっても脚の付け根を見せない
    return tube('shorts%d'%m,[(m*33,1,436,35,38),(m*36,2,414,36,40),(m*42,1.5,392,36.5,40),(m*46.5,1,366,37,40),(m*48.5,.5,354,35,37),(m*50,0,345,31,33),(m*50.6,0,342,32,34),(m*51.6,0,336,35,37),(m*52,0,334,33,35)],'dark',32,26,wob=lambda u,v:.022*np.sin(u*6.28*9)*np.clip((v-.35)/.3,0,1))   # ひざ上までの短いズボン。スカートの裏と同じ暗い色で、裾が上がっても影に沈む
def pelvis():
    return tube('pelvis',[(0,0,516,43,36),(0,0,480,54,40),(0,0,445,62,42),(0,0,428,62,42)],'creamsh',30,12)+tube('pelvis_l',[(0,0,430,61.5,41.5),(0,0,415,60,40),(0,0,398,40,34),(0,0,388,12,20)],'dark',30,10)
def leg(m):
    return tube('leg%d'%m,[(m*36,2,410,30,34),(m*42,1,370,30,33),(m*50,0,330,28.5,29),(m*56,-1,300,24.5,26),(m*60,-6,275,23.5,25),(m*66,-14,250,23.5,25),(m*71,-19,215,25,25.5),(m*73,-21,190,21.5,22),(m*74,-21,165,19,20)],'skin',24,34)
def boots(m):
    P=[]; X=m*74; Y=-21
    def so(u,v): a=2*np.pi*u; w=1-v; r=20+7*w+2.0*w*np.sin(a*9); return (X+np.sin(a)*r,Y+np.cos(a)*r,156+24*w**.9+1.4*w*np.cos(a*9))
    P+=sheet('sock',so,91,7,'cream','creamsh',1.6,closed=True)
    s=tube('shaft%d'%m,[(X,Y,150,22,24),(X,Y,120,23,24.5),(X,Y+1,92,22,24),(X,Y+2,76,23.5,25),(X,Y+2,62,21.5,24.5),(X,Y+3,42,23,28),(X,Y+4,28,24,30)],'boot',26,30,wob=lambda u,v:.03*np.sin(v*40)*np.clip((v-.45)/.1,0,1)*np.clip((.8-v)/.1,0,1)); P+=s; q=Paint(s[0].grid,BR,(1024,1024)); vz=lambda z:(150-z)/122; g=lambda l:[q.loc((.25,vz(z)),(x,0)) for x,z in l]; zs=np.linspace(118,40,6); q.poly(g([(-7,122),(7,122),(8,36),(-8,36)]),'#4a2824')
    for a_,b_ in zip(zs[:-1],zs[1:]):
        for d in (1,-1): q.line(g([(-d*9,a_),(d*9,b_)]),2.4,YL)
    q.save(T+'boot.png')
    def cf(u,v): a=.13+(2*np.pi-.26)*u; k=np.exp(-((abs(a-np.pi)-2.6)/.5)**2); r=1+.20*v+.07*v*k; return (X+np.sin(a)*28*r,Y+np.cos(a)*29*r,162-(41+4*k)*v)
    s=sheet('cuffb%d'%m,cf,44,8,'cuffb','strapd',2.2); P+=s; q=Paint(s[0].grid,BR,(1024,256)); q.border(5.5,'lrb',YL); 
    for u in (.09,.91): q.poly([q.loc((u,.55),(3.4*np.cos(a),3.4*np.sin(a))) for a in np.linspace(0,6.3,10)],YL)
    q.save(T+'cuffb.png')
    for d in (1,-1): P+=tube('lace',[(X+d*2,Y+31,150,1.1,1.1),(X+d*7,Y+38,134,1.1,1.1),(X+d*5,Y+38,116,1.1,1.1),(X+d*3,Y+33,122,1.1,1.1)],'gold',6,10,ref=(0,1,0),ol=.5)
    a=m*.10; R=lambda p:(X+m*1+p[0]*np.cos(a)+(p[1]+20)*np.sin(a),-20+(p[1]+20)*np.cos(a)-p[0]*np.sin(a),p[2]); fw=I([(-50,8),(-45,17),(-36,22),(-16,23),(10,24),(32,29),(48,28),(58,21),(64,9)]); ft=I([(-50,52),(-44,60),(-28,64),(-6,62),(12,50),(28,44),(44,40),(56,33),(64,20)])
    def up(u,v): y=-50+114*v; t=np.pi*(u-.5); k=np.sign(np.sin(t))*abs(np.sin(t))**.82; h=max(np.cos(t),0)**.55; return R((k*fw(y),y,13+(ft(y)-13)*h))
    s=sheet('foot%d'%m,up,24,30,'foot',out=lambda V:np.stack([V[:,0]*0+X+m*2,V[:,1],V[:,2]*0+16],1)); P+=s; q=Paint(s[0].grid,BR,(512,1024)); q.line(smooth([(0,.72),(.25,.76),(.5,.78),(.75,.76),(1,.72)]),1.4,'#3e211f'); q.poly([(.36,.88)]+smooth([(.36,.88),(.5,.85),(.66,.88)])+smooth([(.66,.88),(.5,.90),(.36,.88)]),'#d9682e')
    for v0 in (.60,.67): 
        for d in (1,-1): q.line([(.5-d*.11,v0),(.5+d*.11,v0+.05)],2.4,YL)
    q.save(T+'foot.png')
    ys=[-54,-48,-38,-18,-17,12,34,50,61,68]; ring=smooth([(fw(np.clip(y,-50,64))+3 if -54<y<68 else 8,y) for y in ys],3); ring=ring+[(-w,y) for w,y in ring[::-1]]; V=[];n=len(ring)
    for z in (0,15): V+=[R((x,y,(0 if y<-17 else 3 if y>14 else 7) if z==0 else z+(5 if y<-10 else 0))) for x,y in ring]
    Fc=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))]; V=np.array(V); c=V.mean(0); Fc=Fc if ((V-c)*normals(V,Fc)).sum()>0 else [f[::-1] for f in Fc]; P.append(Part('sole%d'%m,V,Fc,'sole',None,None,1.)); return P
def arm(m):
    S=np.array([m*56,-3,636.]); E=np.array([m*106,-6,562.]); Wr=np.array([m*152,-6,488.]); d=U(E-S); e=U(Wr-E); k=lambda t:E+e*t; P=[]; wb=lambda n:(lambda u,v:.05*np.sin(u*6.28*n)*(np.clip((.3-v)/.3,0,1)+np.clip((v-.7)/.3,0,1)))
    s=tube('sleeveu%d'%m,[(*(S-d*18+np.array([-m*14,0,-2])),6,14),(*(S-d*8),18,24),(*(S+d*12),25,28),(*(S+d*34),28,31),(*(S+d*52),25,28),(*(S+d*60),17,19)],'slv',30,24,wob=wb(8),cap=False); P+=s; q=Paint(s[0].grid,CRM,(768,512))
    q.gather(1,-1,13,(.30,.62),('#ecd2c4','#cda39c'),3); q.gather(.18,1,11,(.18,.42),('#ecd2c4','#cda39c'),4)
    q.save(T+'slv.png'); th=np.linspace(0,2*np.pi,31); ax=U(np.cross(e,[0,1,0])); ax=ax*np.sign(ax[0]*m); by=np.array([0,1.,0]); rg=lambda c,r,w,nm:ribbon(nm,c+np.outer(np.cos(th)*r,ax)+np.outer(np.sin(th)*(r+2),by),np.outer(np.cos(th),ax)+np.outer(np.sin(th),by),w,2.6,'org',.8,True)
    P+=rg(S+d*62,19,7,'sleeveb'); c=S+d*62+ax*21+by*4; o=NH.bow(c,ax*.8+by*.6,[(np.array([[0,0,0],ax*5+by*12+e*-4,ax*2+by*20+e*2]),[5,9,6]),(np.array([[0,0,0],ax*6-by*10-e*2,ax*6-by*19+e*4]),[5,9,6]),(np.array([[0,0,0],ax*5+by*4+e*10,ax*5+by*7+e*20]),[4,6,7])],'org','arm%d'%m)
    for p in o: p.name='sleevebow'
    P+=o; s=tube('sleevel%d'%m,[(*(S+d*58),16,18),(*(S+d*66),20,22),(*(S+d*82),23,25),(*(E+e*8),28,30),(*k(34),33,34),(*k(56),32,33),(*k(70),24,25),(*k(77),14,15)],'slvl',30,30,wob=wb(9)); P+=s; q=Paint(s[0].grid,CRM,(768,768))
    q.gather(1,-1,15,(.26,.56),('#ecd2c4','#cda39c'),5,.014); q.gather(.02,1,12,(.18,.44),('#ecd2c4','#cda39c'),6,.014)
    q.save(T+'slvl.png'); P+=rg(k(78),15.5,7,'cuffr')
    def cu(u,v): a=2*np.pi*u; r=14.5+10*v**.8+2.0*v*np.sin(a*8); return k(80+21*v+2*v*np.cos(a*8))+ax*np.cos(a)*r+by*np.sin(a)*(r+1)
    P+=sheet('cufff%d'%m,cu,81,7,'cream','creamsh',1.6,closed=True,out=lambda V:k(0)+np.outer((V-k(0))@e,e)); g=RB.glove(m,Wr,e); K=.86; h=HAND[m]; f=lambda q:Wr+(q-Wr)*K; HAND[m]=dict(h,fing=[[f(q) for q in r] for r in h['fing']],thumb=[f(q) for q in h['thumb']])
    for p in g:
        if p.name.startswith(('hand','glove')): p.v=f(p.v-(p.n*.9 if p.name.startswith('glove') else 0)); p.mat='skin'; P.append(p)
    return P
def build():
    G=[('top',top()+tube('decol',[(0,-2,668,8,8),(0,-1,666,19,17),(0,0,662,30,24),(0,0,655,40,27),(0,0,645,41,28)],'cream',24,12)),('skirt',skirt()),('belts',belts()+pelvis()),('pouch',pouch())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)+shorts(m)),('boot%d'%m,boots(m)),('arm%d'%m,arm(m))]
    return [p for g,ps in G for p in SW.grp(ps,g)]
def specs():
    t=lambda n,mul:{'tex':T+n+'.png','mul':mul,'th':.02}; M={n:t(n,'#cfaaa4') for n in ('blouse','sk_under','sk_frill','slv','slvl')}; M.update({n:t(n,'#b8705c') for n in ('vest','sailor','sk_over')}); M.update({n:t(n,'#a07a80') for n in ('boot','cuffb','foot')})
    for n,b,s in (('cream',CRM,'#cfa9a2'),('creamsh','#d9b8ae','#a9868a'),('orgd','#a83420','#742418'),('strap',BR,'#472626'),('strapd','#4c2925','#351c1c'),('gold',YL,'#b87a2c'),('gold_flat',YL,'#b87a2c'),('dark','#4a3040','#33202e'),('sole','#8a4426','#5a2c22'),('black',BR,'#472626')): M[n]={'base':b,'shade':s,'th':.02}
    return M
