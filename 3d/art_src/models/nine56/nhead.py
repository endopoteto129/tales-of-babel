# ナインの頭：設定画01の画素÷0.6（あご先 z=0、目 z=88）。髪は前髪、頬の房、左右のツインテール、アホ毛
import numpy as np, faceshade as FS, hair as HB, head as H, face, hairs as SH
from core import *; from cloth import ribbon,U; from cloth import path3 as curve3
face.RING='#0f2c5c'; face.IR0=(18,66,140); face.IR1=(96,196,240); face.PUP='#0a1c3c'; face.GL='#c8f2ff'; face.BROW='#b3762f'; face.INK='#2a1712'; face.EYE=(1.18,1.72,-1.5,5); face.BLUSH='#f2a08c'; face.NOSE='#b8503c'; face.LINE=1.35
face.FACES[:]=[('open',4,-3,'soft'),('shut',3,-3,'soft'),('open',-2,4,'shout'),('squeeze',-1,4,'grit'),('happy',5,-2,'smile'),('open',4,-2,'talk'),('wide',7,-2,'o'),('open',3,0,'smirk')]
def setup():
    H.SOCK=(-42,93,29,25,2.0); H.M_FACE=16.; H.P_FACE=2.4; H.P_JAW=1.62; H.JAW_Z=44.; H.CHIN=6.; H.NBD=(-36,-12,4); H.NMAT='neckd'
    HB.C=np.array([0,-14,138.]); HB.E=np.array([98,102,118.]); HB.WH=np.array([0,-10,250.]); H.NECK=(34,39); H.NOSE=[(48,91),(54,93.5),(59,98),(63,100.5),(68,97),(75,89.5),(84,84),(99,82)]
    # 横幅・横顔・斜め45度の輪郭の三つで形を決める。頬は目の横ではなく目の下（z=50〜60）で張り、そこからあご先へなめらかに下りる
    H.W=interp([(-2,4),(0,11),(3,17),(8,28.5),(17,44),(28,59),(36,66.5),(45,72.5),(60,78.6),(80,80.5),(100,81),(125,82),(150,82),(180,79),(205,70),(225,56),(238,38),(246,20),(250,6)])
    H.LOWM=.55
    H.F=interp([(-2,69),(0,72),(6,77),(14,81),(24,84.5),(36,87.5),(50,89),(62,88),(75,85.5),(90,84),(105,85),(125,88),(140,89),(155,87),(180,77),(205,63),(225,45),(238,28),(246,11),(250,-4)])
    H.S45=[(2,55),(8,62.5),(14,68.5),(20,73.8),(28,79.6),(36,83.8),(44,86.6),(52,88.2),(60,88.2),(70,86.8),(80,85),(90,85.2),(100,86.8),(112,88.6),(125,90.4),(140,90.6),(155,89),(180,81),(205,68),(225,51),(238,34),(246,18),(250,6)]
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
    W_,H_=2048,1024; im=Image.new('RGB',(W_,H_),'#f3b577'); d=ImageDraw.Draw(im); T=np.array([97,-60,192.])
    def on(p): p=np.array(p,float); e=U(p-HB.C); return HB.C+e*HB.rad(e,1)
    def px(P): q=capuv(P); return [(u*W_,(1-v)*H_) for u,v in q]
    def way(a,b,sag,n=40):   # a から b へ、面に沿って sag だけ下へたるむ道
        a,b=on(a),on(b); da,db=U(a-HB.C),U(b-HB.C); t=np.linspace(0,1,n); q=np.array([U(da*(1-k)+db*k) for k in t]); P=HB.C+q*np.array([HB.rad(e,1) for e in q])[:,None]; P[:,2]-=sag*np.sin(np.pi*t)**.9; return np.array([on(k) for k in P])
    def strip(P,Q,c): d.polygon(px(P)+px(Q)[::-1],fill=c)
    def line(P,w,c):
        q=np.array(px(P)); g=U(np.gradient(q,axis=0)); k=np.stack([-g[:,1],g[:,0]],1)*(w*np.sin(np.pi*np.linspace(.04,.99,len(q)))**.7)[:,None]; d.polygon([tuple(v) for v in q+k]+[tuple(v) for v in (q-k)[::-1]],fill=c)
    for m in (1,-1):
        M=np.array([m,1,1.]); c0=lambda z:np.array([m*.6,HB.C[1]-HB.E[1]*np.sqrt(max(.0,1-((z-138)/118)**2)),z]); TT=T*M
        low=way(c0(80),TT,30); bot=np.array([[m*x,y,6] for x,y in ((.6,-60),(30,-56),(60,-46),(90,-28),(97,-18))]); d.polygon(px(low)+[(W_/2+m*W_*.25,H_*.62),(W_/2+m*W_*.25,H_),(W_/2,H_)],fill='#9a5f38')
        for z,z1,g in ((102,92,30),(122,113,28),(150,140,20)): strip(way(c0(z),TT,g),way(c0(z1),TT,g+9),'#dc9a5c')
        for o,g,w in (((3,-40,250),2,2.6),((4,-4,256),-2,3),((8,30,250),-4,2.4),((60,66,200),0,3),((84,46,160),2,2.4),((95,16,120),6,3),((97,-14,90),10,2.6)): line(way(np.array(o)*M,TT,g),w,'#c08048')
        for z,x,l,h in ((182,40,20,13),(190,55,22,11),(178,68,14,9)):   # ぎざぎざの照り
            r=lambda x,z:on((m*x,HB.C[1]-np.sqrt(max(4,1-(x/98)**2-((z-138)/118)**2))*102 if 1-(x/98)**2-((z-138)/118)**2>0 else -20,z)); d.polygon(px([r(x-7,z+4),r(x,z+h),r(x+3,z+5),r(x+9,z+h*.7),r(x+7,z-3),r(x+1,z-l*.8),r(x-2,z-4)]),fill='#ffeccb')
    d.rectangle([W_/2-8,px([on(np.array([0,-80,76.]))])[0][1]+6,W_/2+8,H_],fill='#9a5f38'); line(np.array([on((0,-30-.1*0+HB.C[1]*0-abs(z-250)*1.0 if z>200 else HB.C[1]-100,z)) for z in np.linspace(252,46,50)]),2.6,'#a8662a'); im.save(path)
