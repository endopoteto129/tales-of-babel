# 体と衣装。単位は全身三面図のピクセル：x=本人の左+, y=前+, z=靴底から上+
import numpy as np
from cloth import *
from facetex import smooth
from scipy.ndimage import gaussian_filter
I=lambda t: interp(t)
NK=(.62,.40,1.34)   # 紺のしわの濃さ
T='/tmp/tex_'
# ---- 胴（シャツ）の断面
TW=I([(560,64),(600,63),(615,62),(642,60),(680,70),(710,79),(740,88),(757,88),(768,74),(778,52),(786,37),(800,31)])
TF=I([(560,40),(615,39),(642,39),(690,48),(720,50),(745,43),(765,28),(780,18),(800,15)])
TB=I([(560,-46),(615,-38),(642,-37),(690,-44),(730,-48),(755,-44),(770,-36),(785,-28),(800,-25)])
def sect(th,w,f,b,p=2.3):
    s,c=np.sin(th),np.cos(th); d=np.where(c>0,f-(-3),-3-b); r=(np.abs(s/w)**p+np.abs(c/d)**p)**(-1/p); return r*s, -3+r*c
def torso(th,z,g=0): x,y=sect(th,TW(z)+g,TF(z)+g,TB(z)-g); return np.array([x,y,z],float)
# ---- コート裾の断面
def skirt(th,v,g=0,zt=616,L=1.0):
    e=v**0.92; w=66+(158-66)*e; f=46+(84-46)*e; b=-(44+(104-44)*e)
    fold=(0.018+0.05*v)*np.sin(th*7+0.6)*min(1,v*2.2)
    x,y=sect(th,(w+g)*(1+fold),(f+g)*(1+fold),(b-g)*(1+fold),2.0); return x,y
def hemz(k):  # k: 0=前の合わせ 1=背中の割れ目
    return np.interp(k,[0,0.12,0.3,0.42,0.55,0.75,0.9,1],[256,272,282,266,240,262,276,272])
def coat():
    P=[]
    # 上身頃：前を開け、襟元から腰まで
    zt,zb=779,604
    def edge(z): return np.interp(z,[600,642,700,740,765,785],[0.36,0.44,0.52,0.52,0.50,0.62])
    def up(u,v):
        z=zt+(zb-zt)*v; a=edge(z); th=a+(2*np.pi-2*a)*u; p=torso(th,z,4.2+1.2*np.sin(v*3.1)); return p
    s=sheet('coat_up',up,72,30,'coatup','red',1.8); P+=s
    q=Paint(s[0].grid,NAVY,(2048,1024)); cs=tones(NAVY,NK)
    for m in (0,1):   # わきから腰と胸へ、帯の上に溜まるしわ
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]; sd=-1 if m else 1
        for l,w in (([(.20,.30),(.15,.40),(.07,.46)],7),([(.21,.36),(.17,.52),(.10,.64)],6),([(.03,.97),(.07,.84),(.13,.74)],7),([(.12,.99),(.15,.88),(.20,.80)],6),([(.24,.99),(.25,.86),(.30,.74)],7),([(.29,.32),(.34,.42),(.40,.46)],7),([(.38,.98),(.39,.86),(.44,.76)],6),([(.28,.42),(.31,.56),(.37,.66)],5)): q.fold(f(l),w,cs,sd)
    q.border(5.5,'lr')
    for m in (0,1):
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]
        q.line(f(smooth([(0.085,0.24),(0.10,0.5),(0.125,0.83)])),2.6,GOLD,'both')           # 脇前の切り替え線
        q.line(f(smooth([(0.42,0.52),(0.425,0.75),(0.41,0.98)])),2.6)                         # 背中の縦線
        q.line(f(smooth([(0.30,0.22),(0.345,0.5),(0.35,0.7),(0.33,1.0)])),2.4)
    o=(0.5,0.50); q.line([(0.5,0.42),(0.5,0.99)],2.8)                                            # 背中の樹の紋
    g=lambda l:[q.loc(o,(x,y)) for x,y in l]
    q.poly(g([(0,66),(6,50),(3,40),(0,30),(-3,40),(-6,50)]),GOLD)
    q.line(g([(0,34),(0,-10)]),4.2)
    for m in (1,-1):
        q.line(g([(m*x,y) for x,y in smooth([(0,-4),(5,8),(13,15),(17,24),(14,34)])]),4.6,GOLD,True)
        q.line(g([(m*x,y) for x,y in smooth([(0,-14),(8,-4),(20,-1),(30,3),(37,1)])]),4.8,GOLD,True)
        q.line(g([(m*x,y) for x,y in smooth([(0,8),(4,18),(9,24),(9,30)])]),3.2,GOLD,True)
    q.save(T+'coatup.png')
    # 裾：左右2枚
    for m in (1,-1):
        th0,thb=0.40,np.pi+0.02
        def sk(u,v,m=m):
            z=616+(hemz(u)-616)*v; vv=(616-z)/370; op=np.clip((465-z)/200,0,1); a=th0-0.07*vv; b=thb-0.24*op**0.9
            th=a+(b-a)*u; x,y=skirt(th,vv,2); return (m*x,y,z)
        s=sheet('coat_skirt%d'%m,sk,54,30,'skirt','red',2.0,out=lambda V:np.stack([V[:,0]*0,V[:,1]*0-5,V[:,2]],1)); P+=s
    q=Paint(s[0].grid,NAVY,(2048,2048)); cs=tones(NAVY,NK)
    # 腰から落ちる長いひだ。帯の下で絞られ、裾へ向かって消える
    for l,w,sd in (([(.10,0),(.095,.25),(.06,.62)],9,1),([(.17,0),(.18,.2),(.165,.45)],7,1),([(.33,0),(.34,.35),(.37,.80)],12,-1),([(.42,0),(.43,.2),(.41,.48)],8,1),([(.52,0),(.525,.4),(.56,.86)],13,-1),([(.62,0),(.615,.22),(.64,.5)],8,-1),([(.80,0),(.81,.35),(.84,.78)],11,-1),([(.90,0),(.89,.2),(.905,.45)],7,1),([(.29,1),(.30,.86),(.315,.66)],8,1),([(.60,1),(.605,.84),(.60,.62)],9,-1),([(.86,1),(.87,.85),(.88,.7)],7,1)): q.fold(l,w,cs,sd)
    q.border(5.5,'lrb')
    q.line(smooth([(0.20,0.0),(0.17,0.4),(0.13,0.75),(0.10,0.985)]) if 0 else [(0.24,0.02),(0.235,0.985)],3.4)
    q.line(smooth([(0.02,0.42),(0.07,0.62),(0.16,0.82),(0.235,0.95)]),2.8)
    q.line([(0.70,0.02),(0.70,0.985)],3.4)
    q.fleur(q.loc((0.0,1.0),(24,24)),1.05); q.line([q.loc((0,1),p) for p in smooth([(3,66),(10,30),(30,12),(74,3)])],2.6,GOLD,'both')
    q.fleur(q.loc((0.47,1.0),(0,26)),1.25); q.line([q.loc((0.47,1),p) for p in smooth([(-46,3),(-18,10),(0,16),(18,10),(46,3)])],2.6,GOLD,'both')
    q.fleur(q.loc((1.0,1.0),(-24,24)),1.05); q.line([q.loc((1,1),p) for p in smooth([(-3,80),(-10,32),(-30,12),(-74,3)])],2.6,GOLD,'both')
    q.save(T+'skirt.png')
    # 赤い裏地：内側にもう一枚、裾が尖って下へのぞく
    def lin(u,v):
        th=0.72+(2*np.pi-1.44)*u; k=abs(u-0.5)*2
        zh=np.interp(k,[0,0.10,0.22,0.45,0.60,0.72,0.85,1],[232,246,262,256,242,208,244,268]); z=600+(zh-600)*v; vv=(616-z)/370
        x,y=skirt(th,vv,-12-24*v); return (x,y,z)
    P+=sheet('lining',lin,64,20,'red','reddark',1.2,ol=0.9)
    return P
