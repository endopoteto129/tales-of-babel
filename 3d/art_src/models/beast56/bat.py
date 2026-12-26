# コウモリ：設定画の四面図（tripo_src/bat_*.png）から起こす。x=px-836, z=920-py（正面図の画素）, y=590-px（左図）
from shape import *
from cloth import ribbon
from PIL import Image,ImageDraw,ImageFilter
PUR='#453259'; DPUR='#2b1f42'; GOLD='#dd9f42'; DGOLD='#bd7a35'; RG=np.random.default_rng(5)
X=lambda px:px-836.; Zp=lambda py:920.-py
def bez(pts,n=40): return path3([(X(a),0,Zp(b)) for a,b in pts],n)
# 翼の骨組み（正面図の左側の翼をそのまま写し取り、左右に写す）
F1=[(492,128),(400,165),(300,238),(212,345),(150,470),(116,590),(128,688)]
F2=[(498,140),(455,250),(425,370),(405,500),(400,590),(405,657)]
ARM=[(500,132),(530,205),(560,285),(592,345)]; F3=[(588,356),(594,430),(604,540),(612,610),(624,661)]
UP=[(592,345),(660,358),(740,362)]
def wy(x): return -26-0.075*np.maximum(np.abs(x)-80,0)
def body():
    b=Body()
    b.add([(0,42,560,62,56),(0,30,500,68,66),(0,-6,430,64,64),(0,-30,360,58,54),(0,-40,310,48,40)],16)
    b.add([(0,62,520,48,66),(0,74,455,46,60),(0,48,370,40,46)],22)                                  # 胸のふくらみ
    b.add([(0,48,580,50,46),(0,72,640,54,52)],16)
    b.add([(0,82,684,68,72),(0,94,660,64,54)],14); b.add([(0,120,640,42,38),(0,166,626,26,24),(0,188,624,15,16)],16)   # 頭と鼻先
    b.add([(0,128,612,34,22),(0,164,606,20,14)],10)
    for m in (1,-1):
        b.add([(m*50,-34,360,36,50),(m*64,-46,310,40,48),(m*66,-42,262,32,36),(m*63,-38,228,21,26)],14)
        b.add([(m*63,-44,206,26,27),(m*61,-36,170,18,20),(m*61,-34,140,17,19)],12); b.add([(m*61,-32,118,24,25),(m*61,-22,100,25,22)],10)
        for o,yy in ((-27,-6),(0,8),(27,-6)): b.add([(m*61+o*.55,-20,104,12,13),(m*61+o,yy,86,11,13),(m*61+o*1.1,yy+7,72,10,11)],6)
        b.add([(m*44,8,540,34,36),(m*92,-20,556,24,26)],16)   # 翼の付け根
    return b