def cap():
    # 金と濃い茶の境目に頂点の列をそろえ、境目がギザギザにならないようにする
    na,n1,n2=96,22,14; nb=n1+n2; V=[]; F=[]; dark=[]
    def pt(a,ph): z=138+118*np.sin(ph); r=np.cos(ph) if ph>-.6 else np.interp(z,[4,30,72],[.36,.60,.825]); return HB.C+HB.E*np.array([np.sin(a)*r,np.cos(a)*r,np.sin(ph)])
    lim=lambda x:86-42*np.clip(1-abs(x)/85,0,1)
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
AX=np.array([(104,-66,196),(140,-105,228),(172,-145,180),(170,-160,110),(170,-165,40),(180,-168,-20),(185,-165,-80)],float)   # 結んだ髪の芯（本人の左側）
# ツインテールの房。設定画の正面図（x,z）と横図（y,z）から読んだ道。外へ大きく広がり、毛先は一つずつ別の高さで巻く
TAIL=[(52,[(104,-66,196),(130,-100,212),(156,-140,140),(150,-160,70),(156,-168,5),(186,-174,-48),(200,-172,-88),(180,-166,-112),(156,-164,-98)]),
      (54,[(104,-66,196),(126,-120,230),(146,-176,160),(150,-200,80),(148,-206,10),(166,-206,-58),(174,-188,-106),(154,-168,-116),(138,-158,-98)]),
      (50,[(104,-66,196),(130,-130,242),(150,-200,200),(158,-232,120),(166,-248,60),(188,-268,16),(204,-262,-18),(190,-240,-32),(174,-226,-14)]),
      (38,[(104,-66,196),(116,-80,182),(128,-90,120),(118,-95,60),(120,-95,14),(142,-96,-14),(162,-96,-6),(160,-96,16)]),
      (52,[(104,-66,196),(144,-112,230),(186,-150,172),(186,-165,100),(194,-170,42),(226,-172,-6),(244,-170,-44),(224,-166,-68),(200,-162,-52)]),
      (46,[(104,-66,196),(128,-84,216),(162,-104,170),(170,-112,110),(160,-112,58),(174,-112,16),(202,-112,2),(210,-112,26)]),
      (50,[(104,-66,196),(148,-100,240),(202,-130,202),(222,-140,132),(238,-140,78),(266,-136,40),(262,-132,6),(236,-130,4)]),
      (19,[(106,-66,200),(156,-104,248),(218,-134,206),(240,-142,130),(268,-140,84),(292,-136,72),(300,-134,92)]),
      (18,[(104,-66,190),(134,-90,190),(146,-110,110),(136,-118,40),(134,-120,-20),(152,-122,-52),(168,-122,-46)])]
