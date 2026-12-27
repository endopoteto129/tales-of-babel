# ゴーレム：設定画（tripo_src/golem_*.png）から起こす。x=px-600, z=1262-py（正面図の画素）, y=奥行き
from shape import *
from PIL import Image,ImageDraw,ImageFilter
RG=np.random.default_rng(11); P=[]
Q=lambda px,py,y=0.:np.array([px-600.,y,1262.-py])
def paint():
    r=np.random.default_rng(3)
    for k in range(3):   # 石：大きな割れ目と、面ごとのわずかな色の差
        W=512; im=Image.new('RGB',(W,W),'#bfa27f'); d=ImageDraw.Draw(im); n=20; pt=r.uniform(0,W,(n+k*2,2)); yy,xx=np.mgrid[0:W,0:W]; D=np.stack([np.hypot((np.abs(xx-a)+0)%W if 0 else np.minimum(np.abs(xx-a),W-np.abs(xx-a)),(yy-b)) for a,b in pt]); s=np.sort(D,0); O=np.argsort(D,0)[:2]; id_=O[0]; gap=np.abs(pt[O[0]]-pt[O[1]]); gap=np.minimum(gap,W-gap); gap=np.hypot(gap[...,0],gap[...,1])
        col=np.array([[190,163,130],[203,176,141],[176,149,118],[196,170,136]])[id_%4].astype(float); w=2.2+1.3*np.sin(xx*.03+k)*np.sin(yy*.041); e=(s[1]**2-s[0]**2)/(2*np.maximum(gap,8)); col[e<w]=(52,46,66); hi=(e>=w)&(e<w+3); col[hi]=(224,200,164)
        col=col*[1.0,.985,.95]; im=Image.fromarray(col.clip(0,255).astype(np.uint8)); d=ImageDraw.Draw(im)
        for _ in range(16): x,y=r.uniform(0,W,2); d.line([(x,y),(x+r.uniform(-14,14),y+r.uniform(6,24))],fill='#8a6f5c',width=2)
        im.save('/tmp/go_stone%d.png'%k)
    W,H=1024,128; im=Image.new('RGB',(W,H),'#1c6f6c'); g=Image.new('RGB',(W,H),0); d=ImageDraw.Draw(im); m=Image.new('L',(W,H),0); q=ImageDraw.Draw(m)
    for i in range(12):
        c=W*(i+.5)/12; a=26
        if i%6==0: q.polygon([(c,24),(c+34,64),(c,104),(c-34,64)],outline=255,width=8); q.ellipse([c-6,58,c+6,70],fill=255)
        else:
            t=i%4; q.line([[(c-a,38),(c+a,38),(c+a,90),(c-a,90),(c-a,38)],[(c+a,38),(c-a,46),(c-a,88),(c+a,88),(c+a,62)],[(c-a,88),(c-a,40),(c+a,40),(c+a,88)],[(c-a,40),(c+a-8,40),(c+a,64),(c+a-8,90),(c-a,90),(c-a,40)]][t],fill=255,width=8,joint='curve')
    b=np.array(m.filter(ImageFilter.GaussianBlur(9)),float)/255; mm=np.array(m,float)/255; c=np.array(im,float)*(1-np.clip(b*1.6,0,1)[...,None])+np.array([44,178,166])*np.clip(b*1.6,0,1)[...,None]; c=c*(1-mm[...,None])+np.array([168,255,240])*mm[...,None]; c[:8]=c[-8:]=(38,40,48); Image.fromarray(c.astype(np.uint8)).save('/tmp/go_rune.png')
    im=Image.new('RGB',(128,128),'#7d9a35'); d=ImageDraw.Draw(im); d.polygon([(0,0),(56,0),(56,128),(0,128)],fill='#95b043'); d.line([(62,0),(62,128)],fill='#5c7a2a',width=6); im.save('/tmp/go_leaf.png')
