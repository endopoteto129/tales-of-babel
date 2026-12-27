# 巨獣グランバウロス：設定画（tripo_src/granbauros_*.png）から起こす。側面図の画素が単位：y=700-px, z=850-py。正面図は0.695倍（x=(px-783)*.695, z=(1055-py)*.695）
from shape import *
from PIL import Image,ImageDraw
RG=np.random.default_rng(21); P=[]
OL='#84742a'; OD='#453a24'; BR='#5f3b30'; CR='#d9b48a'; BN='#e2c49a'
FX=lambda px:(px-783)*.695
FZ=lambda py:(1055-py)*.695
def paint():
    r=np.random.default_rng(4)
    for n,b,hi,dk in (('olive',OL,'#96832f','#4e461c'),('oliveb','#6b5f27','#7a6c2a','#3f3a1a'),('cream',CR,'#e4c79c','#a87f62')):   # 毛束：先へ細く抜ける筋を中心を外して入れる
        im=Image.new('RGB',(128,256),b); d=ImageDraw.Draw(im)
        for x0,x1,y1,w,q in ((14,42,160,16,dk),(50,60,100,9,dk),(92,76,190,20,dk),(120,98,120,12,dk),(70,66,210,10,hi)): d.polygon([(x0-w/2,0),(x0+w/2,0),(x1,y1)],fill=q)
        im.save('/tmp/gr_%s.png'%n)
    W=512; pt=r.uniform(0,W,(26,2)); yy,xx=np.mgrid[0:W,0:W]; f=lambda a:np.minimum(np.abs(a),W-np.abs(a)); D=np.stack([np.hypot(f(xx-a),f(yy-b)) for a,b in pt]); s=np.sort(D,0); O=np.argsort(D,0)[:2]; g=np.maximum(np.hypot(f(pt[O[0]][...,0]-pt[O[1]][...,0]),f(pt[O[0]][...,1]-pt[O[1]][...,1])),8); e=(s[1]**2-s[0]**2)/(2*g); w=1.0+1.6*np.clip(np.sin(xx*.021+1)*np.sin(yy*.017+2),-.6,1)
    c=np.tile(np.array([226,196,154.]),(W,W,1)); c[(O[0]%3)==0]=(236,210,170); c[e<w]=(140,104,82); im=Image.fromarray(c.astype(np.uint8)); d=ImageDraw.Draw(im)
    for _ in range(22): x,y=r.uniform(0,W,2); d.polygon([(x+r.uniform(-15,15),y+r.uniform(-9,9)) for _ in range(6)],fill='#b39a55')
    im.save('/tmp/gr_bone.png')
def A(q,g,root=None):
    q.grp=g
    if root is not None: q.root=np.array(root,float)
    P.append(q); return q
def T(path,up,w,mat,g='skin',**k):
    k={**dict(th=.3,n=9,wide=.42,ol=1.0),**k}
    if mat in ('olive','oliveb','cream') and w>40:   # 葉に見えないよう、細い毛束2本（長い方と、横へ少し開く短い方）に割る
        q=np.array(path,float); e=U(q[-1]-q[0]); s=U(np.cross(e,np.array(up,float))); L=np.linalg.norm(q[-1]-q[0]); z=np.linspace(0,1,len(q))[:,None]; m=1 if RG.random()<.5 else -1; k={**k,'n':7,'wide':.30,'th':.26}
        A(tuft(q+s*m*w*(.20-.10*z)+e*L*.16*z**2-s*m*L*.10*z**2.5,up,w*.66,mat,**k),g); return A(tuft(q-s*m*w*(.24+.12*z)-e*L*.10*z-s*m*L*.07*z**2,up,w*.56,mat,**k),g)
    return A(tuft(path,up,w,mat,**k),g)
def blob(chains,mat,g,step=3.,keep=.45,ol=1.0,k=8,name='blob',uv=None):
    b=Body()
    for c in chains: b.add(c,k)
    v,f,n=b.mesh(step,keep); return A(Part(name,v,f,mat,uv(v) if uv else None,n,ol),g,v.mean(0))
def body():
    b=Body(); b.add([(0,380,430,120,112),(0,300,405,165,130),(0,120,412,185,128),(0,-80,420,185,124),(0,-280,405,165,118),(0,-400,385,120,96)],40)
    for m in (1,-1):
        b.add([(m*150,225,410,80,95),(m*176,212,300,62,68),(m*180,232,205,54,58),(m*181,246,150,49,52),(m*182,264,92,50,52)],22); b.add([(m*182,290,48,74,44),(m*183,318,36,76,32)],14)
        b.add([(m*125,-385,390,72,105),(m*155,-420,290,62,80),(m*163,-458,220,54,60),(m*166,-500,160,47,50),(m*167,-515,95,48,50)],22); b.add([(m*168,-488,46,68,42),(m*169,-462,36,70,32)],14)
    return b