def collar():
    P=[]
    def c(u,v):   # 首の後ろから前へ、先が外へ開く大きな襟
        th=0.50+(2*np.pi-1.0)*u; k=np.cos(th); fr=np.clip((abs(u-0.5)*2-0.55)/0.45,0,1)
        x0,y0=sect(th,43,24,-32,2.0); zb=np.interp(abs(u-0.5)*2,[0,0.6,1],[782,778,762])
        zt=np.interp(abs(u-0.5)*2,[0,0.5,0.8,0.93,1],[813,814,813,808,800]); w=1-v
        fl=w**1.25*(27+17*fr); r=np.hypot(x0,y0); d=np.array([np.sin(th)*1.0,np.cos(th)*0.75]); 
        x=x0+d[0]*fl+np.sign(np.sin(th))*fr*w*17; y=y0+d[1]*fl-fr*w*4; return (x,y,zb+(zt-zb)*w)
    s=sheet('collar',c,48,12,'collar','collarin',2.0); P+=s
    q=Paint(s[0].grid,NAVY,(2048,512)); q.border(5,'lrt'); q.save(T+'collar.png')
    q=Paint(s[0].grid,RED,(2048,512)); q.border(5.5,'lrt'); q.save(T+'collarin.png')
    # シャツの立ち襟（前が開いて喉が見える）
    def sc(u,v):
        z=np.interp(1-v,[0,1],[772,812]); a=0.10+0.20*(1-v); th=a+(2*np.pi-2*a)*u; x,y=sect(th,26+3*(1-v)+4*v,19+2*(1-v)+3*v,-26,2.0); return (x,y+1,z-3*np.cos(th)*(1-v)-2)
    s=sheet('stand',sc,40,8,'stand','black',1.2); P+=s
    q=Paint(s[0].grid,BLACK,(1024,256)); q.border(3.4,'lrt'); q.save(T+'stand.png')
    # 折り返しの下襟
    for m in (1,-1):
        pts=[(-33,764),(-66,756),(-58,732),(-46,700),(-38,664),(-35,640),(-32,640),(-31,700),(-30,740)]
        V=[]; 
        for x,z in smooth(pts,5): x=-x*m; th=np.arctan2(x,46); p=torso(np.arcsin(np.clip(x/(TW(z)+5),-.98,.98)),z,7.2); V.append((x,p[1]+0.6,z))
        c0=np.mean(V,0); V=np.array(V+[tuple(c0)]); k=len(V)-1; F=[(i,(i+1)%k,k) for i in range(k)]
        if normals(V,F)[:,1].sum()<0: F=[f[::-1] for f in F]
        P.append(Part('lapel',V,F,'navy',None,None,0.8))
        b=np.array(V[:-1]); ln=b[:31]; P+=ribbon('lapel_trim',ln,np.tile([0.0,1,0.1],(len(ln),1)),4.6,1.2,'gold',0.6)
    return P