def tail(m):
    """道に沿う大きな房を少ない数だけ重ねる"""
    ax=curve3(AX,60); M=np.array([m,1,1.]); X=ax*M; g='tail%d'%m
    def gf(v):   # 芯から外を向く向き。近い芯の点をならして使い、結び目では上と後ろへ寄せて、面のねじれを防ぐ
        v=np.atleast_2d(v); d=((v[:,None]-X[None])**2).sum(-1); q=np.exp(-(d-d.min(1,keepdims=True))/(2*30.**2)); q/=q.sum(1,keepdims=True); t=q@np.linspace(0,1,60); return U(v-q@X+np.outer(np.exp(-(t/.22)**2)*60,np.array([m*.55,-.35,.75]))+1e-6)
    def fit(i,l):   # 遠近で小さく見えるぶん外へ広げ、丈を詰め、毛先をもう一巻き先まで回す
        q=np.array(l,float); k=np.arange(len(q))>0; q[:,0]=104+(q[:,0]-104)*1.2; q[:,2]=np.where(q[:,2]<100,100+(q[:,2]-100)*.88,q[:,2]); q[:,1]-=k*(24 if i in(3,5) else 20 if i==2 else 0)
        a,b=q[-2]-q[-3],q[-1]-q[-2]; h=lambda v:np.array([v[0],v[2]]); c=np.arctan2(a[0]*b[2]-a[2]*b[0],h(a)@h(b)); r=lambda v,t:np.array([v[0]*np.cos(t)-v[2]*np.sin(t),v[1],v[0]*np.sin(t)+v[2]*np.cos(t)]); return np.vstack([q,q[-1]+r(b,c*.95)*.72])
    c=np.array([124,-100,206.])*M; e=U(np.array([38,-42,26.])*M); a=U(np.cross(e,[0,0,1.])); b=np.cross(a,e); V=[]; F=[]   # 結び目の根元のふくらみ。房の付け根と裏地を包んで隠す
    for i_ in range(13):
        ph=np.pi*i_/12
        for j_ in range(24): t_=2*np.pi*j_/24; V.append(c+e*(-np.cos(ph))*31+(a*np.cos(t_)+b*np.sin(t_))*np.sin(ph)*25)
    for i_ in range(12):
        for j_ in range(24): F.append((i_*24+j_,i_*24+(j_+1)%24,(i_+1)*24+(j_+1)%24,(i_+1)*24+j_))
    V=np.array(V); F=F if (normals(V,F)*(V-c)).sum()>0 else [f[::-1] for f in F]; q=Part('knot',V,F,'hair',np.array([[.04+.17*(j_%24)/23,.93-.42*i_/12] for i_ in range(13) for j_ in range(24)]),U(V-c),.8); q.grp=g; LK.append(q)
    for i,(w,l) in enumerate(TAIL): l=fit(i,l); A(w*(1.34 if w>30 else 1),[np.array(p)*M for p in l],g=g,gf=gf,**dict(th=.95 if w>30 else .8,fine=0,n=60,wide=.36,ku=0,horn=0,tp=1.9,dn_=.85,root=.4,under='hairsh'))
    for q in [q for q in LK if getattr(q,'grp','')==g and getattr(q,'under',False)==True and len(q.v)==300]:   # 結び目に近い裏面は濃い金。後ろから見て大きな紫の面にならないようにする
        q.tw=np.zeros(300)
        for j,b in enumerate((10,26,40,26,10)):   # 色の境目を房の先へ向かう舌の形にする
            t=np.interp(np.arange(60),[0,23,59],[0,b,59]); I=np.arange(60)*5+j; q.tw[I]=t/59
            for k in ('v','uv','n'): a_=np.array(getattr(q,k),float); a_[I]=np.stack([np.interp(t,np.arange(60),c_) for c_ in a_[I].T],1); setattr(q,k,a_)
        o=Part('lock',q.v,[f for f in q.f if max(f)<5*24],'hairdark',q.uv,q.n,1.15); q.f=[f for f in q.f if max(f)>=5*24]; o.olw=q.olw; o.grp=g; o.path=q.path; o.tw=q.tw; LK.append(o)
    for l in ([(102,-64,196),(122,-92,254),(166,-118,284),(218,-134,262),(248,-144,206),(238,-150,150),(222,-152,122)],[(104,-60,190),(150,-96,226),(222,-140,190),(250,-164,110),(226,-168,40),(196,-160,6),(206,-158,-18),(224,-160,-12)]): A(15,[np.array(p)*M for p in l],g=g,th=.75,n=30)   # 細い輪の毛
