# テイルズオブハンドのレン：バベルのレン(ren56/body.py)から、短い紺の上着・生成りのシャツ・赤いマフラー・茶のズボンへ。
# 体と衣装。単位は全身三面図のピクセル：x=本人の左+, y=前+, z=靴底から上+
import numpy as np
from cloth import *
CREAM='#efe2c8'; PANTS='#4f3328'; SCARF='#b0222e'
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
    zt,zb=779,622
    def edge(z): return np.interp(z,[600,642,700,740,765,785],[0.36,0.44,0.52,0.52,0.50,0.62])
    def up(u,v):
        z=zt+(zb-zt)*v; a=edge(z); th=a+(2*np.pi-2*a)*u; p=torso(th,z,4.2+1.2*np.sin(v*3.1)); return p
    s=sheet('coat_up',up,72,30,'coatup','red',1.8); P+=s
    q=Paint(s[0].grid,NAVY,(2048,1024)); cs=tones(NAVY,NK)
    for m in (0,1):   # わきから腰と胸へ、帯の上に溜まるしわ
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]; sd=-1 if m else 1
        for l,w in (([(.20,.30),(.15,.40),(.07,.46)],7),([(.21,.36),(.17,.52),(.10,.64)],6),([(.03,.97),(.07,.84),(.13,.74)],7),([(.12,.99),(.15,.88),(.20,.80)],6),([(.24,.99),(.25,.86),(.30,.74)],7),([(.29,.32),(.34,.42),(.40,.46)],7),([(.38,.98),(.39,.86),(.44,.76)],6),([(.28,.42),(.31,.56),(.37,.66)],5)): q.fold(f(l),w,cs,sd)
    q.border(5.5,'lrb')
    for m in (0,1):
        f=lambda l:[(1-u,v) if m else (u,v) for u,v in l]
        q.line(f(smooth([(0.085,0.24),(0.10,0.5),(0.125,0.83)])),2.6,GOLD,'both')           # 脇前の切り替え線
        q.line(f(smooth([(0.42,0.52),(0.425,0.75),(0.41,0.98)])),2.6)                         # 背中の縦線
        q.line(f(smooth([(0.30,0.22),(0.345,0.5),(0.35,0.7),(0.33,1.0)])),2.4)
    q.save(T+'coatup.png')
    return P
def collar():
    P=[]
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
    q=Paint(s[0].grid,CREAM,(1024,1024)); cs=tones(CREAM,(.86,.74,1.06))
    for l,w,sd in (([(.42,.2),(.45,.5),(.43,.85)],6,1),([(.58,.25),(.56,.55),(.58,.9)],6,-1),([(.47,.0),(.5,.1),(.53,.0)],5,1)): q.fold(l,w,cs,sd)
    q.line([(0.5,0.0),(0.5,0.22)],2.2,'#7a5a40')
    q.save(T+'shirt.png'); return s
def leg(m):
    P=tube('leg%d'%m,[(m*26,-3,616,33,40),(m*28,-3,575,34,40),(m*32,-1,520,33,38),(m*38,1,450,29,33),(m*46,4,385,25.5,29),(m*52,5,330,25,28),(m*57,3,280,26,29),(m*62,3,238,29,31),(m*65,3,212,31,32),(m*66,3,196,27,28),(m*67,3,180,24,25)],'pants',26,46,
        wob=lambda u,v:0.035*np.sin(v*46+np.sin(u*6.28)*1.6)*np.clip((v-0.62)/0.15,0,1)+0.02*np.sin(v*24+u*9)*np.clip((v-.3)/.2,0,1)*np.clip((0.7-v)/.1,0,1))
    if m>0:   # 左右で同じ絵を使う
        q=Paint(P[0].grid,PANTS,(1024,2048)); cs=tones(PANTS,(.70,.50,1.25)); F=q.toward((0,1,0),.5); B=q.toward((0,-1,0),.55)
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
    # 折り返しの袖口
    c=[(*(E+e*4),24,24),(*(E+e*8),25.5,25.5),(*(E+e*22),25,25),(*(E+e*34),23.5,23.5),(*(E+e*37),20,20)]
    s=tube('cuff%d'%m,c,'cuff',24,14); P+=s
    q=Paint(s[0].grid,CREAM,(512,256)); cs=tones(CREAM,(.86,.74,1.06)); q.line([(u,0.5) for u in np.linspace(0,1,20)],3,cs[0]); q.save(T+'cuff.png')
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
    p,n=ring(612,8.5); P+=ribbon('belt',p,n,19,3.2,'strap',0.9,True)
    P+=boxframe((1,53.5,612),(1,0,0),(0,0,1),(0,1,0),28,24,4.6,3)
    return P
