# 目を絵から切り抜かず、曲線から描き起こす。拡大しても線がなめらかで、左右と全表情で形がそろう
#   <名前>_eyew.png : 白目（A=目の開いている所）    <名前>_eyel.png : まつげ・二重・眉（A）    <名前>_eyei.png : 瞳1つ（A）
# 目の絵の範囲：x −80..80、z 60..130（1単位=8画素）を 4x2 の表情で並べる
import numpy as np, os
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as gf
from scipy.interpolate import CubicSpline
X0,X1,Z0,Z1=-80,80,60,130; PX=8; SS=2; K=PX*SS; W=(X1-X0)//2*K; H=(Z1-Z0)*K      # 片目ずつ描いて左右へ写す
rgb=lambda h:np.array([int(h[j:j+2],16) for j in (1,3,5)],float)
ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1))
def cur(p,n=80):   # 点をなめらかに結ぶ
    p=np.array(p,float); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1)**.6)]; return CubicSpline(k,p,bc_type='natural')(np.linspace(0,k[-1],n))
def poly(*P,blur=.8):
    m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m)
    for p in P: d.polygon([(x*K,(Z1-z)*K) for x,z in p],fill=255)
    return gf(np.asarray(m,float)/255,blur)
def norm2(c): t=np.gradient(c,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True)+1e-9; return np.stack([-t[:,1],t[:,0]],1)
def stroke(c,w): c=np.asarray(c); n=norm2(c)*(np.asarray(w)/2)[:,None]; return np.vstack([c+n,(c-n)[::-1]])
def spike(a,b,w,bend=0.):   # 根元 a から先 b へ細る1本。bend で反らせる
    a,b=np.array(a,float),np.array(b,float); d=b-a; n=np.array([-d[1],d[0]]); m=(a+b)/2+n*bend; t=np.linspace(0,1,24)[:,None]; c=(1-t)**2*a+2*(1-t)*t*m+t*t*b; return stroke(c,w*(1-t[:,0])**.85+.02)
GX,GZ=np.meshgrid((np.arange(W)+.5)/K,Z1-(np.arange(H)+.5)/K)
E=dict(cx=42.5,cz=87.5,up=[(23.5,83.5),(27,92),(33.5,99),(42.5,101.8),(52,100),(59,95.2),(63.5,89.5)],lo=[(63.5,89.5),(60.5,80.5),(54,74.4),(45,72),(35,73.2),(27.5,77.6),(23.5,83.5)],
  shut=[(25,83),(31,78.6),(39,76),(47,75.8),(55,78.5),(63,84)],happy=[(24.5,78),(30,86),(38,91.6),(46,92),(54,88),(62,79.5)],hurt=[(26,87),(36,84),(47,81),(62,79)],
  brow=[(22,117.5),(31,121.5),(42,123),(53,121.4),(64,116.5)],bw=1.7,ink='#2b1218',wine='#8a3038',rim='#c8504c',white='#fffaf6',crease='#a85a4c',browc='#a8642e',
  red=((25.5,80.5,5.5,.75),(61.5,86,6,.5)),tip=[(65.5,88.6),(70.5,93.2)],wd=(.35,1.5,3.1,4.3,3.6),drop=(4.2,5.2,4.0,2.2,.8),bfade=(20,29),bshape=(.25,.9,1.1,.7,.05),crk=.62,low=1.,hurt2=[(28,75),(38,79),(50,81.5),(60,81)],bmove={})   # 人物ごとに変える所：赤み、目尻、線の太さ、怒りで下がる量、眉の形