def paint():
    k=2; W,H=836,720; im=Image.new('RGB',(W*k,H*k),'#6e4f78'); d=ImageDraw.Draw(im); q=lambda P:[(x*k,y*k) for x,y in P]; pl=lambda P,c:d.polygon(q(P),fill=c)
    c2=lambda P,n=40:[(p[0]+836,920-p[2]) for p in bez(P,n)]
    # 膜：上は暗く、下は明るい。くっきりした面の塗り分け
    pl([(490,130),(100,700),(836,720),(836,300)],'#855a7d'); pl([(490,130),(300,240),(150,470),(120,600),(230,430),(320,380),(400,470),(405,560),(440,470),(500,330),(575,420),(605,600),(640,430),(700,500),(760,560),(836,560),(836,300)],'#6c4c74')
    pl([(490,130),(300,240),(200,380),(330,270),(400,215),(395,300),(450,270),(500,160),(510,300),(560,330),(590,520),(625,410),(660,490),(700,440),(740,520),(836,560),(836,300)],'#563e63')
    for l in ([(505,170),(500,300),(470,460),(450,545)],[(470,170),(340,340),(300,480)],[(420,190),(260,370),(180,510)],[(583,380),(592,470),(608,600)],[(720,420),(660,500),(630,600)]): d.line(q(c2(l)),fill='#4b3558',width=3*k)
    def glow(P,w):
        for g,c in ((8,'#9c5560'),(4,'#e8965a'),(0,'#ffe19a')):
            l=c2(P,60)
            for i,(x,y) in enumerate(l): t=i/59; r=(w*np.sin(np.pi*min(1,max(0,t)))**.7+g*.55+.6)*k/2; d.ellipse([x*k-r,y*k-r,x*k+r,y*k+r],fill=c)
    for P,w in (([(236,406),(280,365),(330,354),(375,385),(397,440),(400,468)],7),([(434,280),(420,320),(376,356)],8),([(455,272),(452,310),(470,372)],8),([(418,470),(436,408),(475,373),(515,380)],7),([(356,298),(335,335),(307,352)],6),([(376,356),(405,372),(410,398)],6),([(434,345),(448,369),(424,396)],6),([(420,348),(405,366)],5)): glow(P,w)
    # 骨（同じ絵を立体の骨にも貼る）
    d.line(q(c2(F1)),fill='#5a4169',width=30*k); d.line(q(c2(F2)),fill='#5a4169',width=17*k)
    l=c2(F1); d.line(q([(x-9,y-9) for x,y in l]),fill='#f6b25e',width=14*k)
    d.line(q(c2([(446,262),(425,370),(406,500),(400,600)])),fill='#f7bd6a',width=6*k)
    a=c2(ARM[:3]+[(620,310),(680,335),(760,345)]); d.line(q(a+[(836,345)]),fill='#5a4169',width=60*k); d.line(q([(x+15,y-9) for x,y in a]),fill='#f6b25e',width=11*k); d.ellipse([468*k,80*k,524*k,140*k],fill='#5a4169')
    im=im.point(lambda v:int(v*.86)); im.save('/tmp/bat_wing.png')
    im=Image.new('RGB',(256,512),PUR); d=ImageDraw.Draw(im); s=lambda P:[(x*256,y*512) for x,y in P]   # 耳の内側 u=0が内側の縁, v=上
    d.polygon(s([(0,0),(.09,0),(.09,1),(0,1)]),fill='#f6b25e'); d.polygon(s([(.62,.05),(.40,.25),(.30,.5),(.32,.75),(.45,.97),(.85,.93),(.95,.7),(.96,.4),(.80,.1)]),fill='#df8f94'); d.polygon(s([(.62,.05),(.40,.25),(.30,.5),(.32,.75),(.45,.97),(.48,.7),(.50,.45),(.62,.2)]),fill='#b9637a')
    im.save('/tmp/bat_ear.png')
    for n,b,c in (('tuft',PUR,'#4d3a5d'),('gold',GOLD,'#bd7c30'),('dgold',DGOLD,'#8c4f28')):
        im=Image.new('RGB',(128,256),b); d=ImageDraw.Draw(im)
        for x0,x1,y1,w in ((14,40,150,14),(52,60,96,9),(92,76,186,17),(120,96,120,11)): d.polygon([(x0-w/2,0),(x0+w/2,0),(x1,y1)],fill=c)
        im.save('/tmp/bat_%s.png'%n)