def shirt():
    s=sheet('shirt',lambda u,v: torso(2*np.pi*u+np.pi,792+(590-792)*v,0.5*np.sin(v*22)*(v>.3)),48,30,'shirt',closed=True)
    q=Paint(s[0].grid,BLACK,(1024,1024)); q.line([(0.5,0.12),(0.5,1)],1.8)
    for v in (0.38,0.60,0.80): q.poly([q.loc((0.5,v),p) for p in [(0,5),(2.6,0),(0,-5),(-2.6,0)]],GOLD)
    q.save(T+'shirt.png'); return s
def leg(m):
    P=tube('leg%d'%m,[(m*26,-3,616,33,40),(m*28,-3,575,34,40),(m*32,-1,520,33,38),(m*38,1,450,29,33),(m*46,4,385,25.5,29),(m*52,5,330,25,28),(m*57,3,280,26,29),(m*62,3,238,29,31),(m*65,3,212,31,32),(m*66,3,196,27,28),(m*67,3,180,24,25)],'pants',26,46,
        wob=lambda u,v:0.035*np.sin(v*46+np.sin(u*6.28)*1.6)*np.clip((v-0.62)/0.15,0,1)+0.02*np.sin(v*24+u*9)*np.clip((v-.3)/.2,0,1)*np.clip((0.7-v)/.1,0,1))
    if m>0:   # 左右で同じ絵を使う
        q=Paint(P[0].grid,BLACK,(1024,2048)); cs=tones(BLACK,(.66,.44,1.30)); F=q.toward((0,1,0),.5); B=q.toward((0,-1,0),.55)
        q.crush(F,.04,3,.24,.13,8,cs,1); q.crush(B,.55,4,.36,.13,9,cs,2); q.crush(F,.60,2,.20,.07,7,cs,3); q.bunch(.70,.93,11,9,cs,4); q.save(T+'pants.png')
    return P
def boots(m):
    P=[]; X=m*67
    sh=tube('shaft%d'%m,[(X,4,186,32,35),(X,4,180,31,34),(X,4,150,27.5,31),(X,4,122,24.5,28),(X,4,98,21.5,24.5),(X+m*1,4,84,22.5,25),(X+m*2,3,72,24,27),(X+m*2,2,55,24,29),(X+m*2,0,38,24,30)],'boot',26,40,wob=lambda u,v:0.03*np.sin(v*52)*np.clip((v-.55)/.1,0,1)*np.clip((.86-v)/.1,0,1)); P+=sh
    q=Paint(sh[0].grid,BROWN,(1024,1024)); q.border(4,'t'); 
    for v in (0.40,0.57): q.line([(u,v) for u in np.linspace(0,1,40)],3.4 if v>.5 else 2.4,GOLD if v>.5 else '#3f2a27')
    q.line([(0.75,0),(0.75,0.6)],1.4,'#3f2a27'); q.save(T+'boot.png')
    # 足：横断面を前後に並べる（かかと→つま先）。わずかに外へ開く
    a=m*0.16; R=lambda p:(X+m*2+p[0]*np.cos(a)+p[1]*np.sin(a), p[1]*np.cos(a)-p[0]*np.sin(a), p[2])
    W=I([(-32,5),(-30,14),(-25,21),(-8,24),(15,25),(40,28),(62,29.5),(80,26),(91,18),(96,9)]); H=I([(-32,30),(-30,48),(-25,56),(-8,62),(12,60),(30,50),(50,40),(70,33),(85,27),(96,17)])
    def up(u,v):
        y=-32+128*v; th=np.pi*(u-0.5); k=np.sign(np.sin(th))*abs(np.sin(th))**0.8; h=max(np.cos(th),0)**0.62; return R((k*W(y),y,11+(H(y)-11)*h))
    s=sheet('foot%d'%m,up,24,34,'foot',out=lambda V:np.stack([V[:,0]*0+X+m*4,V[:,1],V[:,2]*0+10],1)); P+=s
    q=Paint(s[0].grid,BROWN,(512,1024)); q.line([(u,0.70+0.05*np.sin(u*np.pi)) for u in np.linspace(0,1,30)],2.4,GOLD); q.save(T+'foot.png')
    # 靴底
    ys=[-34,-30,-24,0,30,60,80,92,98]; out=[(W(np.clip(y,-32,96))+2.6 if -34<y<98 else 7,y) for y in ys]; ol=smooth([(w,y) for w,y in out],3); ring=ol+[(-w,y) for w,y in ol[::-1]]
    V=[];n=len(ring)
    for z in (0,13): V+=[R((x,y,z if not(z==0 and -4<y<14) else 4)) for x,y in ring]
    F=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))]
    V=np.array(V); c=V.mean(0); 
    if ((V-c)*normals(V,F)).sum()<0: F=[f[::-1] for f in F]
    P.append(Part('sole%d'%m,V,F,'sole',None,None,1.0))
    tr=np.array([R((x*1.0,y,13.2)) for x,y in ring+ring[:1]]); P+=ribbon('welt',tr,tr-np.array([X,20,13]),2.6,1.4,'gold',0.0,True)
    # ベルト3本
    def ring3(z,tilt,rx,ry,y0,bx):
        th=np.linspace(0,2*np.pi,41); p=np.stack([X+m*1+np.sin(th)*rx,y0+np.cos(th)*ry,z+tilt*np.cos(th)],1); nr=np.stack([np.sin(th)/rx,np.cos(th)/ry,0*th],1); o=ribbon('bstrap',p,nr,13,2.6,'strap',0.8,True)
        t=bx; c=(X+m*1+np.sin(t)*(rx+2),y0+np.cos(t)*(ry+2),z+tilt*np.cos(t)); az=U(np.array([np.sin(t),np.cos(t),0])); ax=np.array([az[1],-az[0],0]); return o+boxframe(c,ax,(0,0,1),az,19,18,3.4,2.4)
    P+=ring3(146,0,28,31.5,4,m*0.55); P+=ring3(63,-9,25.5,32.5,6,m*0.6)
    return P