def eye(mode,browd,F):
    """片目（本人の左）を描く。返り値：白目(rgb,a)、線(rgb,a)"""
    lw=np.zeros((H,W)); col=np.zeros((H,W,3)); 
    def put(m,c):
        nonlocal lw,col
        c=c if isinstance(c,np.ndarray) and c.ndim==3 else rgb(c)[None,None] if isinstance(c,str) else c
        a=m+lw*(1-m); col=np.where(a[...,None]>1e-4,(c*m[...,None]+col*(lw*(1-m))[...,None])/np.maximum(a,1e-4)[...,None],c); lw=a
    ink,wine=rgb(F['ink']),rgb(F['wine']); white=np.tile(rgb(F['white']),(H,W,1)); op=np.zeros((H,W))
    browd=F['bmove'].get(mode,browd); b=cur([(x,z+browd[0]+browd[1]*(x-43)/20) for x,z in F['brow']]); t=np.linspace(0,1,80); q=poly(stroke(b,F['bw']*np.interp(t,[0,.12,.4,.8,1],F['bshape'])),blur=1.6); put(q*ss(*F['bfade'],GX)*.92,F['browc'])
    if mode in('open','angry','wide'):
        up,lo=np.array(F['up'],float),np.array(F['lo'],float)
        if mode=='angry': up[1:-1,1]-=np.array(F['drop'])
        if mode=='wide': up[1:-1,1]+=np.array([.8,1.8,2.2,1.8,.8]); lo[1:-1,1]-=.8
        U_,L_=cur(up),cur(lo); op=poly(np.vstack([U_,L_]),blur=1.0); lid=np.interp(GX,U_[:,0],U_[:,1])
        sh=ss(11.5,2.5,lid-GZ)[...,None]; white=white*(1-.62*sh)+rgb('#a99cc0')*.62*sh   # まぶたが白目に落とす影
        for x,z,r,k in F['red']: g=np.exp(-((GX-x)**2+(GZ-z)**2)/r**2)[...,None]*k; white=white*(1-g)+rgb('#f0968a')*g   # 目頭と目尻の赤み
        g=ss(3.2,.3,GZ-np.interp(GX,L_[::-1,0],L_[::-1,1]))[...,None]*.45; white=white*(1-g)+rgb('#f4b4a8')*g
        cr=U_+[0,5.2]; q=poly(stroke(cr[10:74],1.05*np.sin(np.pi*np.linspace(.08,.96,64))**.7),blur=2.0); put(q*F['crk'],F['crease'])   # 二重
        t=np.linspace(0,1,80); wd=np.interp(t,[0,.15,.45,.75,1],F['wd']); n=norm2(U_); n*=np.sign(n[:,1:2]+1e-6); top=U_+n*wd[:,None]; band=np.vstack([U_-n*.5,F['tip'],top[::-1]])
        P=[band]+[] if not F.get('tufts',1) else [band]+[spike(U_[i]+n[i]*w0,U_[i]+np.array(d),w,b_) for i,w0,d,w,b_ in ((78,1.2,(9.6,3.8),5.6,.16),(72,1.6,(9.4,7.6),5.6,.18),(63,1.6,(7.4,8.4),5.0,.18),(53,1.6,(4.6,6.8),3.6,.14))]
        m=poly(*P,blur=1.0); inner=gf(m,7.); ed=np.clip((.80-inner)/.40,0,1)[...,None]; edge=ed*.85*(1-.5*ss(103,90,GZ)[...,None]*0); put(m,ink*(1-edge)+wine*edge)
        t=np.linspace(0,1,80); q=poly(stroke(L_,np.interp(t,[0,.2,.5,.8,1],[1.5,1.3,.7,.4,.15])),blur=1.4); k=ss(66,30,GX)[...,None]; put(q*np.interp(GX,[25,36,50,60],[.35,.55,.8,.95]),wine*(1-k)+rgb(F['rim'])*k)   # 下まぶたの赤い線
        P=[spike(L_[i],L_[i]+np.array(d),w,b_) for i,d,w,b_ in ((12,(4.4,-2.6),1.7,-.14),(20,(3.2,-3.4),1.6,-.14),(28,(1.8,-3.0),1.3,-.1))]; put(poly(*P,blur=1.0)*.85*F['low'],wine*.8)
    else:
        c=cur(F[{'shut':'shut','happy':'happy','hurt':'hurt'}[mode]]); t=np.linspace(0,1,80); s=-1 if mode=='shut' else 1; wd=np.interp(t,[0,.2,.55,.85,1],[.8,2.4,3.6,3.4,1.0]); n=norm2(c); n*=np.sign(n[:,1:2]+1e-6)
        P=[stroke(c,wd)]; 
        if not F.get('tufts',1): pass
        elif mode=='shut': P+=[spike(c[i],c[i]+np.array(d),w,b_) for i,d,w,b_ in ((78,(7.0,-1.6),3.2,-.14),(70,(6.4,-5.6),3.0,-.14),(60,(4.2,-6.6),2.6,-.12),(48,(2.0,-5.8),2.0,-.08))]
        else: P+=[spike(c[i],c[i]+np.array(d),w,b_) for i,d,w,b_ in ((78,(7.4,-1.0),3.0,.12),(72,(7.6,3.4),3.0,.12),(63,(6.0,6.4),2.6,.1))]
        if mode=='hurt': P+=[stroke(cur(F['hurt2']),np.interp(t,[0,.5,1],[.4,2.2,3.]))]
        m=poly(*P,blur=1.0); ed=np.clip((.80-gf(m,6.))/.40,0,1)[...,None]*.8; put(m,ink*(1-ed)+wine*ed)
        put(poly(stroke(c+[0,(9 if mode=='shut' else 5.5)],.9*np.sin(np.pi*np.linspace(.1,.94,80))),blur=2.)*.6,F['crease'])
    return (white,op),(col,lw)
