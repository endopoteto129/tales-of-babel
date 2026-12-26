# ナインの頭：設定画01の画素÷0.6（あご先 z=0、目 z=88）。髪は前髪、頬の房、左右のツインテール、アホ毛
import numpy as np, faceshade as FS, hair as HB, head as H, face, hairs as SH
from core import *; from cloth import ribbon,U; from cloth import path3 as curve3
face.RING='#0f2c5c'; face.IR0=(18,66,140); face.IR1=(96,196,240); face.PUP='#0a1c3c'; face.GL='#c8f2ff'; face.BROW='#b3762f'; face.INK='#2a1712'; face.EYE=(1.18,1.72,-1.5,5); face.BLUSH='#f2a08c'; face.NOSE='#b8503c'; face.LINE=1.35
face.FACES[:]=[('open',4,-3,'soft'),('shut',3,-3,'soft'),('open',-2,4,'shout'),('squeeze',-1,4,'grit'),('happy',5,-2,'smile'),('open',4,-2,'talk'),('wide',7,-2,'o'),('open',3,0,'smirk')]
def setup():
    H.SOCK=(-42,93,29,25,3.5); H.M_FACE=16.; H.P_FACE=2.4; H.P_JAW=1.62; H.JAW_Z=44.; H.CHIN=6.; H.NBD=(-36,-12,4); H.NMAT='neckd'
    HB.C=np.array([0,-14,138.]); HB.E=np.array([98,102,118.]); HB.WH=np.array([0,-10,250.]); H.NECK=(34,39); H.NOSE=[(48,91),(54,93.5),(59,98),(63,100.5),(68,97),(75,89.5),(84,84),(99,82)]
    H.W=interp([(-2,3),(0,8),(3,14),(8,25),(17,42),(28,58),(36,66),(45,72),(60,78),(80,81),(100,82),(125,83),(150,83),(180,80),(205,71),(225,56),(238,38),(246,20),(250,6)])
    H.F=interp([(-2,69),(0,73),(6,77),(14,79),(24,83),(33,88),(38,87),(46,90),(54,92),(62,91),(75,87),(90,83),(101,84),(115,88),(135,91),(155,87),(180,77),(205,63),(225,45),(238,28),(246,11),(250,-4)])
    H.B=interp([(-2,71),(0,65),(4,54),(9,38),(18,20),(27,4),(40,-4),(50,-14),(60,-24),(68,-40),(80,-68),(100,-96),(130,-110),(155,-112),(185,-104),(210,-88),(228,-64),(240,-42),(246,-26),(250,-12)])
LK=[]
def A(w,line,mat='hair',th=.42,n=22,wide=.5,g='head',**k):
    d=dict(ink=(.0,.25),mass=.5) if g=='head' else dict(ink=(.0,.2),mass=.6)
    un=k.pop('under',None); fine=k.pop('fine',None); B=HB.blade(w,line,mat=mat,under=un,th=th,n=n,wide=wide,**{**d,**k})
    if fine is None: fine=0 if w<40 else 1
    if fine: B=B+HB.wisps(B[0],w,fine,len(LK),mat,'hairsh' if g!='head' else None,k.get('gf'),fan=.5 if g=='head' else .8,size=(.24,.34))   # 大きな房の上に細い毛束
    for q in B: q.grp=g; LK.append(q)