def flat(V,F,mats,g,uv=None,ol=1.0,name='stone'):
    """角のくっきりした石：面ごとに頂点を分ける。輪郭線は別の殻で付ける"""
    V=np.array(V,float); c=V.mean(0); B={}
    for i,f in enumerate(F):
        f=list(f); q=V[f]; n=np.cross(q,np.roll(q,-1,0)).sum(0)
        if np.linalg.norm(n)<1e-6: continue
        B.setdefault(mats[i],[]).append((q,U(n),uv[i] if uv is not None else np.full((len(f),2),.5)))
    for m,L in B.items():
        VV=[];NN=[];TT=[];FF=[];o=0
        for q,n,t in L: VV.append(q); NN.append(np.tile(n,(len(q),1))); TT.append(t); FF.append(tuple(range(o,o+len(q)))); o+=len(q)
        p=Part(name,np.concatenate(VV),FF,m,np.concatenate(TT),np.concatenate(NN),0.0); p.grp=g; P.append(p)
    if ol: nn=normals(V,F); p=Part('ink',V-nn*.8,F,'under',None,nn,ol); p.grp=g; P.append(p)
def block(p0,p1,prof,g,ry=1.0,m=12,fw=(0,1,0),mat=None,top='edge',jit=.022,rot=0,sq=2.6,ol=1.0,uv1=1.0,cap=True):
    """p0→p1の軸に沿った石の塊。prof=[(割合t, 横半径)]、ry=奥行き/横、sq=断面の角ばり"""
    p0,p1=np.array(p0,float),np.array(p1,float); ax=U(p1-p0); f=np.array(fw,float); f=U(f-ax*(f@ax)); s=np.cross(f,ax); J=1+RG.uniform(-jit,jit,m); V=[];n=len(prof); mat=mat or 'stone%d'%RG.integers(3)
    for t,r in prof:
        for j in range(m):
            a=2*np.pi*(j+.5)/m+rot; c,si=np.cos(a),np.sin(a); k=(abs(c)**sq+abs(si)**sq)**(-1/sq); V.append(p0+(p1-p0)*t+(s*si*k*r+f*c*k*r*ry)*J[j])
    F=[];M=[];T=[]; L=np.linalg.norm(p1-p0); hs=[np.hypot((prof[i+1][0]-prof[i][0])*L,prof[i+1][1]-prof[i][1]) for i in range(n-1)]; cum=np.r_[0,np.cumsum(hs)]; per=cum[-1]; sc=2*np.pi*max(q[1] for q in prof)*(1+ry)/2; v0=RG.uniform(0,max(0,1-per/sc))
    for i in range(n-1):
        dr=prof[i+1][1]-prof[i][1]; dz=abs(prof[i+1][0]-prof[i][0])*L; bev=hs[i]<max(15,per*.09)
        for j in range(m):
            j2=(j+1)%m; F.append((i*m+j,i*m+j2,(i+1)*m+j2,(i+1)*m+j)); M.append(mat if mat[:5]!='stone' or not bev else (top if dr>0 else 'under')); v=lambda c:1-v0-c/max(sc,per); T.append(np.array([[j/m,v(cum[i])],[(j+1)/m,v(cum[i])],[(j+1)/m,v(cum[i+1])],[j/m,v(cum[i+1])]]))
    if cap:
        F.append(tuple(range(m))); M.append(top if mat[:5]=='stone' else mat); T.append(np.full((m,2),.5)); F.append(tuple(range((n-1)*m,n*m))[::-1]); M.append('under' if mat[:5]=='stone' else mat); T.append(np.full((m,2),.5))
    V=np.array(V); c=(p0+p1)/2
    tot=sum((normals(V,[F[i]])[F[i][0]]@(V[list(F[i])].mean(0)-c)) for i in range(m*((n-1)//2),m*((n-1)//2)+m))
    if tot<0: F=[f[::-1] for f in F]; T=[t[::-1] for t in T]
    flat(V,F,M,g,T,ol)
SL=lambda *r:[(0,r[0]*.88),(.06,r[0])]+[((i+1)/len(r[1:])*.9+.0,x) for i,x in enumerate(r[1:])]+[(1,r[-1]*.86)]   # 角を落とした胴
def box(c,s,g,ax=((1,0,0),(0,1,0),(0,0,1)),tp=(1,1),bev=6,mat=None):
    """角を落とした箱。s=半分の大きさ、tp=下の面の縮み"""
    ax=[U(np.array(a,float)) for a in ax]; c=np.array(c,float); s=np.array(s,float); b=min(bev,s.min()*.5); mat=mat or 'stone%d'%RG.integers(3); V=[]
    lv=[(1,b),(1-b/s[2],0),(-1+b/s[2],0),(-1,b)]
    for z,i in lv:
        k=np.interp(z,[-1,1],[0,1]); wx=(s[0]*(tp[0]+(1-tp[0])*k)-i); wy=(s[1]*(tp[1]+(1-tp[1])*k)-i); e=b*.9
        for x,y in ((-wx+e,-wy),(wx-e,-wy),(wx,-wy+e),(wx,wy-e),(wx-e,wy),(-wx+e,wy),(-wx,wy-e),(-wx,-wy+e)): V.append(c+ax[0]*x+ax[1]*y+ax[2]*z*s[2])
    F=[];M=[];T=[]; r0=RG.uniform(0,.5,2)
    for i in range(3):
        for j in range(8):
            F.append((i*8+j,i*8+(j+1)%8,(i+1)*8+(j+1)%8,(i+1)*8+j)); M.append(('edge' if i==0 else 'under' if i==2 else 'edge' if j%2 else mat) if mat[:5]=='stone' else mat); T.append(r0+np.array([[0,.45],[.45,.45],[.45,0],[0,0]]))
    F+=[tuple(range(8))[::-1],tuple(range(24,32))]; M+=[mat,'under' if mat[:5]=='stone' else mat]; T+=[np.tile(r0+.2,(8,1))]*2; V=np.array(V)
    if normals(V,[F[-2]])[0]@ax[2]<0: F=[f[::-1] for f in F]; T=[t[::-1] for t in T]
    flat(V,F,M,g,T)
def band(p0,p1,r,g,ry=1.0,m=36,fw=(0,1,0)):
    p0,p1=np.array(p0,float),np.array(p1,float); ax=U(p1-p0); f=np.array(fw,float); f=U(f-ax*(f@ax)); s=np.cross(f,ax)
    block(p0-(p1-p0)*.45,p1+(p1-p0)*.45,[(0,r*.94),(1,r*.94)],g,ry,20,fw,'dark',jit=0,sq=2.2)
    V=[];T=[]
    for i,t in enumerate((0,1)):
        for j in range(m+1): a=2*np.pi*j/m+np.pi/12; c,si=np.cos(a),np.sin(a); k=(abs(c)**2.2+abs(si)**2.2)**(-1/2.2); V.append(p0+(p1-p0)*t+s*si*k*r+f*c*k*r*ry); T.append((j/m,1-t))
    V=np.array(V); F=[(j,j+1,m+2+j,m+1+j) for j in range(m)]; n=normals(V,F)
    if (n*(V-(p0+p1)/2)).sum()<0: F=[q[::-1] for q in F]; n=-n
    p=Part('rune',V,F,'rune',np.array(T),n,0.0); p.grp=g; P.append(p)
def leaf(p,d,up,g,L=30,w=25):
    p=np.array(p,float); d=U(np.array(d,float)); q=tuft([p,p+d*L*.5+np.array(up,float)*4,p+d*L],up,w*RG.uniform(.85,1.15),'leaf' if RG.random()<.72 else 'leafd',th=.10,n=6,wide=.42,ol=.75,name='leaf'); q.grp=g; P.append(q)
def flower(p,n,g,r=15):
    p=np.array(p,float); n=U(np.array(n,float)); a=U(np.cross(n,[.3,.2,1])); b=np.cross(n,a)
    for i in range(5): t=2*np.pi*i/5; d=a*np.cos(t)+b*np.sin(t); q=tuft([p+n*3,p+n*5+d*r*.6,p+n*4+d*r*1.15],n,r*1.05,'petal',th=.12,n=6,wide=.6,ol=.5,name='petal'); q.grp=g; P.append(q)
    v,f,nn=Body().add([(*(p+n*4),r*.36,r*.36),(*(p+n*6),r*.34,r*.34)],2).mesh(3,.6); q=Part('yolk',v,f,'yolk',None,nn,.4); q.grp=g; P.append(q)
def ivy(c,r,g,rows=4,up=(0,0,1),vines=(),fl=0,L=32,lim=1.5):
    """葉の茂み：中心c、半径r=(x,y,z)の丘に、下の段から葉を重ねる。vines=[(角度, 枚数)]"""
    c=np.array(c,float); r=np.array(r,float); u=U(np.array(up,float)); a=U(np.cross(u,[.1,1,.2])); b=np.cross(u,a)
    v,f,n=Body().add([(*(c-u*r[2]*.25+a*0),min(r[0],r[1])*.8,r[2]*.7),(*(c+u*.5),min(r[0],r[1])*.6,r[2]*.6)],4).mesh(max(4,r.min()/5),.4); q=Part('bush',v,f,'leafd',None,n,.6); q.grp=g; P.append(q)
    pos=lambda th,ph:c+(a*np.cos(ph)*r[0]+b*np.sin(ph)*r[1])*np.sin(th)+u*np.cos(th)*r[2]
    for i in range(rows):
        th=lim*(1-i/rows); m=max(4,int(2*np.pi*np.sin(th)*(r[0]+r[1])/2/17))
        for j in range(m):
            ph=2*np.pi*(j+.5*(i%2))/m+RG.uniform(-.15,.15); p=pos(th,ph); o=U(p-c); d=U(pos(th+.25,ph)-p); leaf(p-d*8,d+o*.28+np.array([0,0,-.15]),o,g,L*RG.uniform(.8,1.15))
    for i in range(3): p=pos(.12,i*2.1); leaf(p,U(pos(.5,i*2.1)-p)+u*.2,u,g,L)
    for ph,k in vines:
        p=pos(lim,ph); o=U((p-c)*np.array([1,1,0])+1e-6)
        for i in range(k): p=p+np.array([o[0]*2.*(k-i)/k,o[1]*2*(k-i)/k,-17.]); s=1 if i%2 else -1; leaf(p,np.array([0,0,-.7])+np.cross(o,[0,0,1])*s*.7,o,g,24*(1-.35*i/k),19*(1-.3*i/k))
    for i in range(fl): ph=1.2+i*2.3; p=pos(.62,ph); flower(p+U(p-c)*8,U(p-c),g)
def ears(q):   # へこみのある多角形を三角に切る
    q=np.array(q,float); I=list(range(len(q))); x,y=q.T; cr=lambda a,b,c:(q[b][0]-q[a][0])*(q[c][1]-q[a][1])-(q[b][1]-q[a][1])*(q[c][0]-q[a][0]); sg=np.sign((x*np.roll(y,-1)-y*np.roll(x,-1)).sum()); T=[]
    while len(I)>3:
        for k in range(len(I)):
            a,b,c=I[k-1],I[k],I[(k+1)%len(I)]
            if cr(a,b,c)*sg<=1e-9: continue
            if any(cr(a,b,p)*sg>0 and cr(b,c,p)*sg>0 and cr(c,a,p)*sg>0 for p in I if p not in (a,b,c)): continue
            T.append((a,b,c)); I.pop(k); break
        else: break
    return T+[tuple(I[i] for i in (0,j,j+1)) for j in range(1,len(I)-1)]
def slab(poly,y0,y1,mat,g,tilt=None,edge=None,uv=False,ol=.8):   # 正面図の多角形(px,py)を前後に厚みを付けて板にする
    k=len(poly); tl=tilt or (lambda py:0.); V=np.array([Q(a,b,y0+tl(b)) for a,b in poly]+[Q(a,b,y1+tl(b)) for a,b in poly]); E=ears(poly); F=E+[tuple(k+i for i in t)[::-1] for t in E]+[(i,k+i,k+(i+1)%k,(i+1)%k) for i in range(k)]; M=[mat]*len(E)+['under']*len(E)+[edge or 'edge']*k
    if np.cross(V[F[0][1]]-V[F[0][0]],V[F[0][2]]-V[F[0][0]])[1]*(y0-y1)<0: F=[f[::-1] for f in F]
    flat(V,F,M,g,None if not uv else [np.stack([(V[list(f)][:,0]*.004)%1*.9,(V[list(f)][:,2]*.004)%1*.9],1) for f in F],ol)
def parts():
    P.clear(); paint()
    # 胴
    block(Q(600,284),Q(600,488),[(0,150),(.10,172),(.45,190),(.74,203),(.80,203),(.97,160),(1,148)],'Chest',.76,16); block(Q(600,452),Q(600,506),[(0,146),(.8,140),(1,130)],'Hips',.80,16,mat='stone1'); block(Q(600,494),Q(600,536),[(0,128),(.8,122),(1,114)],'Hips',.82,16,mat='stone2')
    band(Q(600,532),Q(600,562),125,'Hips',.86); block(Q(600,560),Q(600,596),[(0,122),(.18,130),(.8,128),(1,118)],'Hips',.88,16); block(Q(600,590),Q(600,720),[(0,112),(.4,86),(.8,48),(1,34)],'Hips',.85,12,mat='dark')
    box(Q(600,628,104),(47,17,66),'Hips',tp=(.78,.9),bev=9); box(Q(600,628,-104),(47,17,66),'Hips',tp=(.78,.9),bev=9)
    # 襟と頭
    band(Q(600,266),Q(600,301),121,'Chest',.92); block(Q(600,238),Q(600,266),[(0,98),(.25,109),(.8,117),(1,112)],'Chest',.93,20,jit=0,sq=2.1); block(Q(600,236),Q(600,240),[(0,90),(1,92)],'Chest',.93,20,mat='dark',jit=0,sq=2.1,ol=0)
    H=lambda py:Q(600,py,14.); cy=lambda a,b,pr,mt=None,m=20,**k:block(H(a),H(b),pr,'Head',1.0,m,mat=mt,jit=0,sq=2.05,**k)
    cy(230,262,[(0,66),(.15,71),(1,71)]); cy(198,232,[(0,64),(1,64)],'dark'); cy(172,200,[(0,72),(.16,76),(.84,76),(1,71)]); cy(150,174,[(0,69),(1,70)]); cy(147,151,[(0,58),(1,58)],'under',ol=0)
    for i in range(8): a=2*np.pi*(i+.0)/8; o=np.array([np.sin(a),np.cos(a),0]); box(H(144)+o*62,(17,9,13),'Head',((np.cos(a),-np.sin(a),0),o,(0,0,1)),bev=4)
    for s,(a0,a1) in enumerate(((52,308),)):   # 目の横は石で囲う
        A=np.radians(np.linspace(a0,a1,19)); V=np.array([H(py)+np.array([np.sin(a)*70.5,np.cos(a)*70.5,0]) for py in (198,232) for a in A]); F=[(i,i+1,20+i,19+i) for i in range(18)]; n=normals(V,F)
        if (n*(V-H(207))).sum()<0: F=[f[::-1] for f in F]; n=-n
        p=Part('hs',V,F,'stone1',np.stack([np.tile(np.linspace(0,1,19),2),np.repeat([.6,.4],19)],1),n,.0); p.grp='Head'; P.append(p)
    for w,h,r,mt in ((.60,7.,65.2,'glowd'),(.42,3.6,66.,'glow')):
        A=np.linspace(-w,w,17); V=np.array([H(214)+np.array([np.sin(a)*r,np.cos(a)*r,s*h*(1-(a/w)**2)]) for s in (1,-1) for a in A]); F=[(i,i+1,18+i,17+i) for i in range(16)]; n=np.tile(V[:17]*0+[0,1.,0],(2,1))
        if normals(V,F)[8][1]<0: F=[f[::-1] for f in F]
        p=Part('eye',V,F,mt,None,n,0.0); p.grp='Head'; P.append(p)
    # 胸の扉（前後）
    n0=len(P); tl=lambda py:np.interp(py,[330,430,520],[150,152,118]); arc=lambda r,cx=600,cy=410,a0=0,a1=np.pi,n=15:[(cx+r*np.cos(a),cy-r*np.sin(a)) for a in np.linspace(a0,a1,n)]
    slab([(652,520)]+arc(52)+[(548,520)],10,-30,'stone0','Chest',tl,uv=True); slab([(632,500)]+arc(31,cy=415)+[(568,500)],12,0,'under','Chest',tl,edge='dark',ol=0); slab([(600,402),(617,427),(600,452),(583,427)],15,8,'glow','Chest',tl,edge='glowd',ol=0); slab([(600,411),(610,427),(600,443),(590,427)],16.5,8,'under','Chest',tl,edge='glowd',ol=0)
    for i in range(9): a0,a1=np.pi*i/9,np.pi*(i+1)/9; slab(arc(79,a0=a0+.012,a1=a1-.012,n=4)+arc(52,a0=a1-.012,a1=a0+.012,n=4),24,-24,'gold','Chest',tl,edge='goldd',ol=.5)
    for px in (521.,652.): slab([(px,411),(px+27,411),(px+27,424),(px,424)],24,-24,'gold','Chest',tl,edge='goldd',ol=.5)
    for p in P[n0:]:
        if p.mat not in ('glow','glowd'): q=Part(p.name,p.v*[-1,-1,1],p.f,p.mat,p.uv,p.n*[-1,-1,1] if p.n is not None else None,p.ol); q.grp='Chest'; P.append(q)
    # 腕と脚：正面図の左側（本人の右）を作って左右に写す
    n0=len(P)
    block(Q(326,246),Q(318,410),[(0,40),(.10,62),(.28,82),(.52,92),(.82,92),(.90,91),(1,78)],'ShoR',1.02,16); block(Q(319,380),Q(318,424),[(0,74),(.7,72),(1,62)],'ShoR',1.0,14); block(Q(318,418),Q(318,428),[(0,50),(1,46)],'ShoR',1.0,18,mat='glowd'); block(Q(318,420),Q(318,436),[(0,43),(.6,41),(1,33)],'ShoR',1.0,16)
    block(Q(345,330),Q(420,345),[(0,70),(1,86)],'Chest',1.0,14,mat='dark')
    block(Q(319,372),Q(317,503),[(0,58),(.1,62),(.72,72),(.90,72),(1,60)],'UArmR',1.0,12); band(Q(308,478),Q(301,526),50,'UArmR')
    block(Q(292,512),Q(254,648),[(0,62),(.10,76),(.45,103),(.82,108),(.90,108),(1,92)],'FArmR',.92,12); band(Q(250,612),Q(245,656),91,'FArmR',.92); block(Q(246,648),Q(240,768),[(0,88),(.10,99),(.80,104),(.90,104),(1,86)],'FArmR',.92,13); block(Q(240,755),Q(240,776),[(0,86),(1,74)],'FArmR',.92,13,mat='dark')
    box(Q(205,540,-14),(40,48,44),'FArmR',((1,0,.25),(0,1,0),(-.25,0,1)),tp=(1.25,1.1),bev=12)
    box(Q(248,800),(50,58,42),'FArmR',mat='dark')
    for i,y in enumerate((52,17.5,-17.5,-52)): h=(0,4,2,-4)[i]; box(Q(204,784+h*.5,y),(44,16.4,56+h),'FArmR',((1,0,-.10),(0,1,0),(.10,0,1)),bev=7); box(Q(236,850+h,y),(58,16.2,32),'FArmR',((1,0,.22),(0,1,0),(-.22,0,1)),bev=7); box(Q(276,822,y*.96),(32,15.6,34),'FArmR',((1,0,-.5),(0,1,0),(.5,0,1)),bev=6)
    box(Q(303,752,46),(24,24,30),'FArmR',((1,0,.3),(0,1,0),(-.3,0,1)),bev=8); box(Q(324,797,44),(22,22,26),'FArmR',bev=8)
    block(Q(500,598),Q(480,798),[(0,50),(.08,64),(.35,84),(.80,92),(.88,92),(1,76)],'ThighR',.95,11); band(Q(474,772),Q(470,822),61,'ThighR'); block(Q(470,815),Q(462,890),[(0,64),(1,64)],'ShinR',1.0,12,mat='dark')
    block(Q(455,868),Q(436,1074),[(0,74),(.10,88),(.42,107),(.84,92),(.92,92),(1,78)],'ShinR',.86,11); box(Q(451,880,72),(43,25,68),'ShinR',((1,0,.05),(0,1,.18),(0,-.18,1)),tp=(.72,.8),bev=11)
    band(Q(434,1050),Q(432,1092),71,'ShinR'); block(Q(431,1084),Q(424,1196),[(0,66),(.10,78),(.72,106),(.86,109),(1,96)],'FootR',.98,12)
    for x,y,sx,sy,h in ((378,92,38,50,46),(456,92,38,50,47),(330,40,34,48,40),(508,40,32,48,40),(352,-46,46,44,42),(478,-46,46,44,42)): box(Q(x,1262-h,y),(sx,sy,h),'FootR',tp=(1.12,1.12),bev=12)
    ivy(Q(312,262,-6),(98,92,38),'ShoR',5,(-.18,0,1),((2.2,7),(2.75,10),(3.4,8),(.6,5),(4.2,6)),3,36)
    ivy(Q(452,300,82),(48,40,18),'Chest',3,(-.1,.45,1),((.8,7),(1.9,4)),1,28); ivy(Q(432,625,10),(46,58,34),'ThighR',4,(-.5,.1,1),((3.0,7),(2.3,4)),0,30)
    ivy(Q(376,905,10),(34,44,26),'ShinR',3,(-.7,0,1),((3.1,5),),0,27); ivy(Q(350,1120,6),(34,48,26),'FootR',3,(-.8,0,1),((3.1,4),),0,27); ivy(Q(182,590,20),(38,52,28),'FArmR',3,(-.6,.2,1),((3.0,3),),0,28); ivy(Q(158,672,-20),(22,40,24),'FArmR',3,(-.9,0,1),((3.1,3),),0,26)
    for p in P[n0:]:
        g=p.grp if p.grp=='Chest' else p.grp[:-1]+'L'; f=[tuple(q)[::-1] for q in p.f]; q=Part(p.name,p.v*[-1,1,1],f,p.mat,p.uv,None if p.n is None else p.n*[-1,1,1],p.ol)
        if hasattr(p,'olw'): q.olw=p.olw
        q.grp=g; P.append(q)
    # 右肩の崩れたアーチ
    Y=-78.
    for px,b in ((385,236),(446,240),(577,250)): block(Q(px,138,Y),Q(px,b,Y),[(0,15),(1,17)],'Chest',1.0,10,sq=2.0,jit=0); box(Q(px,122,Y),(27,25,9),'Chest',bev=3); box(Q(px,137,Y),(21,20,6),'Chest',bev=3); box(Q(px,b-6,Y),(25,24,10),'Chest',bev=3)
    for i in range(8):
        a0,a1=np.pi*i/8,np.pi*(i+1)/8; ro=80 if i>0 else 76; slab(arc(ro,511,112,a0+.01,a1-.01,4)+arc(50,511,112,a1-.01,a0+.01,4),Y+27,Y-27,'stone%d'%(i%3),'Chest',uv=True); slab(arc(ro+9,511,112,a0+.0,a1,4)+arc(ro-3,511,112,a1,a0,4),Y+33,Y-33,'stone1','Chest',uv=True)
    slab([(360,113),(360,80),(376,52),(418,38),(455,52),(462,80),(462,113),(438,113)]+arc(22,416,112,0,np.pi,7)+[(392,113)],Y+25,Y-25,'stone2','Chest',uv=True); box(Q(603,78,Y),(22,30,17),'Chest',((1,0,-.6),(0,1,0),(.6,0,1)),bev=6)
    ivy(Q(392,62,Y),(36,38,22),'Chest',3,(-.4,.1,1),((2.6,4),(.7,2)),1,24); ivy(Q(508,30,Y),(30,38,12),'Chest',2,(0,.1,1),((1.6,2),),0,24)
    return P
def specs():
    S={'stone%d'%k:{'tex':'/tmp/go_stone%d.png'%k,'mul':'#4c4a7c','th':.30} for k in range(3)}; S['rune']={'tex':'/tmp/go_rune.png','mul':'#ffffff','th':-1.5,'kind':3.0}; S['leaf']={'tex':'/tmp/go_leaf.png','mul':'#7c96a0','th':.05}
    for n,b,s in (('edge','#e2c9a0','#6a6080'),('under','#5c587a','#3c3a5c'),('dark','#33355a','#24264a'),('leafd','#5f7f2c','#3c5a34'),('petal','#fff8ea','#d5c8d2'),('yolk','#f3b13a','#c07a34'),('gold','#e8bd86','#a87a68'),('goldd','#c0905f','#845e58')): S[n]={'base':b,'shade':s,'th':.04}
    S['glow']={'base':'#a6fff0','shade':'#a6fff0','th':-1.5,'kind':3.0}; S['glowd']={'base':'#22b3a4','shade':'#22b3a4','th':-1.5,'kind':3.0}; return S
SC=3.1/1130; NAME='golem'; AOK=(6.,60.); SZ={'rune':(1024,96)}; LEG={}
J=lambda px,py,y=0.:tuple(Q(px,py,y))
BONES=[('Root',None,(0,0,0)),('Hips','Root',J(600,640)),('Chest','Hips',J(600,500)),('Head','Chest',J(600,255,14))]
for m,s in ((-1,'R'),(1,'L')): f=lambda px,py,y=0.,m=m:J(600-m*(px-600),py,y); BONES+=[('Sho'+s,'Chest',f(340,325)),('UArm'+s,'Sho'+s,f(325,335)),('FArm'+s,'UArm'+s,f(296,508)),('Thigh'+s,'Hips',f(490,640)),('Shin'+s,'Thigh'+s,f(468,845)),('Foot'+s,'Shin'+s,f(432,1085))]
def weight(p,bi): W=np.zeros((len(p.v),len(bi))); W[:,bi[p.grp]]=1; return W
L1,L2=205.,240.
def pose(root=(0,0,0),tilt=0,chest=0,twist=0,head=0,hy=0,ar=(4,0,6),al=(4,0,6),fr=-8,fl=-8,R=(0,0),L=(0,0)):
    """ar,al=(前後の振り, ねじり, 横の開き)。R,L=足の置き場所(前後, 持ち上げ)"""
    P={'root':root,'Hips':(tilt,twist*.4,0),'Chest':(chest,twist*.6,0),'Head':(head,hy,0)}
    for s,m,a,f,(y,z) in (('R',-1,ar,fr,R),('L',1,al,fl,L)):
        dz=L1+L2-1e-3+root[2]*1.-z; dy=y-root[1]; d=min(np.hypot(dy,dz),L1+L2-.01); k=np.degrees(np.arccos((L1*L1+L2*L2-d*d)/(2*L1*L2))); h=np.degrees(np.arccos((L1*L1+d*d-L2*L2)/(2*L1*d))); g=-np.degrees(np.arctan2(dy,dz)); th=g-h; sh=180-k
        P.update({'Thigh'+s:(th-tilt,0,0),'Shin'+s:(sh,0,0),'Foot'+s:(-(th+sh),0,0),'Sho'+s:(a[0]*.3,0,m*a[2]*.5),'UArm'+s:(a[0]*.7,m*a[1],m*a[2]*.5),'FArm'+s:(f,0,0)})
    return P
def clips():
    S,C=np.sin,np.cos; O={}; b=(0,0,-10)
    n=12; O['idle']=(3.0,[(3.0*i/n,pose((0,0,-9+5*S(a)),2+S(a),1.5*S(a-.5),0,-2*S(a-.8),3*S(a/1),(3+2*S(a-.6),0,8+1.5*S(a)),(3+2*S(a-.6),0,8+1.5*S(a)),-14-3*S(a-1),-14-3*S(a-1))) for i in range(n+1) for a in [2*np.pi*i/n]])
    def st(f): f%=1; return (95*(1-4*f),0) if f<.5 else (-95+190*(1-C((f-.5)*2*np.pi))/2,62*S((f-.5)*2*np.pi))
    n=20; O['walk']=(1.1,[(1.1*i/n,pose((0,0,-26+12*C(4*np.pi*f+.5)),6,2,9*S(2*np.pi*f+1.57),-6,0,(26*S(2*np.pi*f+1.57),0,8),(-26*S(2*np.pi*f+1.57),0,8),-20,-20,R=st(f+.5),L=st(f))) for i in range(n+1) for f in [i/n]])
    w=pose((0,-40,-34),-10,-14,0,14,0,(-172,0,16),(-172,0,16),-34,-34,R=(34,0),L=(-20,0)); O['windup']=(.42,[(0,O['idle'][1][0][1]),(.26,w),(.42,dict(w,root=(0,-46,-40)))])
    h=pose((0,40,-168),38,42,0,-52,0,(-92,0,-2),(-92,0,-2),-6,-6,R=(95,0),L=(-85,0)); O['attack']=(.62,[(0,w),(.12,pose((0,20,-30),8,10,0,-10,0,(-128,0,6),(-128,0,6),-20,-20,R=(70,20),L=(-40,0))),(.2,h),(.4,dict(h,root=(0,40,-174))),(.62,O['idle'][1][0][1])])
    u=pose((0,-34,-22),-9,-12,14,16,12,(-22,0,22),(18,0,26),-30,-24,R=(20,0),L=(-30,0)); O['hurt']=(.4,[(0,O['idle'][1][0][1]),(.07,u),(.2,u),(.4,O['idle'][1][0][1])])
    # 技を2回止められて膝をつく：両手を地面につき、頭が落ちる。終わりぎわに起き上がる（ゲームの down=2.5秒と同じ長さ）
    dn=lambda q:pose((0,20,-196+4*q),30,26+q,4,26+2*q,8,(-62,0,12),(-50,0,16),-10,-16,R=(110,0),L=(-120,0))
    O['down']=(2.5,[(0,O['idle'][1][0][1]),(.10,u),(.36,dn(-3)),(.5,dn(1.5))]+[(.7+.2*i,dn(S(2*np.pi*i/5))) for i in range(7)]+[(2.12,dn(0)),(2.5,O['idle'][1][0][1])])
    return O
VIEWS=((0,(0,0,620),1320,(1000,1000)),(35,(0,0,620),1320,(1000,1000)),(90,(0,0,620),1320,(660,660)),(180,(0,0,620),1320,(660,660)),(20,(-40,0,1000),620,(660,660)))