MODE=[('open',(0,0)),('shut',(-1,-.5)),('angry',(-7.5,7.0)),('hurt',(-3,-3.2)),('happy',(2.5,-.8)),('open',(.8,-.5)),('wide',(5,-.6)),('open',(-1.,1.6))]
def low(F):
    """目が高い所にある人物は、絵の上端 top を 130 に合わせて下げてから描く（シェーダーの eye_top と組）"""
    d=F.get('top',130)-130; F=dict(F)
    if d: F.update({k:[(x,z-d) for x,z in F[k]] for k in ('up','lo','shut','happy','hurt','hurt2','brow','tip')}); F['cz']-=d; F['red']=tuple((x,z-d,*r) for x,z,*r in F['red'])
    return F
def sheets(base,F=None):
    F=low({**E,**(F or {})}); w,h=(X1-X0)*PX,(Z1-Z0)*PX; A,B=[np.zeros((h*2,w*4,4),'uint8') for _ in '12']
    for i,(m,b) in enumerate(MODE):
        for out,(c,a) in zip((A,B),eye(m,b,F)):
            q=np.dstack([c,a*255]); q=np.concatenate([q[:,::-1],q],1); q=q.reshape(h,SS,w,SS,4).mean((1,3)); y,x=(i//4)*h,(i%4)*w; out[y:y+h,x:x+w]=np.clip(q,0,255)
    Image.fromarray(A).save(base+'_eyew.png'); Image.fromarray(B).save(base+'_eyel.png'); iris(base+'_eyei.png',F.get('iris'))
def iris(path,I=None,n=768):
    """瞳：外周の濃い輪、放射の筋、上は暗く下は明るい、瞳孔、下の三日月の光。光の点は別に置けるよう右下の小さい照り返しだけ描く"""
    I={**dict(dark='#0c1a4a',mid='#1c5cb8',light='#58c4f4',glow='#c8f6ff',pup='#0a1236'),**(I or {})}; g=(np.arange(n)+.5)/n*2-1; x,y=np.meshgrid(g,-g); x,y=x*1.04,y*1.04; r=np.hypot(x,y); a=np.arctan2(y,x); c=lambda k:rgb(I[k]); mix=lambda A,B_,k:A+(B_-A)*k[...,None]
    im=mix(np.broadcast_to(c('mid'),(n,n,3)),c('light'),ss(.35,-.85,y)); rg=np.random.default_rng(4); f=np.zeros((n,n))
    for k in range(90): t=rg.uniform(-np.pi,np.pi); w=rg.uniform(.012,.035); d=np.abs((a-t+np.pi)%(2*np.pi)-np.pi); f+=ss(w,0,d)*ss(rg.uniform(.30,.45),.5,r)*ss(rg.uniform(.78,.95),.62,r)*rg.uniform(-.5,1)
    f=gf(f,1.2); im=mix(im,c('glow'),np.clip(f,0,1)*.42*ss(.5,-.5,y)+np.clip(f,0,1)*.10); im=mix(im,c('dark'),np.clip(-f,0,1)*.45)
    q=np.exp(-((r-.70)/.10)**2)*ss(.05,-.55,y); im=mix(im,c('glow'),q*.75)                       # 下の三日月の光
    im=mix(im,c('dark'),ss(.02,.80,y)*.88); im=mix(im,c('dark'),np.exp(-((r-.44)/.035)**2)*.45)       # 上の暗がりと、瞳孔のまわりの輪
    e=np.hypot(x/.30,(y-.02)/.37); im=mix(im,c('pup'),ss(1.10,.94,e)); im=mix(im,c('light'),np.exp(-((e-1.22)/.10)**2)*.35*ss(.3,-.4,y))
    im=mix(im,c('dark'),ss(.84,.97,r)*.95); al=ss(1.0,.975,r)
    for cx,cy,rx,ry,k in ((-.26,.44,.20,.155,.97),(.20,.30,.07,.055,.55),(.36,-.52,.13,.09,.85),(.10,-.72,.06,.045,.7)): im=mix(im,np.array([255.,255,255]),ss(1.1,.9,np.hypot((x-cx)/rx,(y-cy)/ry))*k)
    Image.fromarray(np.dstack([np.clip(im,0,255),al*255]).astype('uint8')).save(path)
TUFT=dict(open=((78,1.2,(9.6,3.8),5.6,.16),(72,1.6,(9.4,7.6),5.6,.18),(63,1.6,(7.4,8.4),5.0,.18),(53,1.6,(4.6,6.8),3.6,.14)),shut=((78,0,(7.6,-1.0),3.6,-.14),(70,0,(7.0,-5.0),3.6,-.14),(59,0,(4.6,-6.2),3.0,-.12)),happy=((78,0,(8.0,-.6),3.6,.12),(71,0,(8.2,3.6),3.6,.14),(61,0,(6.4,6.2),3.0,.12)))
def lash(head,F=None):
    """立体のまつげ。正面からは絵の線にぴったり重なり、横から見ると顔の面より前へ出る。表情ごとの組を全部作り、シェーダーが今の表情の組だけを描く"""
    from core import Part
    from scipy.interpolate import LinearNDInterpolator as LI
    F={**E,**(F or {})}; k=(head.v[:,1]>5)&(np.abs(head.v[:,0])<79)&(head.v[:,2]>50)&(head.v[:,2]<F.get('top',130)+5); Y=LI(head.v[k][:,[0,2]],head.v[k,1]); out=[]
    for sid,mode in ((0,'open'),(1,'shut'),(2,'angry'),(3,'hurt'),(4,'happy'),(6,'wide')):
        V=[];Fc=[];wine=[]
        def strip(a,b,ha,hb,w):   # a,b=帯の両縁（x,z）、ha,hb=顔の面から前へ出る量
            o=len(V); m=len(a)
            for p,h in ((a,ha),(b,hb)):
                for q,hh,ww in zip(p,h,w): x=min(q[0],77.); V.append((q[0],float(Y(x,q[1]))-(q[0]-x)*1.2+hh,q[1])); wine.append(ww)
            Fc.extend([(o+i,o+i+1,o+m+i+1,o+m+i) for i in range(m-1)])
        if mode in('open','angry','wide'):
            up=np.array(F['up'],float); up[1:-1,1]+={'angry':-np.array(F['drop']),'wide':np.array([.8,1.8,2.2,1.8,.8]),'open':np.zeros(5)}[mode]; c=cur(up); wd=np.interp(np.linspace(0,1,80),[0,.15,.45,.75,1],F['wd']); T=F.get('tuft',TUFT)['open']
        else:
            c=cur(F[mode]); wd=np.interp(np.linspace(0,1,80),[0,.2,.55,.85,1],[.4,1.2,1.8,1.7,.5]); T=F.get('tuft',TUFT)['shut' if mode=='shut' else 'happy']
        n=norm2(c); n*=np.sign(n[:,1:2]+1e-6); t=np.linspace(0,1,80); i=np.arange(0,80,3); i=np.r_[i,79]; pr=np.interp(t,[0,.3,1],[.35,1.4,2.8]); strip(c[i]-n[i]*.3,(c+n*wd[:,None])[i],np.full(len(i),.3),pr[i],np.zeros(len(i)))
        for j,w0,d,w,b in T:
            a=c[j]+n[j]*w0; q=spike(a,c[j]+np.array(d,float),w,b); m=len(q)//2; s=np.linspace(0,1,m); h=pr[j]*.6+s**1.2*6.5; g=np.arange(0,m,3); g=np.r_[g,m-1]; strip(q[:m][g],q[m:][::-1][g],h[g]+.25,h[g],s[g]**1.6)
        V=np.array(V); wine=np.array(wine); 
        for sd in (1,-1):
            v=V*[sd,1,1]; f=[tuple(x) for x in Fc]; f=f+[x[::-1] for x in f]; p=Part('lash',v,f,'lash',None,np.tile([sd*.35,.93,.1],(len(v),1)),0.0); p.lash=(sid,v[:,2]-F['cz'],wine); p.grp='head'; out.append(p)
    return out
def face(path,F,base):
    """肌・鼻・口の絵と、目の3枚を書き出す"""
    import drawnface as D, faceshade as FS
    o=Image.new('RGB',(3200,2560)); sk=D.rgb(F['skin'])
    for i in range(8):
        a,_=D.norm(F['id'],i,F['skin']); d=np.abs(a-sk).max(-1); f=D.paint(sk+(a-sk)*(np.clip((d-5)/12,0,1)*D.mask(F.get('rest%d'%i,F['rest']),5))[...,None],F); im=Image.fromarray(np.clip(f,0,255).astype('uint8')).crop((D.N//2-400,0,D.N//2+400,D.N)); o.paste(FS.on(im),((i%4)*800,(i//4)*1280))
    o.save(path); sheets(base,{**F.get('kit',{}),'tufts':0})
if __name__=='__main__':
    import sys; sys.path.insert(0,'.'); b=sys.argv[1]; K_=__import__('char').KIT if len(sys.argv)>2 else {}; ax,az,ar,ah=K_.get('iris_at',(42.5,87.5,12.5,16)); sheets(b,K_); A,B,I=[Image.open(b+s) for s in ('_eyew.png','_eyel.png','_eyei.png')]; w,h=A.size; bg=Image.new('RGBA',A.size,'#fdd9c0'); ir=Image.new('RGBA',A.size); 
    for i in range(8):
        for s in (1,-1): j=I.resize((int(ar*16),int(ah*16)),Image.LANCZOS); ir.paste(j,(int((i%4)*1280+(80+s*ax)*8-ar*8),int((i//4)*560+(130-az)*8-ah*8)))
    from PIL import ImageChops; m=ImageChops.multiply(A.getchannel('A'),ir.getchannel('A')); bg.alpha_composite(A); bg.paste(ir,(0,0),m); bg.alpha_composite(B); bg.convert('RGB').resize((w//2,h//2),Image.LANCZOS).save('/tmp/n/eye.jpg',quality=93)
    bg.crop((0,0,1280,560)).convert('RGB').save('/tmp/n/eye1.jpg',quality=93)