def capuv(V): d=U((np.asarray(V,float)-HB.C)/HB.E); return np.stack([np.arctan2(d[:,0],-d[:,1])/(2*np.pi)+.5,np.arcsin(np.clip(d[:,2],-1,1))/np.pi+.5],1)   # 真後ろが絵の中央
def captex(path):
    """後ろ頭の絵。真ん中の分け目から結び目へ、引きそろえた髪の流れを描く。立体の房を重ねるより、設定画の滑らかな面に近い"""
    from PIL import Image,ImageDraw
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#f6b45c'); d=ImageDraw.Draw(im); T=np.array([97,-60,192.])
    def on(p): p=np.array(p,float); e=U(p-HB.C); return HB.C+e*HB.rad(e,1)
    def px(P): q=capuv(P); return [(u*W_,(1-v)*H_) for u,v in q]
    def way(a,b,sag,n=40):   # a から b へ、面に沿って sag だけ下へたるむ道
        a,b=on(a),on(b); da,db=U(a-HB.C),U(b-HB.C); t=np.linspace(0,1,n); q=np.array([U(da*(1-k)+db*k) for k in t]); P=HB.C+q*np.array([HB.rad(e,1) for e in q])[:,None]; P[:,2]-=sag*np.sin(np.pi*t)**.9; return np.array([on(k) for k in P])
    def strip(P,Q,c): d.polygon(px(P)+px(Q)[::-1],fill=c)
    def line(P,w,c):
        q=np.array(px(P)); g=U(np.gradient(q,axis=0)); k=np.stack([-g[:,1],g[:,0]],1)*(w*np.sin(np.pi*np.linspace(.04,.99,len(q)))**.7)[:,None]; d.polygon([tuple(v) for v in q+k]+[tuple(v) for v in (q-k)[::-1]],fill=c)
    for m in (1,-1):
        M=np.array([m,1,1.]); c0=lambda z:np.array([m*.6,HB.C[1]-HB.E[1]*np.sqrt(max(.0,1-((z-138)/118)**2)),z]); TT=T*M
        low=way(c0(74),TT,34); bot=np.array([[m*x,y,6] for x,y in ((.6,-60),(30,-56),(60,-46),(90,-28),(97,-18))]); d.polygon(px(low)+[(W_/2+m*W_*.36,H_*.62),(W_/2+m*W_*.36,H_),(W_/2,H_)],fill='#e2a03c')
        for z,z1,g in ((58,40,30),(100,86,30),(150,140,20)): strip(way(c0(z),TT,g),way(c0(z1),TT,g+9),'#e2a03c' if z>70 else '#c8842f')
        for z,g,w in ((222,-6,2.2),(196,4,3),(164,14,2.4),(132,24,3.4),(100,30,2.6),(66,34,3.2),(40,34,2.4)): line(way(c0(z),TT,g),w,'#b06c2c')
        for o,g,w in (((3,-40,250),2,2.6),((4,-4,256),-2,3),((8,30,250),-4,2.4),((60,66,200),0,3),((84,46,160),2,2.4),((95,16,120),6,3),((97,-14,90),10,2.6),((84,-46,50),18,2.4),((60,-70,34),24,3)): line(way(np.array(o)*M,TT,g),w,'#c98a38')
        for z,x,l,h in ((186,22,26,16),(182,40,20,13),(190,55,22,11),(178,68,14,9)):   # ぎざぎざの照り
            r=lambda x,z:on((m*x,HB.C[1]-np.sqrt(max(4,1-(x/98)**2-((z-138)/118)**2))*102 if 1-(x/98)**2-((z-138)/118)**2>0 else -20,z)); d.polygon(px([r(x-7,z+4),r(x,z+h),r(x+3,z+5),r(x+9,z+h*.7),r(x+7,z-3),r(x+1,z-l*.8),r(x-2,z-4)]),fill='#ffe9a4')
    line(np.array([on((0,-30-.1*0+HB.C[1]*0-abs(z-250)*1.0 if z>200 else HB.C[1]-100,z)) for z in np.linspace(252,24,50)]),2.6,'#a8662a'); im.save(path)
def cap():
    # 金と濃い茶の境目に頂点の列をそろえ、境目がギザギザにならないようにする
    na,n1,n2=96,22,14; nb=n1+n2; V=[]; F=[]; dark=[]
    def pt(a,ph): z=138+118*np.sin(ph); r=np.cos(ph) if ph>-.6 else np.interp(z,[4,30,72],[.36,.60,.825]); return HB.C+HB.E*np.array([np.sin(a)*r,np.cos(a)*r,np.sin(ph)])
    lim=lambda x:134-60*np.clip(1-abs(x)/85,0,1)
    P0=[]
    for j in range(na):
        a=2*np.pi*j/na; b=abs((a+np.pi)%(2*np.pi)-np.pi); zl=np.interp(b,[0,.7,1.1,1.42,1.62,1.80,2.12,np.pi],[196,184,128,110,98,66,34,26]); lo=np.arcsin(np.clip((zl-138)/118,-.99,1))
        q=np.linspace(np.pi/2,lo,400); o=[k for k in q if (lambda p:p[2]<lim(p[0]))(pt(a,k))]; ph0=o[0] if o else lo; dark.append(bool(o)); P0.append((a,ph0,lo))
    for i in range(nb+1):
        for a,ph0,lo in P0: V.append(pt(a,np.pi/2+(ph0-np.pi/2)*i/n1 if i<=n1 else ph0+(lo-ph0)*(i-n1)/n2))
    V=np.array(V); D=[]
    for i in range(nb):
        for j in range(na):
            if i>=n1 and not (dark[j] and dark[(j+1)%na]): continue
            (F if i<n1 else D).append((i*na+j,i*na+(j+1)%na,(i+1)*na+(j+1)%na,(i+1)*na+j))
    if (normals(V,F+D)*(V-HB.C)).sum()<0: F=[f[::-1] for f in F]; D=[f[::-1] for f in D]
    g=U((V-HB.C)/HB.E**2)
    for nm,mt,fs in (('cap','haircap',F),('capd','haircap',D)): p=Part(nm,V,fs,mt,capuv(V),g,.8); p.grp='head'; LK.append(p)