def scarf():
    """赤いマフラー：首に厚く巻き、結び目から前へ1本、左肩から背中へ長く1本"""
    P=[]
    def wrap(u,v):
        th=2*np.pi*u; z=762+44*v; b=np.sin(np.pi*v)**.7; k=1+.05*np.sin(th*4+v*5)+.03*np.sin(th*9)
        rx=(44+10*b)*k; ry=(37+10*b)*k; return np.array([np.sin(th)*rx,-6+np.cos(th)*ry+6*(np.cos(th)>0)*(1-v),z],float)
    s=sheet('scarf_w',wrap,48,14,'scarfw',closed=True); P+=s
    q=Paint(s[0].grid,SCARF,(1024,512)); cs=tones(SCARF,(.72,.52,1.18))
    for k in range(7): u=k/7+.03; q.fold([(u,0),(u+.04,.5),(u+.02,1)],9,cs,1 if k%2 else -1)
    q.save(T+'scarfw.png')
    # 前に垂れる短い房（本人の右胸）
    def ft(u,v):   # 結び目で細く締まり、下へ広がりながら波打つ
        w=(24+16*v)*(1-.25*np.exp(-(v/.12)**2)); a=.55*np.sin(v*2.4); k=(u-.5)*w; r=(3+5*v)*np.sin(u*9.4+v*2.5)
        z=768-152*v-5*np.sin(u*3.14)*v; y0=np.interp(z,[610,700,770],[50,60,64])+8+5*np.sin(v*5)*v; return (-24-12*v+5*np.sin(v*4)+k*np.cos(a)-r*np.sin(a),y0+abs(k)*np.sin(a)*(1 if k>0 else .35)+r*np.cos(a),z)
    s=sheet('scarf_f',ft,20,20,'scarff','reddark',1.6,out=lambda V:V*np.array([1,0,1])); P+=s
    q=Paint(s[0].grid,SCARF,(256,512)); cs=tones(SCARF,(.72,.52,1.18)); q.fold([(.5,0),(.45,.5),(.55,1)],7,cs,1); q.border(4,'b','#7a1420'); q.save(T+'scarff.png')
    # 左肩から背中へ流れる長い房
    def bt(u,v):   # 肩で束ねられ、背中の途中で半ばひねれて、裾が広がる
        z=np.interp(v,[0,.15,1],[782,770,498])-9*np.sin(u*3.14)*v; w=np.interp(v,[0,.15,.5,1],[26,30,44,66]); a=-np.interp(v,[0,.2,.55,1],[0,.1,.62,.95])
        k=(u-.5)*w; r=np.interp(v,[0,.2,1],[2,4,9.5])*np.sin(u*11+v*3.2)
        x0=np.interp(v,[0,.15,.5,1],[34,46,50,50])+7*np.sin(v*5.2)*v; y0=np.interp(v,[0,.15,.4,1],[-38,-53,-68,-92])-9*np.sin(v*6.0)*v
        return (x0+k*np.cos(a)-r*np.sin(a),y0+k*np.sin(a)+r*np.cos(a),z)
    s=sheet('scarf_b',bt,24,34,'scarfb','reddark',1.6,out=lambda V:V*np.array([1,0,1])); P+=s
    q=Paint(s[0].grid,SCARF,(256,1024)); cs=tones(SCARF,(.72,.52,1.18)); q.fold([(.4,0),(.5,.5),(.45,1)],7,cs,-1); q.fold([(.7,.2),(.75,.6),(.7,1)],5,cs,1); q.border(4,'b','#7a1420'); q.save(T+'scarfb.png')
    return P
def build():
    G=[('torso',shirt()),('coat',coat()),('collar',collar()),('belts',belts()),('scarf',scarf())]
    for m in (1,-1): G+=[('leg%d'%m,leg(m)),('boot%d'%m,boots(m)),('arm%d'%m,arm(m))]
    for g,ps in G:
        for p in ps: p.grp=g   # 骨の割り当てに使う分類
    return [p for _,ps in G for p in ps]
def mats(R,light):
    t=lambda n,mul='#a197ac',th=0.02:R.toon(n,{'tex':T+n+'.png','mul':mul,'th':th},light); M={}
    for n in ('coatup','sleeve','pants','shirt','cuff'): M[n]=t(n)
    for n in ('scarfw','scarff','scarfb'): M[n]=t(n,'#a07090')
    for n in ('boot','foot'): M[n]=t(n,'#a08898')
    for n,b,s in (('navy',NAVY,'#1c1a2f'),('black',BLACK,'#1c1922'),('red',RED,'#741530'),('reddark','#8a1a30','#5e1230'),('creamsh','#d8c8a8','#a8957c'),('gold',GOLD,'#b8752c'),('goldlit','#ffe09a','#f0b24c'),('gold_flat','#e0a040','#b8752c'),('golddark','#5a3a22','#3c2620'),('strap','#6a4738','#432c2c'),('brown',BROWN,'#3c2828'),('sole','#4a322e','#2e2024'),('skin','#fbd0ac','#dc9c80')): M[n]=R.toon(n,{'base':b,'shade':s,'th':0.02},light)
    return M
