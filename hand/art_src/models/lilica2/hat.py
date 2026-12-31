# リリカの帽子。つばの縁、山の軸、リボン、ゴーグルの位置を concept/04_lilica_v2.png の3方向から取った（単位は頭）
import numpy as np; from PIL import Image,ImageDraw; from scipy.interpolate import CubicSpline as CS, PchipInterpolator as PI
rgb=lambda s:tuple(int(s[i:i+2],16) for i in (1,3,5))
NAVY,NAVD,GOLD,GOLDD,RED,REDD,UND,UNDD='#3b3052','#2a2139','#f6b054','#c67c38','#a62e42','#6b1f33','#4c2b37','#2d1d2c'
# つばの縁：方角（0=前、90=本人の左）-> x,y,z
EDGE=[(0,11,262,192),(27,109,215,138),(62,221,120,108),(93,350,-20,80),(135,262,-268,2),(158,126,-350,4),(180,0,-380,40),(202,-128,-350,36),(225,-240,-272,34),(262,-358,-50,150),(287,-297,92,226),(302,-240,150,246),(333,-130,264,276)]   # 本人の右前が高く、左前が低い（正面の絵の縁の線と、横の絵の手前と奥の縁から）
RC=np.array([10.,-70.,238.]); RA,RB=106.,112.     # 帯の輪の中心と半径
_n=np.array([.13,-.40,1.]); _n/=np.linalg.norm(_n); _x=np.cross([0,1.,0],_n); _x/=np.linalg.norm(_x); _y=np.cross(_n,_x)
_e=np.array(EDGE+[(360,*EDGE[0][1:])],float); EC=CS(_e[:,0],_e[:,1:],bc_type='periodic')
def ring(a,r=1.,up=0.): t=np.radians(a); return RC+_x*np.sin(t)*RA*r+_y*np.cos(t)*RB*r+_n*up
def brim(a,s):
    """つばの表面。s=0 帯の下、1 縁"""
    p=ring(a); q=EC(a%360); o=p+(q-p)*s; o[2]-=(8+14*(1-np.cos(np.radians(a)))/2)*np.sin(np.pi*s)*(1-s*.55); return o
def grid(P,close=True,flip=None):
    n,m=P.shape[:2]; i=np.arange(n-1)[:,None]*m+np.arange(m-1)[None]; F=np.concatenate([np.stack([i,i+m,i+m+1],-1).reshape(-1,3),np.stack([i,i+m+1,i+1],-1).reshape(-1,3)]); return F
def uvg(n,m): return np.stack(np.broadcast_arrays(np.linspace(0,1,m)[None],np.linspace(0,1,n)[:,None]),-1).reshape(-1,2)
def orient(v,F,c):
    q=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); return F if (q*(v[F].mean(1)-c)).sum()>0 else F[:,::-1]
def sweep(P,N,w,h,tex,ol=2.4,m=9,fork=0.,**k):
    """中心線 P、面の向き N、幅 w、厚み h の平たい帯（リボン）"""
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); S=np.cross(T,N); S/=np.linalg.norm(S,axis=1,keepdims=True); N=np.cross(S,T); u=np.linspace(-1,1,m); V=[];U=[]
    for sd in (1,-1):
        for x in (u if sd>0 else u[::-1]): V.append(P-T*(fork*(1-abs(x))*np.linspace(0,1,len(P))**4)[:,None]+S*(w*x/2)[:,None]+N*(sd*h/2*(1-.55*x**4))); U.append(np.stack([np.full(len(P),(x+1)/2),np.linspace(0,1,len(P))],1))
    V=np.stack(V,1); U=np.stack(U,1); V=np.concatenate([V,V[:,:1]],1); U=np.concatenate([U,U[:,:1]],1); v=V.reshape(-1,3); F=grid(V); c=np.repeat(P,V.shape[1],0); q=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); F=F if (q*(v[F].mean(1)-c[F[:,0]])).sum()>0 else F[:,::-1]
    return dict(v=v,f=F,uv=U.reshape(-1,2),tex=tex,ol=ol,**k)
