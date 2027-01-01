# ライガの耳、あごの線、首の影。横の設定画(03_raiga.png の全身の横向き)の画素でなぞる
import numpy as np; from PIL import Image,ImageDraw,ImageFilter; from scipy.interpolate import splprep,splev,PchipInterpolator as PI
YZ=lambda q:np.stack([(np.array(q,float)[:,0]-656)*2.1+86,(139-np.array(q,float)[:,1])*2.1],1)
def loop(q,n,close=True):
    q=YZ(q); q=np.vstack([q,q[:1]]) if close else q; t,_=splprep(q.T,s=0,per=close,k=min(3,len(q)-1)); return np.array(splev(np.linspace(0,1,n,endpoint=not close),t)).T
RIM=[(622.6,95),(622,90),(619.5,86.4),(615.5,85),(611.8,87),(609.3,91),(608.2,96),(609.2,100.5),(612,104.6),(615,107.6),(618.4,109.4),(621.4,108.8),(623,104),(623.3,99)]
INNER=[(621,92.5),(619.4,89.6),(616.2,88.2),(613,90.6),(611.8,95),(612.4,99.4),(614.6,102.8),(617.6,105),(620.4,105.4),(620.8,100)]   # 耳の内側（だいだい色）
LOWER=[(620.6,92.6),(617.8,91.8),(615.4,94.8),(616.9,98.2),(615.8,101),(618.6,103.6),(620.8,104.6)]   # 耳の穴のまわりの濃い赤
LINES=[([(621,92.5),(619.4,89.6),(616.2,88.2),(613,90.6),(611.8,95),(612.4,99.4),(614.6,102.8),(617.6,105)],1.5),([(617.8,91.8),(615.4,94.8),(616.9,98.2),(615.8,101)],1.2),([(620.6,93.6),(620.1,97.5),(620.3,101),(621,104.6)],2.2)]
def outx(y): return 60+25*np.clip((15-y)/30,0,1)**.7   # 耳の張り出し。前は頬につき、後ろへ向かって開く（正面の絵の左右の平均）
def ear(path):
    """耳。ふちのある皿の形にし、内側の影と線は絵で入れる"""
    n=56; r=loop(RIM,n); c=r.mean(0); R=[0,.3,.55,.75,.88,1.]; D=[-2,-2,-1.8,-1.2,-.3,0]; V=[];U=[]; k=12.; lo=np.array([-24,54.]); sz=(44,66); uv=lambda p:np.stack([(p[:,0]-lo[0])/sz[0],1-(p[:,1]-lo[1])/sz[1]],1)
    for a,d in zip(R,D): p=c+(r-c)*a; V.append(np.c_[outx(p[:,0])+d,p]); U.append(uv(p))
    for a,d in ((.97,-5),(.8,-10),(.5,-13)): p=c+(r-c)*a; V.append(np.c_[outx(p[:,0])+d,p]); U.append(np.tile([.02,.02],(n,1)))   # 裏側
    m=len(V); V=np.vstack(V); U=np.vstack(U); i=(np.arange(m-1)[:,None]*n+np.arange(n)[None]).ravel(); j=(np.arange(m-1)[:,None]*n+(np.arange(n)[None]+1)%n).ravel(); f=np.vstack([np.stack([i,i+n,j+n],1),np.stack([i,j+n,j],1)]); f=f[n*0:]
    k=f[n*2:n*3]; s=np.cross(V[k[:,1]]-V[k[:,0]],V[k[:,2]]-V[k[:,0]])[:,0].sum(); f=f if s>0 else f[:,::-1]; W=V*[-1,1,1]; q=dict(v=np.vstack([V,W]),f=np.vstack([f,f[:,::-1]+len(V)]),uv=np.vstack([U,U]))
    k=24; im=Image.new('RGB',(sz[0]*k,sz[1]*k),'#fec996'); d=ImageDraw.Draw(im); P=lambda p:[((a-lo[0])*k,(sz[1]-(b-lo[1]))*k) for a,b in p]
    d.polygon(P(loop(INNER,80)),fill='#eba574'); d.polygon(P(loop(LOWER,80)),fill='#cf5f45')
    for l,w in LINES:
        p=loop(l,120,False); [d.ellipse([x-e,y-e,x+e,y+e],fill='#5a1f22') for (x,y),e in zip(P(p),w*k/2*np.sin(np.linspace(.35,2.8,120))**.6)]
    im.resize((sz[0]*12,sz[1]*12),3).save(path); return dict(q,tex=path,ol=2.6*np.clip((15-q['v'][:,1])/6,0,1)*np.tile(np.arange(len(V))>=3*n,2),sh=(.95,.84,.8),th=-.7,soft=.05,rid=2,order=0)