def arm(m):
    P=[]; S=np.array([m*84,-6,752]); E=np.array([m*131,-10,618]); Wr=np.array([m*186,-4,526]); d=U(E-S); e=U(Wr-E)
    # 袖（紺）
    s=tube('sleeve%d'%m,[(*(S+d*0),22,24),(*(S+d*40),20.5,22),(*(S+d*85),18.5,20),(*(S+d*118),18.5,19.5),(*(E+e*2),19,19.5),(*(E+e*16),17,17.5)],'sleeve',22,30,wob=lambda u,v:0.045*np.sin(v*30+np.sin(u*6.28)*2)*np.clip((v-.45)/.2,0,1)); P+=s
    q=Paint(s[0].grid,NAVY,(768,1024)); cs=tones(NAVY,NK); q.crush(q.toward((0,1,0),.72),.70,4,.34,.20,7,cs,5); q.bunch(.38,.98,8,6,cs,6)
    q.line([(0.0,0),(0.0,1)],5); q.line([(1.0,0),(1.0,1)],5); q.save(T+'sleeve.png')
    # 半袖の外袖：肩から広がる
    tl=[(*(S-d*20+np.array([-m*16,0,2])),4,8),(*(S-d*16+np.array([-m*11,0,1])),15,22),(*(S-d*4+np.array([-m*4,0,-1])),22,28),(*(S+d*14),25,29.5),(*(S+d*38),30,31),(*(S+d*62),33,33)]
    s=tube('cap%d'%m,tl,'cap%d'%m,26,22,cap=False); P+=s
    g=s[0]; 
    q=Paint(g.grid,NAVY,(1024,1024)); cs=tones(NAVY,NK); q.crush(q.toward((-m,.35,-.4),.6),.52,4,.30,.36,8,cs,7+m); q.gather(.12,1,11,(.18,.42),cs[:2],8,.011)
    q.border(5,'b'); q.line([(u,0.86) for u in np.linspace(0,1,30)],1.4)
    for u0 in (0.0,1.0) if m>0 else (0.5,): q.fleur((u0,0.80),1.05); 
    if m>0: q.fleur((0.5,2.0),1)
    for u0 in (0.25,0.75): q.line(smooth([(u0-0.02,0.28),(u0,0.55),(u0+0.01,0.94)]),2.4)
    q.save(T+'cap%d.png'%m)
    # 裏（袖口の内側）
    P.append(Part('capin%d'%m,g.v-g.n*1.5,[f[::-1] for f in g.f],'reddark',None,-g.n,0.0))
    # 折り返しの袖口
    c=[(*(E+e*4),24,24),(*(E+e*8),25.5,25.5),(*(E+e*22),25,25),(*(E+e*34),23.5,23.5),(*(E+e*37),20,20)]
    s=tube('cuff%d'%m,c,'cuff',24,14); P+=s
    q=Paint(s[0].grid,CUFF,(512,256)); q.border(9,'t'); q.poly([q.loc((0.0,0.55),p) for p in [(0,11),(3.5,0),(0,-11),(-3.5,0)]],GOLD); q.save(T+'cuff.png')
    # 前腕
    P+=tube('fore%d'%m,[(*(E+e*20),15.5,15.5),(*(E+e*50),14,14),(*(E+e*80),11,11.5),(*(Wr),9.5,10.5)],'skin',18,12)
    P+=glove(m,Wr,e); return P