def flower(c,n,r,k=5,grp='head'):
    n=U(np.array(n,float)); a=U(np.cross([0,0,1.],n)); b=np.cross(n,a); c=np.array(c,float); P=[]
    for i in range(k):
        t=np.pi/2+2*np.pi*i/k; u=a*np.cos(t)+b*np.sin(t); s=np.cross(n,u); o=c+u*r*.60; e=[o+u*np.cos(q)*r*.46+s*np.sin(q)*r*.36-n*r*.03 for q in np.linspace(0,2*np.pi,13)[:-1]]; V=np.array([o+n*r*.16]+e+[o-n*r*.10]); F=[(0,1+j,1+(j+1)%12) for j in range(12)]
        if normals(V[:13],F)[0]@n<0: F=[f[::-1] for f in F]
        F+=[(13,)+tuple(f[1:][::-1]) for f in F]; P.append(Part('petal',V,F,'petal',None,None,.9))
    P.append(SH.lathe(c,n,[(r*.02,r*.34),(r*.16,r*.30),(r*.25,r*.16),(r*.25,-.02*r)],'yolk',12,.6))
    for p in P: p.grp=grp
    return P
def bow(c,n,parts,mat='org',grp='head'):   # parts: (ずれの折れ線, 幅の列)
    P=[]; n=U(np.array(n,float))
    for l,w in parts: q=curve3(np.array(c,float)+np.array(l,float),12); P+=ribbon('bow',q,np.tile(n,(12,1)),np.interp(np.linspace(0,1,12),np.linspace(0,1,len(w)),w),4,mat,1.0)
    dk={'org':'orgd','cream':'creamsh'}.get(mat)
    for l,w in parts:   # 結び目から放射状に広がるしわ
        if max(w)<26 or not dk: continue
        q=curve3(np.array(c,float)+np.array(l,float),12); wd=np.interp(np.linspace(0,1,12),np.linspace(0,1,len(w)),w); sd=U(np.cross(U(np.gradient(q,axis=0)),n))
        for a,t1,ww in ((-.30,.62,2.6),(.06,.80,3.2),(.33,.55,2.4)):
            k=np.linspace(.10,t1,9); r=np.stack([np.interp(k,np.linspace(0,1,12),(q+sd*(wd*a)[:,None])[:,i]) for i in range(3)],1)+n*3.7; P+=ribbon('fold',r,np.tile(n,(9,1)),ww*np.sin(np.pi*np.linspace(.12,.98,9))**.8+.15,.7,dk,0)
    for p in P: p.grp=grp
    return P