def paint(o):
    """つばの表と裏（横=方角、縦=内から外）、リボン、山の絵"""
    W,H_=2048,640; PX=lambda a,s:((a%360)/360*W,s*H_)
    def star(d,a0,s0,k,c):   # 縁の金の飾り。中心から4方へ伸びる蔓
        for sg in (1,-1):
            for q in (((0,0),(7,-.05),(16,-.02),(27,.10)),((0,0),(5,.05),(9,.13),(12,.20)),((0,0),(3,-.10),(1.,-.20),(-1,-.36))):
                p=CS(np.linspace(0,1,4),np.array(q,float))(np.linspace(0,1,200)); [d.ellipse([x-r,y-r,x+r,y+r],fill=c) for (x,y),r in zip([PX(a0+sg*x*k,s0+y) for x,y in p],np.interp(np.linspace(0,1,200),[0,.5,1],[22,19,7]))]
        x,y=PX(a0,s0); d.polygon([(x,y-90),(x+46,y),(x,y+90),(x-46,y)],fill=c)
    for nm,b,dk in (('top',NAVY,NAVD),('und',UND,UNDD)):
        im=Image.new('RGB',(W*2,H_*2),rgb(b)); d=ImageDraw.Draw(im); PX=lambda a,s:((a%360)/360*W*2,s*H_*2); xs=np.arange(0,W*2+8,8); ang=xs/(W*2)*360
        lim=.13+.05*np.sin(np.radians(ang*3+40)) if nm=='top' else .56+.10*np.cos(np.radians(ang-250)); d.polygon([(0,0)]+[(x,l*H_*2) for x,l in zip(xs,lim)]+[(W*2,0)],fill=rgb(dk)); star(d,262,.80,1.,rgb(GOLD)); 
        if nm=='top': star(d,80,.84,.7,rgb(GOLD))
        d.rectangle([0,H_*2*.915,W*2,H_*2],fill=rgb(GOLD)); d.rectangle([0,H_*2*.903,W*2,H_*2*.915],fill=rgb('#1d1524')); im.resize((W,H_),Image.LANCZOS).save(o+'_h%s.png'%nm)
    im=Image.new('RGB',(1024,1024),rgb(NAVY)); d=ImageDraw.Draw(im)
    for p in ([(80,1000),(130,640),(190,520),(170,760),(150,1000)],[(420,1010),(470,700),(560,470),(540,740),(520,1000)],[(700,620),(760,430),(840,330),(810,520),(740,660)],[(250,420),(330,300),(420,260),(360,360)],[(880,1000),(910,760),(960,640),(950,1000)]): d.polygon(p,fill=rgb(NAVD))
    im.resize((512,512),Image.LANCZOS).save(o+'_hcrown.png')
    im=Image.new('RGB',(1024,512),rgb(RED)); d=ImageDraw.Draw(im)   # 輪の絵：横=断面を一周（0と1024=表の中央、256=上、768=下）、縦=結び目から先
    for x0 in (0,512,1024): sg=1 if x0!=512 else -1; d.polygon([(x0-150,60),(x0-190,250),(x0-215,440),(x0-150,512),(x0-60,512),(x0-70,330),(x0-110,170)] if sg>0 else [(x0+150,60),(x0+190,250),(x0+215,440),(x0+150,512),(x0+60,512),(x0+70,330),(x0+110,170)],fill=rgb(REDD)); d.line([(x0-sg*q,y) for q,y in ((130,60),(88,170),(48,330),(38,512))],fill=rgb(GOLD),width=34)
    for x0 in (0,512,1024): d.polygon([(x0+40,30),(x0+60,30),(x0+78,230)],fill=rgb(REDD)); d.polygon([(x0-24,30),(x0-4,30),(x0+10,200)],fill=rgb(REDD))
    im.save(o+'_hloop.png')
    im=Image.new('RGB',(256,1024),rgb(RED)); d=ImageDraw.Draw(im); d.polygon([(100,0),(150,0),(128,420)],fill=rgb(REDD)); d.polygon([(160,300),(190,300),(200,960),(175,960)],fill=rgb('#8c2738')); [d.rectangle(q,fill=rgb(GOLD)) for q in ([0,0,28,1024],[228,0,256,1024],[0,960,256,1024])]; im.save(o+'_htail.png')
    im=Image.new('RGB',(64,128),rgb(RED)); d=ImageDraw.Draw(im); d.rectangle([0,0,64,14],fill=rgb('#e07a4a')); d.rectangle([0,104,64,128],fill=rgb('#84253a')); im.save(o+'_hband.png')
def torus(c,n,R,r,tex,m=36,k=10,squ=1.,**kw):
    n=np.array(n,float); n/=np.linalg.norm(n); a=np.cross([0,0,1.],n); a/=np.linalg.norm(a); b=np.cross(n,a); t=np.linspace(0,2*np.pi,m+1); s=np.linspace(0,2*np.pi,k+1); d=np.cos(t)[:,None]*a+np.sin(t)[:,None]*b; V=c+d[:,None]*(R+r*np.cos(s))[None,:,None]+n*(r*squ*np.sin(s))[None,:,None]; v=V.reshape(-1,3); F=grid(V); cc=np.repeat(c+d*R,k+1,0); q=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]); F=F if (q*(v[F].mean(1)-cc[F[:,0]])).sum()>0 else F[:,::-1]; return dict(v=v,f=F,tex=tex,**kw)