def build():
    setup(); LK.clear(); cap(); f=A
    # 前髪：中央の房は眉間へ集まり、左右の大きな房は目の上を空けて外へ流れる
    # 下の段（細め・奥）でおでこを覆い、上の段（太い房）を手前へ浮かせて重ねる。毛先は眉から上まぶたの手前まで
    lo=dict(th=.5,mat='hairlow',fine=0,under=None,ink=(2.,3.),tp=1.3,wide=.45)
    for x,w,z in ((-52,30,112),(-36,30,116),(-21,28,110),(14,26,112),(33,28,114),(50,30,110)): f(w,[(x*.25,28,253),(x*.72,84,212),(x*.98,99-abs(x)*.22,160),(x*1.0,97-abs(x)*.27,z)],**lo)
    hi=dict(th=.62,tp=1.3,wide=.46)
    f(50,[(-6,30,259),(-17,88,220),(-19,109,162),(-3,107,99)],**hi); f(46,[(8,30,259),(22,87,219),(33,107,164),(25,104,106)],**hi); f(42,[(-14,27,258),(-37,84,215),(-49,101,162),(-39,98,108)],**hi); f(34,[(4,30,259),(10,89,217),(17,112,164),(2,111,110)],**{**hi,'th':.7})
    f(38,[(16,26,258),(42,82,214),(60,95,160),(53,91,107)],**hi)
    # 上の段の間から手前へ流れる細い束。斜めに交わらせて厚みを出す
    fi=dict(th=.7,tp=1.2,wide=.4,fine=0); f(20,[(2,30,261),(-4,92,220),(0,117,164),(9,114,112)],**fi); f(18,[(-10,29,260),(-30,88,216),(-34,112,160),(-24,108,103)],**fi); f(18,[(12,28,260),(36,86,216),(47,107,160),(41,102,102)],**fi); f(16,[(-8,30,260),(-14,93,218),(-8,117,166),(-14,114,107)],**fi)
    for m in (1,-1):
        f(58,[(m*16,28,257),(m*50,82,218),(m*82,78,168),(m*102,54,124),(m*129,32,102)],th=.56); f(46,[(m*24,18,255),(m*70,62,206),(m*99,38,158),(m*131,14,123)])
        f(42,[(m*18,28,256),(m*58,76,204),(m*84,50,142),(m*93,28,92),(m*84,24,48)]); f(24,[(m*84,34,176),(m*98,16,112),(m*98,12,62),(m*88,18,24),(m*72,22,2)])
        def pj(x,y,z,l): d=U(np.array([x*m,y,z],float)-HB.C); return HB.C+d*HB.rad(d,l)
        TI=(m*101,-60,194); kw=dict(ink=(.45,.8),mass=.8,th=.12,wide=.42,root=.72,n=26,tp=1.9)   # 結び目へ引き寄せる房。上の房ほど上に重なる
        for i,(o,q,w) in enumerate((((97,-26,84),(103,-46,132),34),((96,6,106),(103,-22,142),38),((90,36,136),(103,-6,164),42),((78,50,172),(98,10,190),44))): f(w,[pj(*o,.88),pj(o[0]*.93+q[0]*.07,o[1]*.93+q[1]*.07,o[2]*.93+q[2]*.07,.985),pj((o[0]+q[0])/2+2,(o[1]+q[1])/2,(o[2]+q[2])/2,1.02),pj(*q,1.04),TI],**kw)
        for o,q,w in (((8,-106,84),(58,-98,136),38),((6,-112,134),(58,-98,172),40),((6,-104,186),(60,-88,206),40),((6,-70,228),(62,-60,222),40),((8,-20,250),(66,-26,220),40)): f(w,[pj(*o,.88),pj(o[0]*.93+q[0]*.07,o[1]*.93+q[1]*.07,o[2]*.93+q[2]*.07,.985),pj((o[0]+q[0])/2,(o[1]+q[1])/2-4,(o[2]+q[2])/2-3,1.025),pj(*q,1.045),TI],**kw)   # 後ろ頭：分け目から結び目へ
        for x,z,x1,z1,w in ((66,34,96,112,24),(54,24,88,112,25),(42,15,78,112,26),(31,7,66,106,26),(20,0,50,98,26),(11,-7,33,90,25),(3,-14,14,82,24)):   # えり足：首の中央の1点へV字に集まる、暗い毛束（heads_v5/nine/d.png）
            y=lambda a:-92+max(0,a-40)*.75
            f(w,[pj(x1,y(x1),z1,1.02),pj(x1*.72+x*.28,y(x1*.72+x*.28),z1*.70+z*.30,1.045),pj(x1*.32+x*.68,y(x1*.32+x*.68),z1*.32+z*.68,1.045),pj(x,y(x)+10,z,1.03),pj(x*.86,y(x)+16,z-16,1.0)],mat='napeg',under=None,fine=0,ink=(.5,.9),mass=.7,th=.22,wide=.45,root=.7 if x>30 else .12,n=24,tp=1.5)
        for x,z,w,dn,k in ((80,54,26,26,.10),(68,40,30,30,.14),(54,28,30,27,.18),(41,19,30,32,.2),(28,11,28,28,.22),(15,5,27,33,.25),(3,2,22,38,0.)):   # すその房：まっすぐな縁を隠し、中央へ寄りながら長短をつけて垂れる
            q=pj(x,y(x),z+12,1.075); f(w,[pj(x*1.12+3,y(x*1.12+3),z+58,1.0),pj(x*1.05+1,y(x),z+36,1.07),q,q+np.array([-m*x*k*.45,6,-dn*.55]),q+np.array([-m*x*k*1.3,11,-dn])],mat='napeg',under=None,fine=0,ink=(.5,.9),mass=.7,th=.3,wide=.45,root=.1,n=24,tp=1.25)
        for x,z,q,w in ((9,74,(56,-104,122),20),(24,72,(68,-98,128),17),(40,78,(80,-88,136),20),(56,80,(89,-76,142),16),(72,92,(96,-60,148),18)): f(w,[pj(x,-90+x*.2,z,.99),pj(x*.8+q[0]*.2,-94+x*.35,z+16,1.02),pj((x+q[0])/2,-94+x*.3,(z+q[2])/2+4,1.04),pj(*q,1.05),TI],**{**kw,'root':.06,'tp':1.3,'th':.2})   # その上に重なる金の毛。根元がとがり、境目がぎざぎざになる
        tail(m)
        f(36,[(m*48,76,214),(m*76,60,164),(m*89,34,128),(m*96,8,110),(m*99,-14,108)],th=.36,wide=.45); f(22,[(m*72,60,176),(m*88,38,130),(m*93,20,104),(m*95,8,84)],th=.36,wide=.4)   # こめかみから耳へかかる毛
    ah=[(4,2,248),(19,6,284),(4,26,312),(-32,54,314),(-64,76,294),(-76,86,262)]; an=U(np.cross(np.array(ah[4],float)-ah[0],np.array(ah[2],float)-ah[0])); an*=np.sign(an[1]); f(15,ah,th=.7,wide=.5,n=40,root=.3,gf=lambda v:np.broadcast_to(an,np.shape(np.atleast_2d(v))).copy())   # アホ毛：帯の面を弧の面にそろえ、ねじれを出さない
    for m in (1,-1):   # えり足の短い毛
        for x,y,z,w,dx in ((10,-60,40,15,4),(27,-56,42,16,3),(45,-46,46,16,3),(62,-34,54,15,2),(76,-22,64,13,0)): f(w*1.25,[(m*x,y-14,z+44),(m*x,y-7,z+10),(m*(x*.8),y-6,z-18-max(0,14-x*.3))],mat='napeg',under=None,fine=0,th=.35,wide=.3,tp=1.2)
    h=list(LK); S_=[]; HB.lockuv(h,('hair','napeg'))
    for p in h:
        if p.name=='cap': p.uv=capuv(p.v)
    FS.bake(h,path='/tmp/ni_face.png',tint=(.985,.80,.76),side=0,soft=11,fade=(56,76)); hd=H.head(); k_=[f for f in hd.f if max(hd.v[i][1] for i in f)<-24]; hd.f=k_; P=[hd,H.plate(60,-62,58)]+H.neck();   # 顔と耳は土台（nface.py）を使う。ここでは後ろ頭の地肌だけ残す
    import sys,os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); 
    for p in P:
        p.grp='head'
        if p.name.startswith('ear_in'): p.mat='earin'
    for m in (1,-1):
        c=np.array([m*116,-66,198.]); n=(m*.72,.66,.12); P+=flower(c+U(np.array(n))*14,n,30); M=lambda l:[(m*x,y,z) for x,y,z in l]
        P+=bow(c,n,[(M([(0,0,0),(-2,6,24),(-4,4,46)]),[12,28,8]),(M([(0,2,-6),(26,-4,-32),(46,-14,-54)]),[14,46,58]),(M([(0,2,-6),(14,2,-70),(22,-4,-140)]),[16,34,46]),(M([(0,-6,-6),(-8,-20,-60),(-6,-28,-120)]),[14,28,36])])
    return P+h+S_