def bone_ring(c,ax,r,h,g,ry=1.0,peak=16,th=13,fw=(0,1,0),m=40):
    """脚にはまる骨の輪。前だけ山形にとがる"""
    c=np.array(c,float); ax=U(np.array(ax,float)); f=np.array(fw,float); f=U(f-ax*(f@ax)); s=np.cross(f,ax); pr=[(-.5,0),(-.5,.75),(-.2,1),(.12,.72),(.3,1),(.5,.7),(.5,0)]; V=[];uv=[]
    for j in range(m+1):
        a=2*np.pi*j/m; d=s*np.sin(a)+f*np.cos(a)*ry; pk=peak*max(0,np.cos(a))**2*(1-min(1,abs(np.sin(a)))*.6)
        for i,(z,t) in enumerate(pr): V.append(c+d*(r+th*t*(1+.35*max(0,np.cos(a))**6))+ax*(z*h+pk)); uv.append((j/m*2%1.0001 if j<m else 1.,.15+i*.05))
    k=len(pr); V=np.array(V); F=[(j*k+i,j*k+(i+1)%k,(j+1)*k+(i+1)%k,(j+1)*k+i) for j in range(m) for i in range(k)]; n=normals(V,F)
    if (n*(V-c)).sum()<0: F=[q[::-1] for q in F]
    A(Part('ring',V,F,'bone',np.array(uv),None,1.0),g,c)
def tube(path,rad,mat,g,n=44,m=14,ol=1.0,rep=2.):
    p=path3(path,n); r=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(rad)),rad); t=U(np.gradient(p,axis=0)); u=U(np.cross(t[0],[.3,.2,1])); V=[];uv=[]
    for i in range(n):
        u=U(u-t[i]*(u@t[i])); s=np.cross(t[i],u)
        for j in range(m+1): a=2*np.pi*j/m; V.append(p[i]+(u*np.cos(a)+s*np.sin(a))*r[i]); uv.append((j/m,(i/(n-1)*rep)%1))
    F=[(i*(m+1)+j,i*(m+1)+j+1,(i+1)*(m+1)+j+1,(i+1)*(m+1)+j) for i in range(n-1) for j in range(m)]; V=np.array(V); nn=normals(V,F); q=U(V-np.repeat(p,m+1,0))
    if (nn*q).sum()<0: F=[f[::-1] for f in F]
    A(Part('horn',V,F,mat,np.array(uv),q,ol),g,p[0])
def paw(m,x,y,g):
    for i,o in enumerate((-54,-19,19,54)): yy=y-abs(o)*.42; blob([[(x+o,yy+6,38,17,24),(x+o*1.05,yy+34,27,17.5,23),(x+o*1.07,yy+52,12,14,12)]],'boneflat',g,3.2,.5,.9)
def face(b):
    ht=lambda x,z,h:(lambda r:r[0]+r[1]*h)(b.hit((x,760,z),(0,-1,0)))
    def poly(q,mat,h,m,g='Head'):
        q=np.array([(-m*(FX(a)),FZ(e)) for a,e in q],float); c=q.mean(0); r=[c]+list(c+(q-c)*.5)+list(q); V=np.array([ht(a,e,h) for a,e in r]); k=len(q); F=[(0,1+i,1+(i+1)%k) for i in range(k)]+[(1+i,1+k+i,1+k+(i+1)%k,1+(i+1)%k) for i in range(k)]
        if normals(V,F)[:,1].sum()<0: F=[f[::-1] for f in F]
        A(Part('eye',V,F,mat,None,None,0.),g,c=0) if 0 else A(Part('eye',V,F,mat,None,None,0.),g,V[0])
    for m in (1,-1):
        poly([(729,283),(742,280),(756,290),(764,299),(750,302),(738,299)],'dark',.8,m); poly([(735,285),(744,285),(754,293),(757,297),(747,299),(739,295)],'red',1.6,m); poly([(743,288),(747,288),(750,292),(746,294)],'redhi',2.4,m)