AX=np.array([(100,-62,196),(132,-112,238),(186,-158,206),(212,-188,128),(198,-188,50),(170,-170,-8),(180,-178,-66),(200,-184,-108)],float)   # 結んだ髪の芯（本人の左側）
def tail(m):
    """芯に沿ってうねる太い房を少ない数で重ね、毛先は一つずつ丸く巻く"""
    ax=curve3(AX,60); M=np.array([m,1,1.]); X=ax*M
    def gf(v): v=np.atleast_2d(v); k=((v[:,None]-X[None])**2).sum(-1).argmin(1); return U(v-X[k]+1e-6)
    tn=U(np.gradient(ax,axis=0)); a1=U(np.cross(tn,[0,1.,0])); a2=np.cross(a1,tn); g='tail%d'%m
    R=lambda t:np.interp(t,[0,.10,.28,.5,.7,.88,1],[4,24,42,40,32,30,30])
    def lk(ph,t1,w,rho,r0=1.0,arc=200,out=1.0,mat='hair',**k):   # ph=芯のまわりの角度, t1=どこまで下がるか, rho=毛先の巻きの半径, out=巻く向き（1=外, -1=内）
        P=[]; aa=lambda t:np.radians(ph+22*np.sin(t*6.5+ph*.03))
        for t in np.linspace(0,t1,7): i=min(int(t*59),59); a=aa(t); sway=26*np.sin(t*9.5+.4)*np.clip(t*1.6,0,1); P.append(ax[i]+(a1[i]*np.cos(a)+a2[i]*np.sin(a))*R(t)*r0+a1[i]*sway)
        i=min(int(t1*59),59); a=aa(t1); o=(a1[i]*np.cos(a)+a2[i]*np.sin(a))*out; o=U(o*[1,1,.0]+1e-6); d=U(U(P[-1]-P[-2])*[.5,.5,1]); o=U(o-d*(o@d)); e=P[-1]
        for q in np.radians(np.linspace(30,arc,5)): P.append(e+o*rho*(1-np.cos(q))+d*rho*1.15*np.sin(q))
        A(w,[p*M for p in P],mat,g=g,gf=gf,**{**dict(th=.42,n=62,wide=.42,ku=0,horn=.2,tp=2.1,dn_=.78,root=.35,under='hairsh'),**k})
    for ph,t1,w,rho,o in ((100,.93,58,33,1),(220,.84,52,29,1),(340,.77,52,28,-1)): lk(ph,t1,w,rho,.55,out=o)        # 芯：一番下まで届く房
    for ph,t1,w,rho,o in ((30,.63,50,27,1),(155,.57,50,27,1),(280,.68,50,27,1)): lk(ph,t1,w,rho,.88,out=o)       # 中段
    for ph,t1,w,rho,o in ((60,.40,56,23,1),(130,.47,54,25,1),(195,.36,54,22,1),(255,.45,54,25,1),(325,.34,56,22,1)): lk(ph,t1,w,rho,1.05,out=o)   # 表のふくらみ
    for l in ([(102,-64,196),(122,-92,254),(166,-118,284),(218,-134,262),(248,-144,206),(238,-150,150),(222,-152,122)],[(104,-70,196),(120,-118,262),(150,-180,272),(182,-232,226),(196,-256,160),(186,-246,104),(178,-232,84)],[(104,-60,190),(150,-96,226),(222,-140,190),(250,-164,110),(226,-168,40),(196,-160,6),(206,-158,-18),(224,-160,-12)]): A(15,[np.array(p)*M for p in l],g=g,th=.75,n=30)   # 細い輪の毛