JAW=[(619.6,109.5),(620.4,113),(622.,118.3),(624.4,121.8),(630,125.2),(635,128.9),(638.2,132.6),(640.8,137)]
def jaw(P,o,B):
    """耳の下からあご先へ続く線と、その下の影を、肌の絵に描く"""
    pos,ok=B.posmap(P['hole']['skin']); x,y,z=pos[...,0],pos[...,1],pos[...,2]; k=12; W=Image.new('L',(130*k,90*k)); d=ImageDraw.Draw(W); D=Image.new('L',W.size); e=ImageDraw.Draw(D); p=loop(JAW,200,False); q=[((a+20)*k,(80-b)*k) for a,b in p]
    w=np.interp(np.linspace(0,1,200),[0,.15,.3,.42,.7,1],[.5,1.1,1.5,1.8,2.,2.])*k/2; [d.ellipse([a-r,b-r,a+r,b+r],fill=255) for (a,b),r in zip(q,w)]
    e.polygon(q[70:]+[(q[-1][0],90*k),(q[70][0],90*k)],fill=255)
    from scipy.ndimage import map_coordinates as mc; s=lambda m,X=54:mc(np.asarray(m,float)/255,[(80-z)*k,(y+20)*k],order=1,cval=0)*(np.abs(x)>24)*(y>(4 if X>60 else 20))*np.clip((X-np.abs(x))/1.5,0,1)
    I=Image.open(o+'_fskin.png').convert('RGB'); a=np.asarray(I,float)
    for m,c in ((D,(46,20,24)),(W,(46,16,20))): t=np.asarray(Image.fromarray((s(m,62 if m is W else 54)*255).astype('uint8')).resize(I.size,Image.BICUBIC),float)[...,None]/255; a=a+(np.array(c,float)-a)*t
    Image.fromarray(a.clip(0,255).astype('uint8')).save(o+'_fskin.png')
def neck(path):
    """首の絵。あごに沿う濃い影と、耳の下から首の前へ流れる影。どちらも一本のなめらかな曲線でふちを取る"""
    H,W=512,1024; A=np.degrees(np.linspace(0,2*np.pi,W)); A=np.where(A>180,A-360,A)[None]; Z=np.linspace(60,-70,H)[:,None]; c=np.tile(np.array([254,201,150.]),(H,W,1)); a=np.abs(A)
    R=PI([0,12,30,48,60,68,90],[-64,-52,-26,2,28,62,62])(np.clip(a,0,90)); L=PI([0,8,22,40,56,67,90],[-64,-40,-20,0,26,62,62])(np.clip(a,0,90)); b=np.where(A<0,R,L); dk=PI([0,15,32,48,60,67,90],[-16,-11,2,18,34,62,62])(np.clip(a,0,90))
    S=lambda t:np.clip(t/1.2+.5,0,1)[...,None]
    for e,q in ((b,(201,113,79)),(dk,(46,20,24))): t=S(Z-e)*(a<(62 if q[0]<100 else 90))[...,None]; c=c+(np.array(q,float)-c)*t
    Image.fromarray(c.clip(0,255).astype('uint8')).save(path)