def disc(c,n,R,tex,m=32,dome=6.,**kw):
    n=np.array(n,float); n/=np.linalg.norm(n); a=np.cross([0,0,1.],n); a/=np.linalg.norm(a); b=np.cross(n,a); t=np.linspace(0,2*np.pi,m+1); r=np.linspace(0,1,5); V=c+(np.cos(t)[None,:,None]*a+np.sin(t)[None,:,None]*b)*(R*r)[:,None,None]+n*(dome*(1-r**2))[:,None,None]; v=V.reshape(-1,3); return dict(v=v,f=orient(v,grid(V),c-n*30),uv=np.stack([.5+.5*(np.cos(t)[None]*r[:,None]),.5+.5*(np.sin(t)[None]*r[:,None])],-1).reshape(-1,2),tex=tex,**kw)
def lens(o):
    im=Image.new('RGB',(256,256),rgb('#8f7aa6')); d=ImageDraw.Draw(im); d.ellipse([-10,-60,266,170],fill=rgb('#6d5a85')); d.ellipse([-30,30,250,330],fill=rgb('#9c89b4')); d.polygon([(40,150),(70,150),(140,40),(110,40)],fill=rgb('#cdc3dc')); im.save(o+'_hlens.png')
def parts(o):
    """o=絵の置き場。[(名前,部品)]"""
    P=[]; A=np.linspace(0,360,97); S=np.r_[np.linspace(0,.9,13),.96,1.]; cen=RC-_n*60
    B=np.array([[brim(a,s) for a in A] for s in S]); up=B.copy(); dn=B.copy(); dn[...,2]-=5*np.r_[np.ones(13),.6,0][:,None]; n,m=B.shape[:2]; U=np.stack(np.broadcast_arrays((A/360)[None],S[:,None]),-1).reshape(-1,2); f=grid(B); v=up.reshape(-1,3); q=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])[:,2].sum(); f=f if q>0 else f[:,::-1]
    P.append(('brim',dict(v=v,f=f,uv=U,tex=o+'_htop.png',ol=2.6,sh=(.72,.68,.78)))); P.append(('under',dict(v=dn.reshape(-1,3),f=f[:,::-1],uv=U,tex=o+'_hund.png',ol=2.6,sh=(1,1,1))))
    # 山：軸の点と太さ。先は左後ろへ折れて垂れる
    X=np.array([(10,-70,238,108),(13,-84,272,93),(22,-116,318,71),(37,-152,349,52),(98,-196,312,37),(166,-238,318,36),(232,-292,268,20),(296,-357,202,.8)],float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(X[:,:3],axis=0),axis=1))]; t/=t[-1]; tt=np.linspace(0,1,67); C=CS(t,X[:,:3])(tt); R=PI(t,X[:,3])(tt); T=np.gradient(C,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); T[:5]=_n*np.array([1,.9,.8,.65,.5])[:,None]+T[:5]*np.array([0,.1,.2,.35,.5])[:,None]; T/=np.linalg.norm(T,axis=1,keepdims=True); a=np.linspace(0,2*np.pi,41); V=[]; x=_x
    for i in range(67):
        k=i/2; x=x-T[i]*(x@T[i]); x/=np.linalg.norm(x); y=np.cross(T[i],x); w=1+(.06*np.sin(3*a+k*.45)+.05*np.sin(5*a-k*.8)+.07*np.sin(k*1.05)*np.exp(-((k-15)/6)**2)*(1+np.cos(a-2.6))/2)*np.clip(k/7,0,1)*np.clip((33-k)/8,0,1); V.append(C[i]+(np.sin(a)[:,None]*x+np.cos(a)[:,None]*y)*(R[i]*w)[:,None])
    V=np.array(V); v=V.reshape(-1,3); f=grid(V); cc=np.repeat(C,41,0); q=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f if (q*(v[f].mean(1)-cc[f[:,0]])).sum()>0 else f[:,::-1]; P.append(('crown',dict(v=v,f=f,uv=uvg(67,41),tex=o+'_hcrown.png',ol=2.6,sh=(.70,.66,.78))))
    V=np.array([[ring(a,r,u) for a in A] for u,r in ((-6,1.03),(2,1.05),(16,1.0),(30,.945),(33,.90))]); v=V.reshape(-1,3); P.append(('band',dict(v=v,f=orient(v,grid(V),RC),uv=uvg(5,97),tex=o+'_hband.png',ol=2.,sh=(.7,.55,.62))))
    # リボン：結び目、輪2つ、尾2本
    K=ring(62,1.12,16); out=(K-RC)/np.linalg.norm(K-RC); red=dict(sh=(.66,.5,.58))
    for e,ww in ((np.array([226.,-98,266]),58),(np.array([100.,98,284]),50)):   # 輪は、結び目から丸くふくらむ形
        d=e-K; L=np.linalg.norm(d); d/=L; nn=np.cross(d,[0,0,1.]); nn/=np.linalg.norm(nn); nn=nn if nn@out>0 else -nn; S_=np.cross(nn,d); S_=S_ if S_[2]>0 else -S_; tt=np.linspace(0,1,26); hh=PI([0,.08,.3,.6,.82,.94,1],[8,14,34,ww,ww*.94,ww*.7,1.])(tt); th=PI([0,.08,.3,.6,.85,1],[7,9,16,20,14,1.])(tt); a=np.linspace(0,2*np.pi,29); c=K+d*(L*tt)[:,None]+nn*(12*np.sin(np.pi*tt))[:,None]-np.array([0,0,1.])*(7*tt**2)[:,None]
        V=c[:,None]+S_*(np.sin(a)[None]*hh[:,None])[...,None]+nn*(np.cos(a)[None]*th[:,None])[...,None]; v=V.reshape(-1,3); f=grid(V); cc=np.repeat(c,29,0); q=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f if (q*(v[f].mean(1)-cc[f[:,0]])).sum()>0 else f[:,::-1]; P.append(('loop',dict(v=v,f=f,uv=uvg(26,29),tex=o+'_hloop.png',ol=2.4,**red)))
    for pa,ps,li,w0,w1 in (((60,63,67,70,71),(.10,.35,.62,.88,1.085),(12,16,18,18,16),30,118),((68,90,108,118,124),(.10,.30,.52,.76,.97),(12,20,26,24,16),26,112)):
        q=np.array([brim(a,min(s,1.))+(np.array([out[0],out[1],0])*(max(s-1,0)*200)+np.array([0,0,-max(s-1,0)*420]))+np.array([0,0,l]) for a,s,l in zip(pa,ps,li)]); q[0]=K; c=CS(np.linspace(0,1,5),q)(np.linspace(0,1,30)); N=np.tile(np.array([.75,.55,.8] if pa[1]<66 else [.55,-.35,1.]),(30,1)); P.append(('tail',sweep(c,N,np.linspace(w0,w1,30),3.,o+'_htail.png',fork=w1*(.35 if pa[1]<66 else .55),**red)))
    s=np.linspace(0,np.pi,9); t=np.linspace(0,2*np.pi,15); V=K+np.stack([np.sin(s)[:,None]*np.cos(t)[None]*13,np.sin(s)[:,None]*np.sin(t)[None]*13,np.cos(s)[:,None]*np.ones(15)[None]*17],-1); v=V.reshape(-1,3); P.append(('knot',dict(v=v,f=orient(v,grid(V),K),tex=rgb('#b8384a')+(255,),ol=2.2,**red)))
    # ゴーグル
    g=dict(sh=(.78,.56,.42)); G=[]
    for c in (np.array([-105.,10,296]),np.array([-12.,64,311])): n=(c-RC)*[1,1,.0]; n/=np.linalg.norm(n); n=n*.55+np.array([-.36,.93,0])*.45; n=n+np.array([0,0,.42]); n/=np.linalg.norm(n); c=c+n*4; G.append((c,n)); P.append(('gog',torus(c,n,39,6.2,rgb('#e9a243')+(255,),squ=1.5,ol=2.2,**g))); P.append(('lens',disc(c-n*2,n,35,o+'_hlens.png',sh=(1,1,1)))); P.append(('gback',disc(c-n*9,-n,37,rgb('#6b4630')+(255,),dome=2.,sh=(1,1,1))))
    (c0,n0),(c1,n1)=G; d=(c1-c0)/np.linalg.norm(c1-c0); b=np.linspace(0,1,8)[:,None]; p0,p1=c0+d*42,c1-d*42; c=p0*(1-b)+p1*b+(n0+n1)*2.5*np.sin(np.pi*b); P.append(('bridge',sweep(c,np.tile(n0+n1,(8,1)),np.full(8,9.),8.,rgb('#e9a243')+(255,),ol=2.,**g)))
    return P
def scene(o): return [dict(p,rid=0,th=.0,soft=.03,ink=(.10,.06,.12),order=0) for _,p in parts(o)]