def wing(m):
    P=[]; mir=lambda V:V*np.array([-m,1,1])+np.array([0,0,0])   # 元は x<0 の側
    n=22; lin=np.linspace(0,1,n+1); f1,f2=bez(F1,n+1),bez(F2,n+1); f3=np.concatenate([bez(ARM,n//2+1),bez(F3,n-n//2)]); up=bez([(592,342),(660,356),(748,372)],n+1); f3b=bez(F3,n+1); bd=bez([(748,372),(752,450),(752,500)],n+1)
    def coons(a,b,arc,top=None):
        V=np.zeros((n+1,n+1,3)); q=bez(arc,n+1)
        for i,u in enumerate(lin):
            L=(1-u)*a+u*b; L=L+(lin**2.2)[:,None]*(q[i]-((1-u)*a[-1]+u*b[-1]))
            if top is not None: L=L+((1-lin)**2.2)[:,None]*(top[i]-((1-u)*a[0]+u*b[0]))
            V[i]=L; V[i,:,1]=wy(L[:,0])-11*np.sin(np.pi*u)*np.sin(np.pi*np.clip(lin,0,1)*.9)
        return V
    for V in (coons(f1,f2,[(128,680),(140,560),(200,508),(268,487),(335,505),(385,570),(404,650)]),coons(f2,f3,[(404,650),(415,590),(455,548),(500,535),(550,552),(595,605),(624,655)]),coons(f3b,bd,[(624,655),(632,605),(660,560),(707,536),(735,515),(752,500)],up)):
        G=V.reshape(-1,3); F=[(i*(n+1)+j,(i+1)*(n+1)+j,(i+1)*(n+1)+j+1,i*(n+1)+j+1) for i in range(n) for j in range(n)]; uv=np.stack([(G[:,0]+836)/836,1-(920-G[:,2])/720],1)
        for s in (1,-1):
            q=mir(G+np.array([0,1.2*s,0])); f=F; nn=normals(q,f)
            if nn[:,1].sum()*s<0: f=[g[::-1] for g in f]; nn=normals(q,f)
            P.append(Part('membrane',q,f,'wing',uv,nn,.7))
    b=Body(); y=lambda p:wy(p[0]); ch=lambda pts,r,N,dy=0:[(p[0],y(p)+dy,p[2],a,a) for p,a in zip(bez(pts,N),np.interp(np.linspace(0,1,N),np.linspace(0,1,len(r)),r))]
    b.add(ch(F1,[13,14,13,11,9,7,1.5],14),3); b.add(ch(F2,[9,8.5,7,6,5,2.6],9),3); b.add(ch(ARM,[13,14,16,19],6),8); b.add(ch(UP,[19,21,27],4),8); b.add(ch(F3,[8,4,3.5,3,2.4],6),3); b.add([(X(496),y((X(496),))+2,Zp(112),23,23),(X(494),y((X(494),))+2,Zp(124),24,24)],8)
    v,f,nn=b.mesh(3.6,.4); uv=np.stack([(v[:,0]+836)/836,1-(920-v[:,2])/720],1); v2=mir(v); n2=nn*np.array([-m,1,1]); f=f if m<0 else [g[::-1] for g in f]; P.append(Part('wbone',v2,f,'wing',uv,n2,1.0))
    p=bez([(510,98),(516,76),(536,70),(558,78),(565,95)],5); p[:,1]=wy(p[:,0])+2; P.append(tuft(mir(p),(0,1,0),21,'claw',th=.5,n=12,wide=.15,ol=.7,name='claw'))
    for q in P: q.grp='wing%d'%m
    return P
def ear(m):
    n,k=20,10; t=np.linspace(0,1,n+1); I=np.array([[np.interp(a,[0,.12,.35,.6,.8,1],c) for c in ([-30,-37,-52,-88,-122,-144],[96,96,90,58,4,-62],[718,752,800,840,876,903])] for a in t]); O=np.array([[np.interp(a,[0,.12,.35,.6,.8,1],c) for c in ([-70,-108,-150,-162,-157,-144],[34,2,-30,-46,-54,-62],[684,694,740,800,850,903])] for a in t])
    I=path3([tuple(p) for p in I[::4]],n+1); O=path3([tuple(p) for p in O[::4]],n+1); V=[];uv=[]
    for i in range(n+1):
        w=O[i]-I[i]; L=np.linalg.norm(w); bk=U(np.array([.55,-1,.1])) if L>0 else np.zeros(3)
        for j in range(k+1): s=j/k; V.append(I[i]+w*s+bk*L*.26*np.sin(np.pi*s)); uv.append((s,t[i]))
    V=np.array(V)*np.array([-m,1,1]); F=[(i*(k+1)+j,(i+1)*(k+1)+j,(i+1)*(k+1)+j+1,i*(k+1)+j+1) for i in range(n) for j in range(k)]; fw=np.array([0,1.,0]); P=[]
    for s,mt in ((1,'ear'),(-1,'pur')):
        f=F; nn=normals(V,f)
        if (nn@fw).sum()*s<0: f=[g[::-1] for g in f]; nn=normals(V,f)
        P.append(Part('ear',V+nn*(1.2 if s>0 else 3.0),f,mt,np.array(uv),nn,1.0))
    for a,b in (((-72,40,712),(-104,52,760)),((-74,34,700),(-102,44,722)),((-72,30,690),(-90,36,701))):
        a,b=[np.array(q,float)*np.array([-m,1,1]) for q in (a,b)]; P.append(tuft([a,(a+b)/2+np.array([0,8,0]),b],(0,1,0),24,'fluff',th=.3,ol=.6))
    for q in P: q.grp='ear%d'%m
    return P
def parts():
    paint(); b=body(); v,f,n=b.mesh(3.8,.36); P=[Part('body',v,f,'pur',None,n,1.0)]
    def T(path,up,w,mat,g,**k):
        if mat in ('gold','dgold') and w>40:   # 細い毛束2本に割る（花びらや葉に見せない）
            q=np.array(path,float); e=U(q[-1]-q[0]); s=U(np.cross(e,np.array(up,float))); L=np.linalg.norm(q[-1]-q[0]); z=np.linspace(0,1,len(q))[:,None]; m=1 if RG.random()<.5 else -1
            for a in (tuft(q+s*m*w*(.20-.10*z)+e*L*.14*z**2-s*m*L*.10*z**2.5,up,w*.64,mat,n=8,wide=.30,th=.26),tuft(q-s*m*w*(.24+.12*z)-e*L*.12*z-s*m*L*.07*z**2,up,w*.54,mat,n=8,wide=.30,th=.26)): a.grp=g; P.append(a)
            return
        q=tuft(path,up,w,mat,**k); q.grp=g; P.append(q)
    def ring(z,yc,a0,a1,m,L,w,mat,g,out,dn,jit=.16):   # 高さzの輪に沿って房を並べる。a=0が正面
        for j in range(m):
            a=np.radians(a0+(a1-a0)*(j+.5)/m)+RG.uniform(-jit,jit); d=np.array([np.sin(a),np.cos(a),0]); p,_=b.hit((d[0]*230,yc+d[1]*230,z),-d); l=L*RG.uniform(.85,1.12); s0=p-d*9; T([s0,s0+d*l*out*.8-np.array([0,0,l*dn*.45]),s0+d*l*out-np.array([0,0,l*dn])],d,w*RG.uniform(.9,1.1),mat,g)
    # 胸の金の毛：下の段から重ねる
    for z,m,s,L,mt,out in ((336,3,40,150,'dgold',.16),(388,4,58,170,'dgold',.30),(438,5,66,178,'dgold',.42),(494,6,74,180,'gold',.52),(546,7,84,165,'gold',.62),(590,8,116,132,'gold',.76)): ring(z,30,-s,s,m,L,60 if z<590 else 50,mt,'Hips' if z<420 else 'Chest',out,.98)
    ring(566,30,130,230,6,100,44,'gold','Chest',.30,.95); ring(530,20,150,210,4,92,40,'gold','Chest',.22,.98)   # 背中の金
    ring(600,40,120,240,8,84,42,'tuft','Head',.55,.8); ring(640,60,115,245,8,84,42,'tuft','Head',.75,.55); ring(676,70,130,230,6,74,38,'tuft','Head',.85,.3)
    # 頬
    for m in (1,-1):
        for x,y,z,x1,y1,z1,w,mt in ((54,66,690,148,18,684,36,'tuft'),(56,72,664,149,24,639,42,'tuft'),(54,82,640,100,56,612,36,'tuft'),(52,60,618,138,40,604,34,'gold'),(56,58,600,146,34,572,38,'gold')): a=np.array([m*x,y,z],float); c=np.array([m*x1,y1,z1],float); T([a,(a+c)/2+np.array([0,6,-7]),c],(0,.8,.6),w,mt,'Head')
        for y,z,L,mt in ((-74,330,84,'dgold'),(-60,372,84,'gold'),(-40,300,72,'dgold'),(-84,300,70,'dgold')): p,_=b.hit((m*200,y,z),(-m,0,0)); d=U(np.array([m*.42,-.55,-.8])); T([p-d*10,p+d*L*.5+np.array([m*5,0,0]),p+d*L],(m,-.4,0),36,mt,'Hips')
    for x,z,L,w in ((0,716,78,34),(-19,712,54,24),(19,712,54,24)): p,_=b.hit((x,90,860),(0,0,-1)); T([p+np.array([0,10,-14]),p+np.array([x*.1,4,L*.4]),p+np.array([x*.1,-8,L])],(0,1,.3),w,'gold','Head')
    T([(0,-70,320),(0,-92,280),(0,-98,220)],(0,-1,0),40,'dgold','Hips')
    # 顔：正面図の画素をそのまま面に貼る
    ht=lambda px,py,h:(lambda r:r[0]+np.array([0,1.,0])*h)(b.hit((X(px),320,Zp(py)),(0,-1,0)))
    def poly(q,mat,h,m):
        q=np.array(q,float); c=q.mean(0); r=[c]+[c+(p-c)*.5 for p in q]+list(q); V=np.array([ht(a,e,h) for a,e in r]); k=len(q); F=[(0,1+i,1+(i+1)%k) for i in range(k)]+[(1+i,1+k+i,1+k+(i+1)%k,1+(i+1)%k) for i in range(k)]
        if m>0: V=V*np.array([-1,1,1])
        if normals(V,F)[:,1].sum()<0: F=[g[::-1] for g in F]
        p=Part('eye',V,F,mat,None,None,0.0); p.grp='Head'; P.append(p)
    poly([(836,238),(829,215),(822,198),(823,186),(836,181),(849,186),(850,198),(843,215)],'goldf',1.2,-1)
    for m in (1,-1):
        poly([(815,196),(823,203),(826,217),(819,211)],'goldf',1.0,m); poly([(799,226),(811,228),(821,240),(822,257),(812,252),(803,240)],'brow',.9,m)
        poly([(773,235),(793,240),(808,254),(817,276),(808,276),(795,273),(784,262)],'dark',1.4,m); poly([(784,246),(795,246),(807,256),(814,272),(804,274),(793,270),(785,259)],'eye',2.4,m); poly([(800,252),(803,252),(804,262),(802,269),(799,260)],'dark',3.4,m); poly([(794,254),(799,253),(799,258),(796,259)],'white',4.2,m)
        l=np.array([ht(a,e,.8) for a,e in ((836,309),(828,313),(818,313),(808,308),(800,297))])*np.array([-m,1,1]); P+=[setattr(q,'grp','Head') or q for q in ribbon('mouth',l,np.tile([0,1.,0],(5,1)),2.4,.9,'dark',0.0)]
        a=ht(817,312,0)*np.array([-m,1,1]); T([a,a+np.array([0,2,-6]),a+np.array([0,1,-13])],(0,1,0),9,'white','Head',th=.5,ol=.4,n=6,wide=.1)
    nb=Body().add([(5,204,630,8,7),(-5,204,630,8,7)],5); v,f,n=nb.mesh(1.6,.6); q=Part('nose',v,f,'dark',None,n,.5); q.grp='Head'; P.append(q)
    for m in (1,-1):
        P+=wing(m)+ear(m)
        for o,yy in ((-27,-6),(0,8),(27,-6)): c=np.array([m*61+o*1.1,yy+8,72.]); q=tuft([c+np.array([0,2,8]),c+np.array([0,14,-8]),c+np.array([0,12,-32]),c+np.array([0,2,-54])],(0,1,.2),19,'claw',th=.5,n=10,wide=.2,ol=.7,name='claw'); q.grp='foot%d'%m; P.append(q)
    for p in P:
        if not hasattr(p,'grp'): p.grp='skin'
    return P
def specs():
    S={n:{'tex':'/tmp/bat_%s.png'%n,'mul':m,'th':t,'kind':0.2 if n=='wing' else 0.0} for n,m,t in (('wing','#75689c',-.35),('ear','#a87f92',.0),('tuft','#655c8e',.12),('gold','#b9785a',.12),('dgold','#b88468',.05))}
    for n,b,s in (('pur',PUR,DPUR),('goldf',GOLD,'#c98a5c'),('brow','#7a5c84','#5c4468'),('dark','#1d1628','#15101e'),('eye','#ffbf3c','#e08c28'),('white','#fffaf0','#e8d8cc'),('fluff','#d8c2b8','#a88f90'),('claw','#ecdcc4','#a8937f')): S[n]={'base':b,'shade':s,'th':.02}
    return S
SC=2.45/1416; NAME='bat'; AOK=(6.,90.); SZ={'wing':(1340,1154)}
BONES=[('Root',None,(0,0,0)),('Hips','Root',(0,-30,400)),('Chest','Hips',(0,0,470)),('Head','Chest',(0,40,600))]; LEG={}
for m,s in ((1,'L'),(-1,'R')): BONES+=[('Ear'+s,'Head',(m*55,60,700)),('W1'+s,'Chest',(m*85,-26,560)),('W2'+s,'W1'+s,(m*330,-44,600)),('W3'+s,'W2'+s,(m*520,-58,560)),('Leg'+s,'Hips',(m*62,-44,320)),('Shin'+s,'Leg'+s,(m*63,-40,216)),('Foot'+s,'Shin'+s,(m*61,-32,120))]
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def weight(p,bi):
    V=p.v; W=np.zeros((len(V),len(bi))); g=p.grp; side='L' if g[-1]=='1' and g[-2:]!='-1' else 'R'
    if g in ('Head','Hips','Chest'): W[:,bi[g]]=1; return W
    if g[:3]=='ear': W[:,bi['Ear'+side]]=1; return W
    if g[:4]=='foot': W[:,bi['Foot'+side]]=1; return W
    if g[:4]=='wing':
        x=np.abs(V[:,0]); a,b,c=ss(70,150,x),ss(270,400,x),ss(450,600,x); W[:,bi['Chest']]=1-a; W[:,bi['W1'+side]]=a*(1-b); W[:,bi['W2'+side]]=b*(1-c); W[:,bi['W3'+side]]=c; return W
    h=ss(575,615,V[:,2]); c=ss(390,470,V[:,2])*(1-h); W[:,bi['Head']]=h; W[:,bi['Chest']]=c; r=1-h-c
    for m,s in ((1,'L'),(-1,'R')):
        q=ss(8,40,m*V[:,0])*ss(370,290,V[:,2])*r; k=ss(236,196,V[:,2]); a=ss(136,108,V[:,2]); W[:,bi['Leg'+s]]=q*(1-k); W[:,bi['Shin'+s]]=q*k*(1-a); W[:,bi['Foot'+s]]=q*a
    W[:,bi['Hips']]=np.maximum(0,1-W.sum(1)); return W
def pose(root=(0,0,0),tilt=20,head=0,yaw=0,flap=(0,0,0),pitch=38,sweep=0,legs=(30,45,20),ears=0,roll=0):   # 角度は度。flap=(肩,ひじ先,翼端)の上げ
    P={'root':root,'Hips':(tilt,0,roll),'Head':(head-tilt*.8,yaw,0)}
    for m,s in ((1,'L'),(-1,'R')): P.update({'W1'+s:(pitch,m*sweep,m*flap[0]),'W2'+s:(0,m*sweep*.6,m*flap[1]),'W3'+s:(0,m*sweep*.5,m*flap[2]),'Ear'+s:(-ears,0,m*-ears*.3),'Leg'+s:(legs[0]+m*4,0,0),'Shin'+s:(legs[1],0,0),'Foot'+s:(legs[2],0,0)})
    return P
def clips():
    S=np.sin; O={}
    def fly(T,amp,n=14,**k):
        q=[]
        for i in range(n+1): a=2*np.pi*i/n; q.append((T*i/n,pose(root=(0,0,-26*S(a)),flap=(4+amp*S(a+1.57),amp*.55*S(a+.75),amp*.5*S(a+.1)),pitch=38+12*S(a),head=3*S(a-.5),ears=4+5*S(a-.8),legs=(30+5*S(a-.6),45+6*S(a-1),20),**k)))
        return (T,q)
    O['idle']=fly(.62,34); O['walk']=fly(.46,40,tilt=38)
    w=pose(root=(0,-50,60),tilt=-8,head=16,flap=(48,22,18),pitch=20,sweep=-22,legs=(-20,70,30),ears=22); O['windup']=(.42,[(0,O['idle'][1][0][1]),(.2,w),(.42,dict(w,root=(0,-66,74)))])
    d=pose(root=(0,120,-70),tilt=52,head=-8,flap=(-26,-20,-14),pitch=52,sweep=26,legs=(-62,24,-30),ears=30); O['attack']=(.62,[(0,w),(.12,d),(.3,dict(d,root=(0,130,-60))),(.62,O['idle'][1][0][1])])
    h=pose(root=(0,-60,10),tilt=-26,head=26,yaw=18,flap=(22,-34,-26),pitch=10,sweep=20,legs=(-34,20,30),ears=34,roll=10); O['hurt']=(.4,[(0,O['idle'][1][0][1]),(.07,h),(.2,h),(.4,O['idle'][1][0][1])])
    return O
VIEWS=((90,(0,0,470),980,(1000,500)),(0,(0,0,470),980,(500*2,500)),(180,(0,0,470),980,(1000,500)),(35,(0,0,470),1000,(1000,500)),(0,(0,80,680),440,(500,500)),(40,(0,80,680),440,(500,500)))