def tex(path): captex('/tmp/ni_cap.png'); HB.cleantex(path,'#f5b476','#dc8f54','#93502c','#ffcf9a','#fff3dc','#cf8350',tipd=.7)
SPEC={'earin':{'base':'#e9a288','shade':'#e09478','th':-.5},'lash':{'base':'#2b1218','shade':'#2b1218','th':-.35},'neckd':{'base':'#dd9c8c','shade':'#d08c7e'},'hair':{'tex':'/tmp/ni_hair.png','mul':'#c89a74','th':.10},'haircap':{'tex':'/tmp/ni_cap.png','mul':'#c89a74','th':.10},'hairlow':{'tex':'/tmp/ni_hair.png','mul':'#a8704e','th':.55},'napeg':{'tex':'/tmp/ni_hair.png','mul':'#b58870','th':.4},'hairsh':{'base':'#a2683e','shade':'#81502f','th':.1},'hairdark':{'base':'#c98a52','shade':'#a06438','th':.1},'hairline':{'base':'#6a3c22','shade':'#4e2a1c'},'face':{'tex':'/tmp/ni_face.png','mul':'#e2a88f','th':-0.35},'skin':{'base':'#fdd6ba','shade':'#cf8d76','th':.02},'petal':{'base':'#fff8ea','shade':'#e0c8bc','th':.02},'yolk':{'base':'#fdb52c','shade':'#c97e24','th':.02},'org':{'base':'#e24a18','shade':'#9a2c1e','th':.02}}