def parts():
    P.clear(); paint(); b=body(); v,f,n=b.mesh(7.,.4); q=np.array([v[list(t)].mean(0) for t in f]); lg=(np.abs(q[:,0])>92)&(q[:,2]<np.where(q[:,1]>0,372,300))
    for k,mt in ((lg,'brown'),(~lg,'under')): A(Part('body',v,[t for t,o in zip(f,k) if o],mt,None,n,1.0),'skin')
    # 頭：額、鼻筋、上あご
    H=Body(); H.add([(0,425,505,66,66),(0,470,530,54,42)],20); H.add([(0,470,520,42,34),(0,520,518,30,22),(0,548,514,22,16)],14)
    for m in (1,-1): H.add([(m*12,512,540,12,8),(m*28,500,546,15,9),(m*46,476,545,12,9)],7); H.add([(m*36,470,500,22,24),(m*40,440,470,22,30)],10)
    v,f,n=H.mesh(3.2,.55); A(Part('head',v,f,'brown',None,n,1.0),'Head'); face(H)
    blob([[(-13,548,504,17,14),(-15,520,500,17,17),(-24,490,498,14,16)],[(13,548,504,17,14),(15,520,500,17,17),(24,490,498,14,16)]],'creamf','Head',2.6,.6,.9,5); blob([[(-11,562,519,8,6),(11,562,519,8,6)],[(0,564,512,6,7)]],'nose','Head',2.,.6,.7,5)
    blob([[(0,470,470,27,34),(0,446,466,24,30)]],'mouth','Head',3.5,.5,0.)
    # 下あご（別の骨で開く）
    blob([[(-24,462,452,9,13),(-23,510,436,8,10),(-13,542,432,9,9),(13,542,432,9,9),(23,510,436,8,10),(24,462,452,9,13)],[(0,470,436,22,8),(0,530,428,18,8)]],'brown','Jaw',2.8,.6,.9,5); blob([[(0,470,447,16,7),(0,515,444,15,6),(0,532,446,10,4)]],'tongue','Jaw',2.5,.6,.4,4)
    for m in (1,-1):
        for x,y,z,L,w,g,s in ((19,546,494,34,13,'Head',-1),(20,536,438,32,12,'Jaw',1),(9,556,494,11,7,'Head',-1),(3,558,494,8,6,'Head',-1),(8,545,440,10,6,'Jaw',1),(23,522,490,13,7,'Head',-1),(22,516,444,12,7,'Jaw',1)): T([(m*x,y,z-s*4),(m*(x+(1.5 if L>20 else 0)),y+(4 if L>20 else 0),z+s*L*.5),(m*x*.93,y-(2 if L>20 else 0),z+s*L)],(m*.3,1,0),w,'tooth',g,th=.5,n=8,wide=.12,ol=.5)
        # ひげ
        for x,y,z,x1,y1,z1,w in ((34,492,488,58,470,420,34),(34,486,462,62,464,384,34),(30,498,440,46,478,360,34)): T([(m*x,y,z),(m*(x+x1)/2*1.12,(y+y1)/2,(z+z1)/2+4),(m*x1,y1,z1)],(m,.6,0),w,'cream','Head' if z>450 else 'Jaw')
        T([(m*14,528,430),(m*22,526,390),(m*20,508,350)],(m*.4,1,0),34,'cream','Jaw')
        # 耳
        T([(m*48,462,532),(m*84,466,544),(m*120,452,543)],(0,.5,1),44,'oliveb','Head',th=.2); T([(m*54,472,528),(m*84,476,538),(m*110,463,539)],(0,1,.1),25,'earin','Head',th=.12,ol=.5)
        # 角
        tube([(m*34,418,556),(m*62,440,588),(m*100,474,580),(m*136,520,553),(m*170,560,553),(m*192,584,588),(m*184,580,640),(m*148,528,690),(m*82,430,722)],[31,33,33,32,31,28,22,13,1.2],'bone','Head',rep=3.)
        for x0,x1,z1,w in ((24,60,592,36),(44,92,566,36),(48,96,506,40),(44,84,476,40)): T([(m*x0,452,530 if z1>540 else 500),(m*(x0+x1)/2,440,z1-4),(m*x1,412,z1)],(m*.4,.8,.5),w,'olive','Head')
    for x,L,w in ((0,40,34),(-20,30,24),(20,30,24),(-38,32,22),(38,32,22)): T([(x*.8,494-abs(x)*.3,566),(x*.95,512-abs(x)*.5,562),(x*1.05,524-abs(x)*.7,562-L*.6)],(0,1,.5),w,'olive','Head')
    T([(0,532,424),(0,534,380),(0,516,340)],(0,1,0),44,'cream','Jaw')
    for x,L,w in ((0,150,54),(-22,120,44),(22,120,44),(-42,96,40),(42,96,40)): T([(x*.6,492,548),(x*1.2,470,560+L*.42),(x*2.0,430,556+L*.8)],(x*.01,1,.35),w,'olive','Head')
    # たてがみ：首の軸に沿った輪。後ろの段から置く
    R=lambda a,b:RG.uniform(a,b)
    for c,rr,L0,m,off,mt in (((0,372,452),92,176,17,0,'oliveb'),((0,402,470),74,158,15,.5,'olive'),((0,430,486),58,118,13,0,'olive')):   # 顔を囲むたてがみ：放射状に広がり、下は垂れる
        for j in range(m):
            a=2*np.pi*(j+off)/m; o=np.array([np.sin(a),0,np.cos(a)]); up=max(0,o[2]); L=L0*R(.88,1.12)*(1-.25*up); s0=np.array(c)+o*rr*.8; dn=np.array([0,0,-1.]); d1=U(o+dn*.35+np.array([0,.22,0])); d2=U(o*.55+dn*(1.0-.9*up)+np.array([0,-.25-.5*up,0])); T([s0,s0+d1*L*.4,s0+d1*L*.45+d2*L*.35,s0+d1*L*.42+d2*L*.72],o*.5+[0,1,0],R(58,72),mt if j%4 else 'oliveb','Neck')
    for i,t in enumerate(np.linspace(0,1,8)):
        c=np.array([0,np.interp(t,[0,1],[440,205]),np.interp(t,[0,.4,1],[500,462,432])]); rx=np.interp(t,[0,.4,1],[54,112,176]); rz=np.interp(t,[0,.4,1],[54,98,126]); m=11+i; L0=np.interp(t,[0,.4,1],[104,150,176])
        for j in range(m):
            a=2*np.pi*(j+.5*(i%2))/m+R(-.08,.08); o=np.array([np.sin(a),0,np.cos(a)]); s0=c+o*[rx*.86,0,rz*.86]; L=L0*R(.85,1.15); low=o[2]<-.2; side=abs(o[0]); dn=np.array([0,-.45 if not low else -.15,-.95 if not o[2]>.75 else .05]); dn=U(dn+o*[.35,0,0]); fl=.42 if not low else .24
            T([s0,s0+o*L*.30+dn*L*.30,s0+o*L*fl+dn*L*.72,s0+o*L*(fl-.10)+dn*L*1.08],o+[0,.25,0],R(56,74),'olive' if (i+j)%3 else 'oliveb','Neck' if t<.35 else 'Chest')
    for k,(z,y,m,L) in enumerate(((380,428,4,140),(345,405,5,150),(318,380,4,130))):   # 胸元の淡い毛
        for j in range(m): x=(j-(m-1)/2)*44; T([(x,y-abs(x)*.25,z),(x*1.05,y+14-abs(x)*.3,z-L*.5),(x*.85,y-14-abs(x)*.3,z-L)],(x*.004,1,0),62,'olive' if k==0 else 'cream','Chest')
    # 胴の毛：背から腹へ、後ろ下へ流す
    for i,y in enumerate(np.arange(190,-430,-54)):
        for k,a in enumerate((18,42,66,90,112)):
            for m in (1,-1):
                an=np.radians(a+(8 if i%2 else -4)); d=np.array([m*np.sin(an),0,np.cos(an)]); c0=np.array([0,y,412.]); p,nn=b.hit(c0+d*330,-d); L=R(120,160)*(1.1 if k>1 else .9); dr=U(np.array([m*(.30 if k<3 else .06),-.62 if k<3 else -.42,-.05-.24*k])); mt='olive' if (i+k)%3 else 'oliveb'
                if k==4: mt='cream' if i%2 else 'oliveb'
                T([p-nn*10,p+dr*L*.42+nn*20,p+dr*L*.8+nn*14,p+dr*L*1.12+nn*(2 if k>1 else 16)],nn,R(58,76),mt)
    def lay(p0,d,L,dr,w,mt):   # 面に当たった所から房を1枚
        try: p,nn=b.hit(p0,d)
        except AssertionError: return   # 脚の間などで面が無い所
        dr=U(np.array(dr,float)); T([p-nn*12,p+dr*L*.45+nn*24,p+dr*L+nn*6],nn,w,mt)
    for k,z in enumerate((348,384,420,452)):   # のど元
        for j in range(5+k%2): x=(j-(4+k%2)/2)*46; lay((x,800,z),(0,-1,0),126,(x*.006,.12,-1),66,'olive' if (j+k)%3 else 'oliveb')
    for m in (1,-1):   # 尻と肩
        for k,z in enumerate((330,366,402,440)):
            for x in (92,132,172): lay((m*(x+8*(k%2)),-800,z),(0,1,0),140,(m*.14,-.25,-1),70,'olive' if (x//40+k)%3 else 'oliveb')
        for k,(z,L) in enumerate(((392,104),(424,120),(456,130))):
            for y in (170,212,254): lay((m*460,y+10*(k%2),z),(-m,0,0),L,(m*.2,-.45,-.9),72,'olive' if (y//42+k)%3 else 'oliveb')
    for i,y in enumerate(np.arange(170,-330,-62)):   # 腹
        for x in (-60,0,60): T([(x,y,300),(x*1.1,y-30,268),(x*1.1,y-64,226)],(x*.004,0,-1),64,'cream')
    for m in (1,-1):   # 肩、もも、ひじの毛
        for y,z,L in ((250,440,170),(200,452,176),(150,440,170),(262,396,130),(140,392,150),(196,404,120)): p,nn=b.hit((m*420,y,z),(-m,0,0)); dr=U(np.array([m*.18,-.35,-.9])); T([p-nn*12,p+dr*L*.5+nn*20,p+dr*L+nn*4],nn,70,'olive')
        for y,z,L in ((-300,420,170),(-350,440,180),(-400,424,176),(-446,392,170),(-330,370,150),(-388,372,160),(-452,340,140)): p,nn=b.hit((m*420,y,z),(-m,0,0)); dr=U(np.array([m*.12,-.6,-.8])); T([p-nn*12,p+dr*L*.5+nn*20,p+dr*L+nn*4],nn,70,'olive' if z>360 else 'oliveb')
        for x,y,z,g in ((178,-10+190,150,'F2'),(166,-552,160,'H3')): T([(m*x,y+8,z+22),(m*x,y-24,z),(m*x,y-34,z-44)],(0,-1,0),44,'oliveb',g+('L' if m>0 else 'R'))
        s='L' if m>0 else 'R'
        bone_ring((m*173,214,338),(0,.0,1),78,42,'F1'+s,1.12,20,17); bone_ring((m*180,234,200),(0,-.16,1),59,38,'F2'+s,1.08,18,15); bone_ring((m*181,258,98),(0,-.34,1),56,36,'F2'+s,1.10,18,15)
        bone_ring((m*164,-478,196),(0,.42,1),56,38,'H3'+s,1.1,16,14); bone_ring((m*167,-512,98),(0,-.26,1),54,34,'H3'+s,1.08,16,14)
        paw(m,m*182,318,'F3'+s); paw(m,m*168,-464,'H4'+s)
    # 背の骨板：中央の稜と左右の段
    top=lambda y,a:b.hit(np.array([0,y,412.])+np.array([np.sin(a),0,np.cos(a)])*340,-np.array([np.sin(a),0,np.cos(a)]))
    for i,y in enumerate(np.linspace(-20,-400,6)[::-1]):
        k=5-i; g='Spine' if y>-200 else 'Hips'
        for a,L,w,lift in ((62,172,92,.34),(34,192,108,.56),(0,212,142,.84)):
            for m in ((1,-1) if a else (1,)):
                p,nn=top(y+(34 if a==34 else 0),np.radians(m*a)); q=L*np.interp(k,[0,5],[1.08,.72]); dr=U(np.array([m*np.sin(np.radians(a))*.45,-1,0.])); T([p-dr*q*.12+nn*22,p+dr*q*.3+nn*(34+q*lift*.35),p+dr*q*.68+nn*(26+q*lift*.62),p+dr*q+nn*(18+q*lift*.8)],nn,w*np.interp(k,[0,5],[1.08,.76]),'bone',g,th=.17,wide=.38,n=9)
    # 尾
    tl=path3([(0,-380,420),(0,-500,398),(0,-630,340),(0,-740,312),(0,-840,346),(0,-930,372)],40); tr=interp([(0,96),(.3,74),(.55,52),(.8,42),(1,14)]); tan=U(np.gradient(tl,axis=0)); q=blob([[(*tl[i],tr(i/39)*.86,tr(i/39)*.86) for i in range(0,38,3)]],'oliveb','tail',7,.5,.8)
    for i,t in enumerate(np.linspace(.04,.93,13)):
        c=tl[int(t*39)]; e=tan[int(t*39)]; r=float(tr(t)); m=9 if t<.5 else 7
        for j in range(m):
            a=2*np.pi*(j+.5*(i%2))/m; up=np.cross([1.,0,0],e); up=up if up[2]>0 else -up; o=np.array([1.,0,0])*np.sin(a)+up*np.cos(a); L=R(130,175)*np.interp(t,[0,.5,1],[.95,1,1.15]); dn=np.array([0,0,-1.])*(.34 if t<.6 else -.10); e2=U(e+dn+(np.array([0,-.2,-.9]) if t>.8 and o[2]<.4 else 0)); s0=c+o*r*.7
            T([s0,s0+o*r*.42+e*L*.38,s0+o*r*.46+e*L*.4+e2*L*.36,s0+o*r*.40+e*L*.4+e2*L*.74],o,R(58,76),'olive' if (i+j)%3 else 'oliveb','tail')
    for i,t in enumerate(np.linspace(.08,.50,5)): c=tl[int(t*39)]; e=tan[int(t*39)]; r=float(tr(t)); up=np.cross([1.,0,0],e); up=up if up[2]>0 else -up; L=140-i*12; s=c+up*(r+16); T([s-e*12,s+e*L*.4+up*26,s+e*L+up*34],up,104-i*11,'bone','tail',th=.18,wide=.4)
    # 掴み腕（本人の右肩から背の上へ伸び、前へ垂れる）
    S,E,W,K=[np.array(q,float) for q in ((-150,60,480),(-262,10,722),(-338,168,716),(-368,262,668))]
    blob([[(*S,78,78),(*((S+E)/2+[-14,-10,0]),66,66),(*E,62,62)],[(*E,60,60),(*((E+W)/2+[0,0,8]),56,54),(*W,46,44)]],'brown','arm',6,.45,1.0,16)
    blob([[(*W,44,42),(*((W+K)/2),50,40),(*K,54,38)]]+[[(K[0]+o,K[1]+10-abs(o)*.2,K[2]-4,22,22),(K[0]+o*1.25,K[1]+48-abs(o)*.25,K[2]-14,19,19),(K[0]+o*1.35,K[1]+60-abs(o)*.25,K[2]-44,17,17)] for o in (-40,0,40)]+[[(K[0]+46,K[1]-40,K[2]-10,22,22),(K[0]+74,K[1]-22,K[2]-44,17,17)]],'brown','Hand',4,.45,1.0,8)
    for o in (-40,0,40): c=K+[o*1.35,60-abs(o)*.25,-46]; tube([c+[0,-2,12],c+[o*.08,18,-24],c+[o*.04,8,-78],c+[-o*.1,-34,-122]],[19,18,12,1.2],'boneflat','Hand',18,10)
    c=K+[76,-22,-46]; tube([c+[0,0,10],c+[8,10,-26],c+[2,8,-68],c+[-14,-4,-98]],[16,15,10,1.2],'boneflat','Hand',16,10)
    bone_ring(E*.42+W*.58+[0,0,6],W-E,58,38,'Arm2',1.0,6,14,(0,0,1)); bone_ring(W*.86+K*.14,K-W,48,32,'Hand',1.0,6,13,(0,0,1)); bone_ring(S*.30+E*.70+[-12,-8,0],E-S,68,40,'Arm1',1.0,8,15,(-1,0,0))
    ax=[(S+(E-S)*t,E-S) for t in np.linspace(.05,.95,5)]+[(E+(W-E)*t,W-E) for t in np.linspace(.05,.9,4)]
    for a in range(-80,81,40):
        for k in (0,1): o=U(np.array([-.45,-1,.1+.7*k])+np.array([np.sin(np.radians(a)),0,np.cos(np.radians(a))*.5])*.8); s0=E+o*44; T([s0,s0+o*34+[0,-26,-8],s0+o*30+[0,-70,-58]],o,56,'olive' if k else 'oliveb','Arm1')
    for i,(c,e) in enumerate(ax):
        e=U(e); g='Arm1' if i<5 else 'Arm2'; back=U(np.array([-.35,-1,.25]) if i<5 else np.array([-.4,-.5,1.])); back=U(back-e*(back@e)); sd=np.cross(e,back)
        for a in (-60,-20,20,60): o=back*np.cos(np.radians(a))+sd*np.sin(np.radians(a)); s0=c+o*46; dr=(-e if i<5 else -e*.6+np.array([0,0,-.2]))*.8+o*.35; dr=U(dr) if i>=5 else U(-e*.7+o*.5); T([s0,s0+o*20+dr*46,s0+o*14+dr*112],o,54,'olive' if (i+a//20)%3 else 'oliveb',g)
    for p in P:
        if p.name=='tuft' and not hasattr(p,'root'): p.root=p.v[0]
    return P
def specs():
    S={'olive':{'tex':'/tmp/gr_olive.png','mul':'#5a5688','th':.14},'oliveb':{'tex':'/tmp/gr_oliveb.png','mul':'#5a5688','th':.14},'cream':{'tex':'/tmp/gr_cream.png','mul':'#8c7086','th':.12},'bone':{'tex':'/tmp/gr_bone.png','mul':'#806c86','th':.12}}
    for n,b,s in (('brown',BR,'#4a3340'),('under','#66531f','#3b3340'),('creamf',CR,'#a98a88'),('nose','#6b4038','#3d2832'),('mouth','#3c1d28','#28141f'),('tongue','#c0545a','#7f3547'),('tooth','#fff3dc','#cdb5a8'),('boneflat',BN,'#a98f94'),('earin','#a8665a','#6d4048'),('dark','#231820','#1a1218')): S[n]={'base':b,'shade':s,'th':.03}
    S['red']={'base':'#ff2418','shade':'#ff2418','th':-1.5,'kind':3.0}; S['redhi']={'base':'#ffd9a0','shade':'#ffd9a0','th':-1.5,'kind':3.0}; return S
SC=.0052; NAME='granbauros'; AOK=(6.,90.); SZ={}
BONES=[('Root',None,(0,0,0)),('Hips','Root',(0,-340,410)),('Spine','Hips',(0,-150,420)),('Chest','Spine',(0,110,412)),('Neck','Chest',(0,330,440)),('Head','Neck',(0,425,490)),('Jaw','Head',(0,452,468)),('Arm1','Chest',(-150,60,480)),('Arm2','Arm1',(-262,10,722)),('Hand','Arm2',(-338,168,716)),('Claw','Hand',(-368,310,570))]
LEG={}
for m,s in ((1,'L'),(-1,'R')):
    BONES+=[('F1'+s,'Chest',(m*150,225,410)),('F2'+s,'F1'+s,(m*177,205,290)),('F3'+s,'F2'+s,(m*182,264,84)),('H1'+s,'Hips',(m*125,-385,390)),('H2'+s,'H1'+s,(m*160,-420,280)),('H3'+s,'H2'+s,(m*165,-498,180)),('H4'+s,'H3'+s,(m*167,-515,84))]
    LEG['F'+s]=['F1'+s,'F2'+s,'F3'+s]; LEG['H'+s]=['H1'+s,'H2'+s,'H3'+s,'H4'+s]
_tl=[(0,-400,415),(0,-520,390),(0,-640,336),(0,-740,312),(0,-840,346)]; BONES+=[('T%d'%i,'Hips' if i==0 else 'T%d'%(i-1),q) for i,q in enumerate(_tl)]
SEG=[('Hips',(0,-400,400),(0,-290,410),130),('Spine',(0,-190,420),(0,-20,420),140),('Chest',(0,80,412),(0,270,405),140),('Neck',(0,340,430),(0,390,440),110)]
for m,s in ((1,'L'),(-1,'R')): SEG+=[('F1'+s,(m*168,218,372),(m*176,208,312),62),('F2'+s,(m*178,215,265),(m*182,262,110),54),('F3'+s,(m*182,285,52),(m*182,330,36),62),('H1'+s,(m*138,-395,350),(m*152,-415,305),66),('H2'+s,(m*160,-430,262),(m*164,-480,205),52),('H3'+s,(m*166,-502,168),(m*167,-515,108),46),('H4'+s,(m*168,-490,50),(m*168,-455,36),58)]
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def weight(p,bi):
    V=p.v; W=np.zeros((len(V),len(bi))); g=p.grp
    if g=='tail':
        q=np.array(_tl+[(0,-940,372)],float); L=path3(q,51)[:,1:]; S=V if p.name!='tuft' else np.repeat(p.root[None],len(V),0)*.4+V*.6; y=np.stack([np.linalg.norm(S[:,1:]-c,axis=1) for c in L],1).argmin(1)/10.
        for i in range(5): W[:,bi['T%d'%i]]=np.maximum(0,1-np.abs(np.clip(y,.5,4.5)-.5-i))
        return W
    if g=='arm':
        S,E,K=[np.array(q,float) for q in ((-150,60,480),(-262,10,722),(-338,168,716))]; a=ss(-25,60,(V-E)@U(K-E))*ss(-125,-55,(V-E)@U(E-S)); h=ss(-20,20,(V-K)@U(K-E)); c=1-ss(-10,70,(V-S)@U(E-S)); W[:,bi['Hand']]=a*h; W[:,bi['Arm2']]=a*(1-h); W[:,bi['Arm1']]=(1-a)*(1-c); W[:,bi['Chest']]=(1-a)*c; return W
    if g!='skin': W[:,bi[g]]=1; return W
    R=V if p.name!='tuft' else np.repeat(p.root[None],len(V),0)
    for n,a,b,r in SEG:
        a,b=np.array(a,float),np.array(b,float); t=np.clip((R-a)@(b-a)/((b-a)@(b-a)),0,1); d=np.linalg.norm(R-a-t[:,None]*(b-a),axis=1)/r
        if n[-1] in 'LR':
            d=np.where(R[:,0]*a[0]<0,9,d)
            if p.name=='tuft': d=d+1.2   # 胴の毛は脚に引っぱられない
        W[:,bi[n]]=1/(.12+d)**6
    return W
def rest(): return dict(root=(0,0,0),pitch=0,chest=0,neck=0,head=0,yaw=0,roll=0,tail=[0]*5,wag=[0]*5,x={},**{k:(0,0,0) for k in ('FL','FR','HL','HR')})
def clips():
    S,C=np.sin,np.cos; O={}
    def mk(jaw=-14,a1=(0,0,0),a2=(0,0,0),h=(0,0,0),**k): d=rest(); d.update(k); d['x']={'Jaw':(jaw,0,0),'Arm1':a1,'Arm2':a2,'Hand':h}; return d   # jaw<0で閉じる（原型は大きく開いた口）
    n=12; idle=[(3.2*i/n,mk(-26+5*S(a),(3*S(a),0,2*S(a-.5)),(5*S(a-.8),0,0),(8*S(a-1.3),0,0),root=(0,0,-8+6*C(a)),chest=1.2*S(a),neck=2*S(a-.5),head=-2*S(a-1),yaw=3*S(a),tail=[3*S(a-.5*j) for j in range(5)],wag=[7*S(a-.7*j) for j in range(5)])) for i in range(n+1) for a in [2*np.pi*i/n]]; O['idle']=(3.2,idle); I=idle[0][1]
    def step(f,st,h): f%=1; return (st*(1-f/.32),0,0) if f<.64 else (-st+st*2*(1-C((f-.64)/.36*np.pi))/2,h*S((f-.64)/.36*np.pi),20*S((f-.64)/.36*np.pi))
    n=16; O['walk']=(1.25,[(1.25*i/n,mk(-22,(4*S(4*np.pi*f),0,0),(6*S(4*np.pi*f-.7),0,0),(8*S(4*np.pi*f-1.2),0,0),root=(0,0,-20+8*C(4*np.pi*f)),roll=2*S(2*np.pi*f),neck=4+3*S(4*np.pi*f),head=-3*S(4*np.pi*f),FL=step(f,62,56),HR=step(f+.25,62,46),FR=step(f+.5,62,56),HL=step(f+.75,62,46),tail=[3*S(4*np.pi*f-.6*j) for j in range(5)],wag=[6*S(2*np.pi*f-.7*j) for j in range(5)])) for i in range(n+1) for f in [i/n]])
    w=mk(-34,(-16,0,-6),(-10,0,0),(-10,0,0),root=(0,-70,-50),pitch=7,chest=3,neck=20,head=6,tail=[10,6,2,0,-4]); O['windup']=(.42,[(0,I),(.24,w),(.42,dict(w,root=(0,-84,-58)))])
    a=mk(0,(10,0,0),(14,0,0),(10,0,0),root=(0,120,-34),pitch=3,chest=2,neck=22,head=-32,FL=(40,0,0),FR=(24,0,0),tail=[-8,-4,4,6,6]); O['attack']=(.62,[(0,w),(.10,mk(-4,(0,0,0),(0,0,0),(0,0,0),root=(0,60,-10),neck=34,head=10,FL=(60,40,0))),(.18,a),(.40,dict(a,root=(0,112,-38))),(.62,I)])
    r=mk(4,(-20,0,-14),(-22,0,0),(-26,0,0),root=(0,-46,8),pitch=-7,chest=-6,neck=-18,head=-12,tail=[14,10,6,2,0]); O['roar']=(1.4,[(0,I),(.16,mk(-34,root=(0,-20,-34),neck=20,head=16)),(.34,r)]+[(.34+.08*i,dict(r,yaw=(2.5 if i%2 else -2.5),neck=-18+(1.5 if i%2 else 0))) for i in range(1,10)]+[(1.4,I)])
    sw=mk(-18,(-44,18,-34),(-30,0,-10),(-34,0,0),root=(0,-50,-10),pitch=-3,chest=-4,roll=-5,yaw=-10,neck=4,tail=[6]*5); O['swipe_windup']=(.5,[(0,I),(.32,sw),(.5,dict(sw,roll=-6.5))])
    s1=mk(0,(66,-14,20),(-34,0,8),(14,0,0),root=(0,64,-52),pitch=5,chest=5,roll=6,yaw=12,neck=6,head=-10,FL=(36,0,0),FR=(16,0,0)); O['swipe']=(.6,[(0,sw),(.11,s1),(.34,dict(s1,root=(0,70,-56))),(.6,I)])
    g=mk(-10,(56,0,14),(-16,0,0),(20,0,0),root=(0,30,-46),pitch=4,chest=3,neck=4,head=-6); O['grab']=(.35,[(0,sw),(.35,g)])
    n=10; hd=lambda a:mk(-20+6*S(a),(14+2*S(a),0,4),(26+3*S(a-.6),0,0),(6+4*S(a),0,0),root=(0,0,-10+6*C(a)),neck=-4+2*S(a),head=4,yaw=-10+3*S(a),tail=[3*S(a-.5*j) for j in range(5)],wag=[7*S(a-.7*j) for j in range(5)]); O['hold']=(3.0,[(3.0*i/n,hd(2*np.pi*i/n)) for i in range(n+1)])
    u=mk(0,(-14,0,-10),(-12,0,0),(-20,0,0),root=(0,-40,-16),pitch=-3,chest=-4,neck=-14,head=16,yaw=14,roll=4); O['hurt']=(.4,[(0,I),(.07,u),(.2,u),(.4,I)])
    # 技を2回止められて倒れこむ：前脚が折れ、頭と角が地面に落ちて荒い息をする。終わりぎわに起き上がる（ゲームの down=3.5秒と同じ長さ）
    dn=lambda a:mk(-4+7*S(a),(30,0,-22),(20,0,0),(12,0,0),root=(0,-20,-82+6*S(a)),pitch=5,chest=2+1.2*S(a),neck=22,head=-8-2*S(a),roll=3,yaw=8,FL=(60,0,0),FR=(108,0,0),tail=[-6,-4,-2,0,2])
    O['down']=(3.5,[(0,I),(.10,u),(.34,dict(dn(0),root=(0,-20,-92))),(.46,dict(dn(0),root=(0,-20,-74)))]+[(.6+.2*i,dn(2*np.pi*i/5)) for i in range(12)]+[(3.5,I)])
    O['die']=(.9,[(0,I),(.2,u),(.7,mk(-10,(30,0,-20),(30,0,0),(20,0,0),root=(0,0,-150),pitch=4,neck=24,head=10,roll=10)),(.9,mk(-10,(34,0,-24),(34,0,0),(20,0,0),root=(0,0,-165),pitch=5,neck=26,head=12,roll=12))])
    return O
# 前脚と後ろ脚の真ん中が原点に来るよう、全体を前へずらす
SH=np.array([0,130,0.]); BONES=[(n,p,tuple(np.array(q,float)+(SH if p else 0))) for n,p,q in BONES]
_parts,_weight=parts,weight
def parts():
    L=_parts()
    for p in L: p.v=p.v+SH
    return L
def weight(p,bi): p.v=p.v-SH; W=_weight(p,bi); p.v=p.v+SH; return W
VIEWS=((90,(0,0,400),900,(1660,830)),(0,(0,0,400),900,(1000,830)),(180,(0,0,400),900,(1000,830)),(35,(0,100,400),950,(1100,830)),(12,(0,560,470),520,(830,830)))