HAND={}
def glove(m,Wr,e):
    P=[]; 
    P+=tube('band%d'%m,[(*(Wr-e*14),13,14),(*(Wr-e*12),14,15),(*(Wr+e*4),13.5,14.5),(*(Wr+e*6),12.5,13.5)],'black',20,8)
    for k in (-13,5):
        th=np.linspace(0,2*np.pi,31); a=U(np.cross(e,[0,1,0])); b=np.cross(a,e); r=(14.2,15.2) if k<0 else (13.4,14.4)
        p=Wr+e*k+np.outer(np.cos(th)*r[0],a)+np.outer(np.sin(th)*r[1],b); P+=ribbon('bandt',p,p-(Wr+e*k),3.2,1.3,'gold',0.5,True)
    # 手：局所座標 (a=手の甲→外, b=前(親指側), l=指先へ) の距離場
    s=0.8; A=np.arange(-14,16,s); B=np.arange(-26,30,s); L=np.arange(-4,92,s); X,Y,Z=np.meshgrid(A,B,L,indexing='ij'); Q=np.stack([X,Y,Z],-1)
    def cap(p,q,r0,r1):
        p,q=np.array(p,float),np.array(q,float); h=np.clip(((Q-p)@(q-p))/((q-p)@(q-p)),0,1); return np.linalg.norm(Q-p-h[...,None]*(q-p),axis=-1)-(r0+(r1-r0)*h)
    def smin(a,b,k): h=np.clip(0.5+0.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
    palm=cap((0,0,2),(0,0,12),9.5,10.5)
    box=np.stack([np.abs(X-0.5)-3.0,np.abs(Y+0.5)-(7.5+0.16*np.clip(Z,0,42)*0.55),np.abs(Z-25)-15],-1); bx=np.linalg.norm(np.maximum(box,0),axis=-1)+np.minimum(box.max(-1),0)-4.6
    hand=smin(palm,bx,7)
    fing=[((0.5,11.5,40),(-1,12.5,56),(-4,11.5,70),(-7,10,79)),((0.5,4,42),(-1,4.5,60),(-4,4,75),(-7.5,3.2,86)),((0.5,-4,41),(-1,-4.2,58),(-4,-4.2,72),(-7.5,-4,82)),((0.5,-11.3,37),(-1,-12.3,51),(-3.5,-12,62),(-6,-11.2,70))]
    fs=None
    for i,f in enumerate(fing):
        r=[4.7,4.3,3.9,3.1]; r=[k*(0.88 if i==3 else 1) for k in r]
        d=smin(smin(cap(f[0],f[1],r[0],r[1]),cap(f[1],f[2],r[1],r[2]),1.0),cap(f[2],f[3],r[2],r[3]),1.0); fs=d if fs is None else np.minimum(fs,d)
    thb=smin(cap((-1,8,12),(-3,18,28),7,5.4),smin(cap((-3,18,28),(-4,22,42),5.2,4.4),cap((-4,22,42),(-5,22.5,52),4.4,3.4),1.5),3)
    allf=smin(smin(hand,fs,2.2),thb,3.5); 
    v,f=marching((-allf+0.0).astype(np.float32),(A[0],B[0],L[0]),s,0.0); v,f=simplify(v,f,3000)
    glov=(v[:,2]<np.where(v[:,1]>15,40,55-0.6*np.abs(v[:,1]+1)*0.5)); 
    a=U(np.cross(e,[0,1,0]))*1.0; b=np.cross(a,e); b=b if b[1]>0 else -b; out=np.array([m*1.0,0,0]); a=out-e*(out@e); a=U(a-b*(a@b)); r=0.65; a,b=a*np.cos(r)+b*np.sin(r),b*np.cos(r)-a*np.sin(r)
    W3=lambda p:Wr+a*p[0]+b*p[1]+e*p[2]; HAND[m]=dict(Wr=Wr,a=a,b=b,e=e,fing=[[W3(p) for p in f] for f in fing],thumb=[W3(p) for p in ((-1,8,12),(-3,18,28),(-4,22,42),(-5,22.5,52))])   # 骨入れ用
    wv=Wr+np.outer(v[:,0],a)+np.outer(v[:,1],b)+np.outer(v[:,2],e); ff=f; n=normals(wv,ff)
    if ((wv-wv.mean(0))*n).sum()<0: ff=[q[::-1] for q in f]; n=-n
    # 手袋は少し膨らませて段差を作る
    ga=[q for q in ff if glov[list(q)].all()]; sk=[q for q in ff if not glov[list(q)].all()]
    P.append(Part('hand%d'%m,wv,sk,'skin',None,n,0.6)); P.append(Part('glove%d'%m,wv+n*0.9,ga,'black',None,n,0.6))
    for i in range(4):
        c=Wr+a*5.6+b*(9-6*i)+e*36; V=np.array([c+a*0.8]+[c+b*np.cos(t)*1.5+e*np.sin(t)*1.5 for t in np.linspace(0,2*np.pi,7)[:-1]]); F=[(0,1+j,1+(j+1)%6) for j in range(6)]
        if normals(V,F)[0]@a<0: F=[q[::-1] for q in F]
        P.append(Part('stud',V,F,'gold',None,None,0.4))
    return P
def belts():
    P=[]; th=np.linspace(0,2*np.pi,61)
    def ring(z,g,tilt=0,ph=0):
        p=np.array([torso(t,z,g) for t in th]); p[:,2]+=tilt*np.cos(th-ph); n=np.stack([p[:,0]/TW(z)**2,(p[:,1]+3)/42**2,0*th],1); return p,n
    p,n=ring(615,8.5); P+=ribbon('belt',p,n,21,3.2,'strap',0.9,True)
    for k in (9.3,-9.3): P+=ribbon('beltt',p+np.array([0,0,k]),n,1.8,4.0,'gold',0.0,True)
    P+=boxframe((1,53.5,615),(1,0,0),(0,0,1),(0,1,0),32,27,4.6,3)
    # 斜め掛けの2本：右上→左下、左上→右下
    t0=-0.45
    def sz(t):
        a=(t-t0+np.pi)%(2*np.pi)-np.pi; return np.interp(abs(a),[0,0.5,1.2,1.9,2.6,3.15],[607,588,556,549,580,604])
    for a0,a1,g in ((-0.42,3.0,12.5),(0.12,-3.35,14.5)):
        ts=t0+np.linspace(a0,a1,56); pts=[];nr=[]
        for t in ts:
            z=np.interp(t-t0,[-3.35,0,0.12],[0,0,0])+ (sz(t) if (t-t0)*np.sign(a1)>0 else 607+abs(t-t0)*32); x,y=skirt(t,max((616-z)/370,0),g-3); pts.append((x,y,z)); nr.append((np.sin(t),np.cos(t),0.12))
        pts,nr=np.array(pts),np.array(nr); P+=ribbon('sash',pts,nr,15,2.8,'strap',0.9)
        tn=U(np.gradient(pts,axis=0)); sd=U(np.cross(tn,U(nr)))
        for o in (6.4,-6.4): P+=ribbon('sasht',pts+sd*o,nr,1.6,3.5,'gold',0.0)
    x,y=skirt(-0.30,0.05,15); P+=boxframe((x,y,597),U(np.array([1,0,-0.75])),U(np.array([0.75,0,1])),U(np.array([-0.3,1,0.])),17,18,3.4,3)
    # 左太もものベルト
    t=th; p=np.stack([33+np.sin(t)*37,-1+np.cos(t)*40,445+3*np.sin(t)],1); n=np.stack([np.sin(t),np.cos(t),0*t],1); P+=ribbon('thigh',p,n,20,2.6,'strap',0.9,True)
    P+=boxframe((44,39.5,446),U(np.array([1,-0.3,0])),(0,0,1),U(np.array([0.3,1,0])),25,24,4,3)
    return P
def cape():
    P=[]; BR=np.array([44,56,749.])
    fold=lambda u,k,a,ph=0: a*np.sin(u*np.pi*2*k+ph)
    def clear(x,y,z,g):   # コートの裾より必ず g だけ外側に置く
        if z>650: return x,y
        t=np.arctan2(x,y); sx,sy=skirt(t,max(0,(616-z)/370),g); r=np.hypot(sx,sy)/np.hypot(x,y); k=min(1,(650-z)/40); q=1+max(r-1,0)*k; return x*q,y*q
    # 前に垂れる布：ブローチから膝下まで
    def fr(u,v):
        z0=745+8*u; zh=np.interp(u,[0,0.15,0.5,0.8,1],[306,303,296,286,302]); z=z0+(zh-z0)*v
        x=np.interp(v,[0,0.3,0.65,1],[37,40,58,91])+u*np.interp(v,[0,0.12,0.4,0.75,1],[14,30,52,70,78]); y=np.interp(v,[0,0.15,0.4,1],[54,57,57,88])-u**1.4*np.interp(v,[0,.3,1],[8,22,34])+fold(u,1.7,1.5+7*v,0.7)
        x,y=clear(x,y,z,13+7*np.clip(1-abs(z-592)/45,0,1))
        return (x,y,z)
    s=sheet('cape_f',fr,34,34,'capef','reddark',1.8,out=lambda V:V*np.array([1,0,1])); P+=s
    q=Paint(s[0].grid,RED,(1024,2048)); cs=tones(RED,(.76,.55,1.16)); 
    for l,w,sd in (([(.30,0),(.33,.35),(.30,.88)],11,-1),([(.62,0),(.66,.4),(.70,.97)],14,-1),([(.12,.04),(.14,.3),(.12,.6)],7,1),([(.86,.1),(.88,.45),(.92,.9)],11,-1),([(.48,1),(.49,.8),(.47,.55)],9,1)): q.fold(l,w,cs,sd)
    q.border(5.5,'lb'); q.fleur(q.loc((0,1),(36,34)),1.5); q.line([q.loc((0,1),p) for p in smooth([(3,72),(12,34),(34,14),(80,3)])],2.8,GOLD,'both')
    q.save(T+'capef.png')
    def fr2(u,v):   # 上に重なる短い布
        z0=742; zh=np.interp(u,[0,0.4,1],[480,470,432]); z=z0+(zh-z0)*v; k=(745-z)/440
        x=np.interp(v,[0,1],[50,86])+u*np.interp(v,[0,0.2,0.6,1],[8,26,46,58]); _,y,_=fr(np.clip((x-np.interp(k,[0,.3,.65,1],[37,40,58,91]))/np.interp(k,[0,.12,.4,.75,1],[14,30,52,70,78]),0,1),np.clip(k,0,1)); x,y=clear(x,y+5+fold(u,1.2,2.5*v),z,19+7*np.clip(1-abs(z-592)/45,0,1)); return (x,y,z)
    s=sheet('cape_f2',fr2,22,24,'capef2','reddark',1.6,out=lambda V:V*np.array([1,0,1])); P+=s
    q=Paint(s[0].grid,RED,(512,1024)); cs=tones(RED,(.76,.55,1.16)); 
    for l,w,sd in (([(.28,0),(.36,.4),(.42,.9)],9,-1),([(.6,0),(.68,.4),(.76,.95)],10,-1),([(.1,.02),(.14,.25),(.16,.55)],6,1)): q.fold(l,w,cs,sd)
    q.border(5.5,'lb'); q.fleur(q.loc((0,1),(20,24)),0.95); q.save(T+'capef2.png')
    # 肩を包むひだ：ブローチから扇状に広がり、肩を越えて背中へ
    def sh(u,v):   # u: 前の下端→肩の上→背中側, v: ブローチ側→外側
        tip=np.array([np.interp(u,[0,0.2,0.45,0.7,0.85,1],[143,146,134,112,98,66]),np.interp(u,[0,0.2,0.45,0.7,0.85,1],[30,6,-14,-44,-52,-58]),np.interp(u,[0,0.2,0.45,0.7,0.85,1],[664,692,738,770,764,750])])
        r=BR+np.array([4,0,-6+18*u]); mid=(r+tip)/2+np.array([22+8*(1-u),30*(1-u)**0.8+2,12+20*np.sin(np.pi*min(1,u*1.05))])
        p=(1-v)**2*r+2*v*(1-v)*mid+v*v*tip; ff=abs(((u*5.2+0.25*v)%1)-0.5)*2; w=(ff**0.7-0.4)*8.5*np.clip(v*2.2,0,1); return p+w*U(p-np.array([70,-5,715.]))
    s=sheet('cape_s',sh,96,20,'capes','reddark',1.8,out=np.array([70,-10,690.]) if 0 else (lambda V:np.tile([72,-8,700.],(len(V),1)))); P+=s
    q=Paint(s[0].grid,RED,(1024,512)); cs=tones(RED,(.76,.55,1.16))
    for k in range(6):   # ブローチから扇状に広がるひだの谷
        u=.06+k*.17; q.fold([(u+.02,.06),(u+.005,.45),(u-.03,.98 if k%2 else .8)],10 if k%2 else 7,cs,1)
    q.border(5.5,'l'); q.save(T+'capes.png')
    # 外側の縁から腕の上に落ちる布
    def dr(u,v):
        a,b=sh(u*0.72,1.0),None; dn=np.interp(u,[0,0.3,0.6,1],[6,34,70,120])*v; return a+np.array([-3*v+5*np.sin(u*14)*v,-12*v*u,-dn])
    s=sheet('cape_d',dr,30,8,'caped','reddark',1.6,out=lambda V:np.tile([72,-8,690.],(len(V),1))); P+=s
    q=Paint(s[0].grid,RED,(512,256))
    for u in (.1,.3,.47,.68,.86): q.fold([(u,0),(u+.02,.5),(u+.01,1.)],8,cs,1)
    q.border(5.5,'b'); q.save(T+'caped.png')
    # 背中に垂れる布
    def bk(u,v):   # u: 背骨側→外
        x0=np.interp(u,[0,1],[44,112]); z0=np.interp(u,[0,0.4,0.8,1],[752,768,752,728]); zh=np.interp(u,[0,0.08,0.45,0.75,0.9,1],[356,350,322,280,215,180]); z=z0+(zh-z0)*v
        x=x0+np.interp(v,[0,0.4,1],[0,8,10])*(1-u)+u*np.interp(v,[0,0.15,0.5,0.8,1],[0,18,42,76,92]); y=np.interp(v,[0,0.12,0.5,1],[-47,-58,-74,-122])+u**2*np.interp(v,[0,.5,1],[26,22,44])+fold(u,2.2,1.5+8*v,0.2); return (x,y,z)
    s=sheet('cape_b',bk,44,36,'capeb','reddark',1.8,out=lambda V:V*np.array([1,0,1])+np.array([0,0,0])); P+=s
    q=Paint(s[0].grid,RED,(1024,2048)); cs=tones(RED,(.76,.55,1.16)); 
    for l,w,sd in (([(.18,0),(.20,.35),(.17,.85)],11,1),([(.36,0),(.40,.4),(.42,.97)],14,-1),([(.55,0),(.58,.3),(.57,.7)],10,1),([(.74,.02),(.79,.4),(.82,.93)],14,-1),([(.9,.05),(.92,.3),(.93,.6)],8,-1),([(.29,1),(.30,.8),(.28,.58)],9,1),([(.66,1),(.67,.82),(.69,.62)],9,-1)): q.fold(l,w,cs,sd)
    q.border(5.5,'lb'); q.fleur(q.loc((0,1),(38,34)),1.6); q.line([q.loc((0,1),p) for p in smooth([(3,90),(14,40),(40,16),(110,3)])],2.8,GOLD,'both'); q.save(T+'capeb.png')
    # ブローチ：四方に尖る立体の星（表と背中）
    for c,nz,k in ((BR+np.array([0,7,0]),np.array([0.18,1,0.05]),1.0),(np.array([50,-62,750.]),np.array([0.15,-1,0.05]),1.0)):
        nz=U(nz); ax=U(np.cross([0,0,1],nz)); ay=np.cross(nz,ax); R1,R2=21*k,13.2*k
        V=[c+nz*8*k]; 
        for i in range(8):
            t=np.pi/4*i; r=R1 if i%2==0 else R2*1.05; V.append(c+(ax*np.sin(t)+ay*np.cos(t))*r)
        F=[(0,1+i,1+(i+1)%8) for i in range(8)]; fl=normals(np.array(V),F)[0]@nz<0
        for i,f in enumerate(F):   # 面ごとに分けて硬い稜線に
            f=f[::-1] if fl else f; P.append(Part('brooch',np.array([V[j] for j in f]),[(0,1,2)],'goldlit' if i%2==1 else 'gold',None,None,0.0))
        P.append(Part('brooch_b',np.array(V),[f[::-1] if fl else f for f in F],'gold',None,None,1.1))
    return P
def chains():
    P=[]; 
    def ch(pts,w=6.4,off=9): 
        p=path3(pts,40); n=np.stack([p[:,0]*0.012,np.sign(p[:,1])*np.ones(40),0*p[:,0]],1); o=ribbon('chain',p,n,w,2.2,'gold',0.7)
        for i in range(2,38,3):   # 縫い目
            a,b=p[i],p[i+1]; m2=(a+b)/2; nn=U(n[i]); o+=ribbon('stitch',np.array([a+(b-a)*0.05,m2,b-(b-a)*0.05])+nn*2.0,np.tile(nn,(3,1)),1.5,0.5,'golddark',0)
        return o
    P+=ch([(34,60,738),(8,62,722),(-22,58,713),(-40,53,722)]); P+=ch([(36,60,732),(18,62,695),(-8,58,664),(-34,50,647)])
    P+=ch([(52,64,734),(66,68,695),(90,60,672),(110,46,680)]); P+=ch([(44,64,728),(44,64,708),(44,64,692)],6.4)
    P+=ch([(-32,40,765),(-20,52,753),(0,57,750),(18,55,751),(30,56,754)],4.6)
    P+=ch([(54,-66,742),(80,-76,712),(108,-66,694),(128,-44,700)]); P+=ch([(52,-66,738),(74,-80,690),(108,-72,664),(134,-42,672)])
    # 喉元の菱形
    c=np.array([0,60,752.]); V=np.array([c+[0,3,0],c+[0,0,13],c+[8,0,0],c+[0,0,-13],c+[-8,0,0]]); F=[(0,1,2),(0,2,3),(0,3,4),(0,4,1)]
    if normals(V,F)[0][1]<0: F=[f[::-1] for f in F]
    P.append(Part('gem',V,F,'gold',None,None,1.0)); V2=c+(V-c)*0.5+[0,2.2,0]; P.append(Part('gem2',V2,F,'golddark',None,None,0))
    th=np.linspace(0,2*np.pi,13); p=np.stack([-34+7*np.sin(th),51+0*th,646+7*np.cos(th)],1); P+=ribbon('btn',p,np.tile([0,1,0.],(13,1)),4,2.5,'gold',0.6,True)
    return P
def build():
    G=[('torso',shirt()),('coat',coat()),('collar',collar()),('belts',belts()),('cape',cape()),('chains',chains())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boots(m)),('arm%d'%m,arm(m))]
    for g,ps in G:
        for p in ps: p.grp=g   # 骨の割り当てに使う分類
    return [p for _,ps in G for p in ps]
def mats(R,light):
    t=lambda n,mul='#a197ac',th=0.02:R.toon(n,{'tex':T+n+'.png','mul':mul,'th':th},light); M={}
    for n in ('coatup','skirt','collar','sleeve','pants','cap1','cap-1','shirt','stand','cuff'): M[n]=t(n)
    for n in ('capef','capef2','capes','caped','capeb','collarin'): M[n]=t(n,'#a07090')
    for n in ('boot','foot'): M[n]=t(n,'#a08898')
    for n,b,s in (('navy',NAVY,'#1c1a2f'),('black',BLACK,'#1c1922'),('red',RED,'#741530'),('reddark','#8a1a30','#5e1230'),('gold',GOLD,'#b8752c'),('goldlit','#ffe09a','#f0b24c'),('gold_flat','#e0a040','#b8752c'),('golddark','#5a3a22','#3c2620'),('strap','#6a4738','#432c2c'),('brown',BROWN,'#3c2828'),('sole','#4a322e','#2e2024'),('skin','#fbd0ac','#dc9c80')): M[n]=R.toon(n,{'base':b,'shade':s,'th':0.02},light)
    return M