def build():
    setup(); LK.clear(); cap(); f=A
    # 前髪：中央の房は眉間へ集まり、左右の大きな房は目の上を空けて外へ流れる
    f(48,[(-6,30,257),(-15,88,218),(-17,112,162),(-9,116,107)]); f(40,[(8,30,257),(18,88,216),(24,112,168),(25,113,129)]); f(34,[(-12,28,256),(-26,86,212),(-31,108,166),(-28,112,127)]); f(26,[(2,30,257),(3,92,214),(6,114,164),(9,117,121)],th=.5)
    for m in (1,-1):
        f(58,[(m*16,28,257),(m*50,82,218),(m*80,74,168),(m*100,52,124),(m*129,32,102)]); f(46,[(m*24,18,255),(m*70,62,206),(m*99,38,158),(m*131,14,123)])
        f(42,[(m*18,28,256),(m*56,82,204),(m*79,68,142),(m*87,52,92),(m*77,50,52)]); f(24,[(m*82,40,176),(m*96,30,112),(m*95,30,62),(m*84,34,26),(m*68,34,6)])
        def pj(x,y,z,l): d=U(np.array([x*m,y,z],float)-HB.C); return HB.C+d*HB.rad(d,l)
        TI=(m*101,-60,194); kw=dict(ink=(.45,.8),mass=.8,th=.12,wide=.42,root=.72,n=26,tp=1.9)   # 結び目へ引き寄せる房。上の房ほど上に重なる
        for i,(o,q,w) in enumerate((((97,-26,84),(103,-46,132),34),((96,6,106),(103,-22,142),38),((90,36,136),(103,-6,164),42),((78,50,172),(98,10,190),44))): f(w,[pj(*o,.88),pj(o[0]*.93+q[0]*.07,o[1]*.93+q[1]*.07,o[2]*.93+q[2]*.07,.985),pj((o[0]+q[0])/2+2,(o[1]+q[1])/2,(o[2]+q[2])/2,1.02),pj(*q,1.04),TI],**kw)
        for o,q,w in (((14,-92,34),(62,-88,96),34),((8,-106,84),(58,-98,136),38),((6,-112,134),(58,-98,172),40),((6,-104,186),(60,-88,206),40),((6,-70,228),(62,-60,222),40),((8,-20,250),(66,-26,220),40)): f(w,[pj(*o,.88),pj(o[0]*.93+q[0]*.07,o[1]*.93+q[1]*.07,o[2]*.93+q[2]*.07,.985),pj((o[0]+q[0])/2,(o[1]+q[1])/2-4,(o[2]+q[2])/2-3,1.025),pj(*q,1.045),TI],**kw)   # 後ろ頭：分け目から結び目へ
        tail(m)
    ah=[(4,2,248),(19,6,284),(4,26,312),(-32,54,314),(-64,76,294),(-76,86,262)]; an=U(np.cross(np.array(ah[4],float)-ah[0],np.array(ah[2],float)-ah[0])); an*=np.sign(an[1]); f(15,ah,th=.7,wide=.5,n=40,root=.3,gf=lambda v:np.broadcast_to(an,np.shape(np.atleast_2d(v))).copy())   # アホ毛：帯の面を弧の面にそろえ、ねじれを出さない
    for m in (1,-1):   # えり足の短い毛
        for x,y,z,w,dx in ((10,-60,40,15,4),(27,-56,42,16,3),(45,-46,46,16,3),(62,-34,54,15,2),(76,-22,64,13,0)): f(w,[(m*x,y-12,z+34),(m*x,y-5,z+8),(m*(x+dx),y-6,z-16)],mat='hair',th=.35,wide=.3,tp=1.2)
    h=list(LK); S_=[]; HB.lockuv(h)
    for p in h:
        if p.name=='cap': p.uv=capuv(p.v)
    FS.bake(h,path='/tmp/ni_face.png',tint=(.985,.80,.76),side=0,soft=11,fade=(56,76)); hd=H.head(); P=[hd]+H.ears(); import sys,os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); import eyekit; P+=eyekit.lash(hd)
    for p in P:
        p.grp='head'
        if p.name.startswith('ear_in'): p.mat='earin'
    for m in (1,-1):
        c=np.array([m*116,-66,198.]); n=(m*.72,.66,.12); P+=flower(c+U(np.array(n))*14,n,30); M=lambda l:[(m*x,y,z) for x,y,z in l]
        P+=bow(c,n,[(M([(0,0,0),(-2,6,24),(-4,4,46)]),[12,28,8]),(M([(0,2,-6),(26,-4,-32),(46,-14,-54)]),[14,46,58]),(M([(0,2,-6),(14,2,-70),(22,-4,-140)]),[16,34,46]),(M([(0,-6,-6),(-8,-20,-60),(-6,-28,-120)]),[14,28,36])])
    return P+h+S_
def tex(path): captex('/tmp/ni_cap.png'); HB.cleantex(path,'#f8a84c','#e48c38','#9c501e','#ffbc68','#ffe9b2','#de8336',tipd=.5)
SPEC={'earin':{'base':'#e9a288','shade':'#e09478','th':-.5},'lash':{'base':'#2b1218','shade':'#2b1218','th':-.35},'neckd':{'base':'#c47a62','shade':'#b86a54'},'hair':{'tex':'/tmp/ni_hair.png','mul':'#c89a74','th':.10},'haircap':{'tex':'/tmp/ni_cap.png','mul':'#c89a74','th':.10},'hairsh':{'base':'#4b3242','shade':'#38253a','th':.1},'hairdark':{'base':'#b06c2a','shade':'#80491f','th':.1},'hairline':{'base':'#6a3c22','shade':'#4e2a1c'},'face':{'tex':'/tmp/ni_face.png','mul':'#e2a88f','th':-0.35},'skin':{'base':'#fdd6ba','shade':'#cf8d76','th':.02},'petal':{'base':'#fff8ea','shade':'#e0c8bc','th':.02},'yolk':{'base':'#fdb52c','shade':'#c97e24','th':.02},'org':{'base':'#e24a18','shade':'#9a2c1e','th':.02}}
