# ハンドのレンの顔。CC0 の頭（VRoid の見本）を、設定画の輪郭・横顔・目の開きへ合わせる
# 寸法はすべて concept/02_ren.png から測った値（あご先 z=0、1画素=2.11）
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); _3=os.path.abspath(_h+'/../../../../3d/art_src/models'); sys.path[:0]=[_h]; sys.path+=[_3,_3+'/basehead',_3+'/ren56']
from PIL import Image
import numpy as np, basehead as B, facekit as K, eyeshape as ES
from scipy.interpolate import PchipInterpolator as PI
CHIN=87.
WID=[(0,13),(3,18),(8,28),(14,37),(24,49),(35,57),(45,61.5),(60,64.5),(80,68),(97,71),(115,72),(140,70)]     # 正面の輪郭：高さ -> 半幅
# 横顔：設定画の輪郭線を1画素ずつ読み取った値（高さ -> あご先からの前後。線の太さぶん内側）
EDGE=[(1.1,-1.3),(3.2,1.4),(5.3,3.),(9.5,3.8),(13.7,4.5),(17.9,5.6),(22.2,7.1),(26.4,8.6),(30.6,11.5),(33.5,12.8),(36.,12.7),(39,14.),(41.1,16.2),(43.3,17.9),(47.5,18.7),(51.7,19.8),(55.9,21.7),(60.1,24.8),(64.4,28.4),(67.5,30.4),(70.7,31.),(72.8,30.1),(74.9,27.8),(77,24.8),(79.1,22.1),(81.2,19.9),(83.3,17.9),(85.5,16.1),(87.6,14.5),(91,13.3),(98,12.8),(110,13.),(125,13.2),(145,10.5),(170,0)]
PRO=[(-4,-9.)]+[(z,y-2.6) for z,y in EDGE]
TIP=69.5; SEAM=36.6
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def contour(P):
    """今の頭の輪郭と横顔を測り、設定画の値へ寄せる変形を返す"""
    v=P['skin']['v']; zs=np.arange(0,142,4.); f=P['skin']['f']; ear=(np.abs(v[:,0])>60)&(v[:,1]<30)
    w=np.array([np.abs(v[(np.abs(v[:,2]-z)<3.5)&(v[:,1]>22),0]).max() for z in zs]); tw=PI(*np.array(WID,float).T)(zs)
    m=np.abs(v[:,0])<1.6; zp=np.arange(-2,150,1.); yp=np.array([v[m&(np.abs(v[:,2]-z)<1.6)&(v[:,1]>50),1].max(initial=-1) for z in zp]); ok=yp>0; ty=PI(*np.array(PRO,float).T)(zp)+CHIN
    if __name__=='__main__': print('半幅',np.c_[zs,w,tw][::4].round(0).tolist(),'横顔の差',np.c_[zp,ty-yp][ok][::12].round(1).tolist())
    from scipy.ndimage import gaussian_filter1d as g; r=g(tw/w,1.2); dy=g(np.interp(zp,zp[ok],(ty-yp)[ok]),1.2); br=g(dy,9); nr=dy-br
    def fn(p):
        p=p.copy(); a=np.abs(p[:,0]); z=p[:,2]; front=ss(-25,30,p[:,1]); k=np.interp(z,zs,r); p[:,0]*=1+(k-1)*front*ss(6,40,a)
        p[:,1]+=(np.interp(z,zp,br)*np.exp(-(a/52)**2)+np.interp(z,zp,nr)*np.exp(-(a/np.interp(z,[0,30,44,56,70,85,100],[34,26,20,13,11,16,40]))**2))*front; return p
    return fn
def lift(P):
    """鼻先と口の高さを先に設定画へ合わせる（高さが違うまま前後だけ押すと、鼻がくちばしのように突き出る）"""
    v=P['skin']['v']; m=(np.abs(v[:,0])<2)&(v[:,2]>45)&(v[:,2]<80); t=v[m][v[m][:,1].argmax(),2]; q=P['mouth']['v']; k=(np.abs(v[:,0])<3)&(v[:,2]>26)&(v[:,2]<48)&(v[:,1]>50); o=v[k]; h=np.histogram(o[:,2],bins=44,range=(26,48))[0]; print('鼻先の高さ',t)
    f=PI([-60,0,37,48,t,92,160],[-60,0,37,51.5,TIP,92,160])
    def fn(p): p=p.copy(); w=np.exp(-(np.maximum(np.abs(p[:,0])-9,0)/15)**2)*ss(20,50,p[:,1]); c=np.clip(p[:,2],-60,160); p[:,2]+=(f(c)-c)*w; return p
    return fn
def soft(p):   # 頬は斜めから見てふっくら、こめかみは平らに
    p=p.copy(); a=np.abs(p[:,0]); k=np.exp(-((a-44)/20)**2-((p[:,2]-46)/22)**2)*ss(0,40,p[:,1]); p[:,1]+=5.*k; return p
def grin(p):   # 口の線を、両端が上がる弧にする
    p=p.copy(); a=np.abs(p[:,0]); p[:,2]+=(3.2*(np.minimum(a,27)/21)**2-1.5)*ss(42,24,a)*np.exp(-((p[:,2]-37)/9)**2)*ss(20,50,p[:,1]); return p
def lip(p):   # 下くちびるが前へかぶさるのを抑える
    p=p.copy(); a=np.abs(p[:,0]); p[:,1]-=2.6*np.exp(-(a/20)**2-((p[:,2]-32.5)/3.6)**2)*ss(50,70,p[:,1]); p[:,1]-=4.5*(np.minimum(a,24)/21)**2*ss(66,24,a)*np.exp(-((p[:,2]-37)/17)**2)*ss(40,60,p[:,1]); return p
def eyefwd(p):   # 横から見て瞳が前寄りに見えるよう、目の内側の面を前へ張る
    p=p.copy(); a=np.abs(p[:,0]); p[:,1]+=5.*np.exp(-((a-43)/13)**2-((p[:,2]-96)/24)**2)*ss(40,60,p[:,1]); return p
def ears(p):   # 設定画の耳：高さ 47〜104、張り出し 92
    p=p.copy(); a=np.abs(p[:,0]); e=ss(62,74,a)*ss(26,10,p[:,1]); s=np.sign(p[:,0]); t=np.stack([s*(74+(a-74)*1.0),(p[:,1]+0)*1.,76+(p[:,2]-76)*1.0],1); return p+(t-p)*e[:,None]
CFG=dict(id='ren',vrm='Base_Male.vrm',eye=(40.,97.),y=96.,yz=122.,local=[((0,37),(24,12),(.92,1.),('skin','mouth'))],warp=[soft,eyefwd,ears],ball=(92,120,190),round=.55,
  skin='#ffd9b4',keep=[(0,41,24,7)],line_gain=1.2,paint=[('#b04a2e',.9,0,66,1.9,4.6),('#f7a07a',.16,48,62,20,11),('#f0a080',.18,42,114,24,7),('#e59880',.22,0,67,6,5),('#d9876a',.20,0,33.5,7,2.2)],
  eyes=dict(up=[(24.5,96),(27,103),(31,109.5),(38,113.6),(46.5,113.6),(55,109.6),(61.5,102.5),(65,95)],lo=[(24.5,96),(26,88),(30,81.5),(37,78.4),(45,78.2),(53,80.8),(59.5,86.5),(65,95)],iris=(40.2,96.,11.6,16.),
    wu=[(0,2.2),(.15,3.4),(.45,5.2),(.8,6.4),(.93,5.6),(1,3.4)],wl=[(0,.3),(.4,.35),(.8,.9),(1,3.6)],spu=[],spl=[],shade=6.5,reach=26.),
  fold=('#b06a50',.75,8.4,1.),nose=('#c0603f',1.2,1.),side=('#e8b088',.18,52,78),ear=.6,under=('#e9b08c',6,20),shadow=(.90,.70,.60),ink=('#1a0f0e','#2a1412','#8a4a38'),thick=(13,7),brow='#2a1814',
  brow_shape=[(20,129,2.),(27,131.5,3.),(38,133.5,3.2),(50,131.5,2.8),(60,126.,1.6)],iris=dict(dark='#33160f',mid='#5a2c1c',light='#c87a48',glow='#e8a468',pup='#160805'))
def shape(c=CFG):
    P=B.fit(B.read(_3+'/basehead/'+c['vrm']),c['eye'],c['y'],c['yz'])
    for k in ('skin','line','lash','white','iris','high','brow'): P[k]=B.sub(P[k])
    P['skin']=B.sub(P['skin'])
    for a in c['local']: B.local(P,*a)
    K.warp(P,lift(P)); K.warp(P,contour(P))
    for f in c['warp']: K.warp(P,f)
    K.warp(P,contour(P)); K.warp(P,ES.reshape(P,c['eyes'])); disc(P,c['eyes']['iris'])
    K.warp(P,lip); K.warp(P,grin); smile(P,.5)
    m=P['mouth']; u=m['uv'][m['f']].mean(1); m['f']=m['f'][~((u[:,0]<.5)&(u[:,1]<.5))]
    s=P['skin']; n=B.nrm(s['v'],s['f']); a,b,h=c['ball']; e=np.stack([s['v'][:,0]/a**2,(s['v'][:,1]+10)/b**2,(s['v'][:,2]-95)/h**2],1); e/=np.linalg.norm(e,axis=1,keepdims=True); k=c['round']; s['n']=n*(1-k)+e*k; return P
def smile(P,k):
    """設定画の口もとは、ふだんから少し笑っている。笑顔の動きの一部を、もとの形に含める"""
    for n in ('skin','mouth'):
        d=P[n]; m=d['m']['smile']; f=(np.clip((78-d['v'][:,2])/12,0,1))[:,None]; d['v']=d['v']+m*k*f; d['m']['smile']=m*(1-k*f)
def disc(P,e):
    """瞳と光を、丸い面で作り直す（土台の瞳は角ばって見えるため）。絵は左右で同じ向き"""
    cx,cz,rx,rz=e; w=P['white']['v']; w=w[w[:,0]>0]; S=ES.surf(w,(w[:,0].mean(),w[:,2].mean()),60); R=np.linspace(0,1,7)[1:]; A=np.linspace(0,2*np.pi,28,endpoint=False); u=np.r_[0,(R[:,None]*np.cos(A)).ravel()]; t=np.r_[0,(R[:,None]*np.sin(A)).ravel()]
    F=[(0,1+i,1+(i+1)%28) for i in range(28)]+[q for r in range(5) for i in range(28) for a,b in ((1+r*28+i,1+r*28+(i+1)%28),) for q in ((a,a+28,b+28),(a,b+28,b))]; F=np.array(F)
    for n,dy in (('iris',1.9),('high',2.5)):
        V=[];T=[];G=[]
        for i,s in enumerate((1,-1)):
            x=s*cx+u*rx; z=cz+t*rz; V.append(np.stack([x,S(np.abs(x),z)+dy,z],1)); T.append(np.stack([.5+.5*u,.5-.5*t],1)); G.append(F[:,::-1]+i*len(u))
        V=np.vstack(V); G=np.vstack(G); c=np.cross(V[G[:,1]]-V[G[:,0]],V[G[:,2]]-V[G[:,0]])[:,1].sum(); G=G if c>0 else G[:,::-1]; P[n]=dict(v=V,uv=np.vstack(T),f=G,m={k:np.zeros_like(V) for k in P['skin']['m']},tex=P[n]['tex'])
def eyepaint(c,out,n=512):
    k=c['iris']; y,x=np.mgrid[0:n,0:n]; x=(x+.5)/n*2-1; y=(y+.5)/n*2-1; r=np.hypot(x,y); mix=lambda p,q,t:p+(K.rgb(q)-p)*np.clip(t,0,1)[...,None]; a=np.broadcast_to(K.rgb(k['mid']),(n,n,3)).astype(float)
    a=mix(a,k['light'],K.ss(-.05,.6,y)*.9); a=mix(a,k['glow'],np.exp(-(x/.55)**2-((y-.62)/.22)**2)*.8); a=mix(a,k['dark'],K.ss(.05,-.35,y)); a=mix(a,k['pup'],K.ss(.41,.35,np.hypot(x,(y+.02)/1.1))); a=mix(a,k['pup'],K.ss(.80,.92,r)*.9)
    Image.fromarray(np.dstack([a,np.clip((1-r)/.02,0,1)*255]).clip(0,255).astype('uint8')).save(out+'_firis.png')
    h=np.maximum(np.clip((.27-np.hypot((x+.34)/.95,(y+.42)/1.15))/.03+.5,0,1),.85*np.clip((.11-np.hypot(x-.36,y-.46))/.03+.5,0,1)); Image.fromarray(np.dstack([np.full((n,n,3),255.),h*255]).astype('uint8')).save(out+'_fhigh.png')
def paint(P,c,out):
    K.skin(P,c,out+'_fskin.png'); eyepaint(c,out)
    I=Image.open(out+'_fskin.png').convert('RGB'); a=np.asarray(I.resize((1024,1024)),float); pos,ok=B.posmap(P['skin']); x,y,z=np.moveaxis(pos,-1,0); e=K.ss(74,79,np.abs(x))*K.ss(16,10,y)   # 耳の内側：影の面と、ふちの線
    el=lambda cy,cz,ry,rz:np.hypot((y-cy)/ry,(z-cz)/rz); q=el(-7,79,11,19); a=a+(K.rgb('#d98a60')-a)*(e*K.ss(1.02,.92,q)*.85)[...,None]; a=a+(K.rgb('#f3b98c')-a)*(e*K.ss(1.02,.9,el(-3,74,6,11)))[...,None]; a=a+(K.rgb('#7a3a28')-a)*(e*np.exp(-((q-1)/.09)**2)*K.ss(60,74,z)*.8)[...,None]
    s=P['skin']; E=np.sort(np.vstack([s['f'][:,[0,1]],s['f'][:,[1,2]],s['f'][:,[2,0]]]),1); _,ix,w=np.unique(np.round(s['v'],4),axis=0,return_index=True,return_inverse=True); E=np.sort(w.ravel()[E],1); u,n=np.unique(E,axis=0,return_counts=True); b=s['v'][ix][np.unique(u[n==1])]; b=b[(np.abs(b[:,0])<34)&(b[:,2]>28)&(b[:,2]<52)&(b[:,1]>60)]; hw=np.abs(b[:,0]).max()   # 口の合わせ目に沿う線
    zs=np.array([b[np.abs(np.abs(b[:,0])-t)<3.,2].mean() for t in np.linspace(0,hw,9)]); ax=np.abs(x); zl=np.interp(ax,np.linspace(0,hw,9),zs)+0; m=np.exp(-((z-zl)/(.8+.5*K.ss(hw*.6,hw,ax)))**2)*K.ss(hw+2,hw-1,ax)*(.6+.3*K.ss(hw*.45,hw,ax))*(y>40); a=a+(K.rgb('#6a2a1e')-a)*m[...,None]
    Image.fromarray(a.clip(0,255).astype('uint8')).resize((2048,2048),Image.LANCZOS).save(out+'_fskin.png')
    i,w,w2=c['ink']; ES.lines(P,c['eyes'],out+'_fline.png',i,w,w2); K.brow(P,c,out+'_fbrow.png')
    for k in ('mouth','white'): P[k]['tex'].save(out+'_f%s.png'%k)
def scene(P,out,expr={}):
    S=[]; o=dict(skin=0,mouth=1,white=2,iris=3,high=6,line=4,brow=7)
    for k,i in o.items():
        d=P[k]; v=d['v']+sum(w*d['m'][a] for a,w in expr.items()) if expr else d['v']; q=dict(v=v,f=d['f'],uv=d['uv'],n=d.get('n'),tex=out+'_f%s.png'%k,order=i,sh=(.93,.72,.66),th=-.05,soft=.12)
        if k=='skin': a=np.abs(v[:,0]); q.update(ol=2.,back=60*ss(52,40,a)*ss(8,20,v[:,2])*ss(66,58,v[:,2])*(v[:,1]>50))   # 口もとの線は奥へ下げ、頬の手前には出さない
        elif k in ('mouth','white'): q.update(sh=(1,1,1))
        elif k=='iris': q.update(sh=(1,1,1),bias=.5)
        else: q.update(mode=2,bias=1.)
        S.append(q)
    return S
if __name__=='__main__':
    import view as V,time; o='/tmp/r2/ren56'; os.makedirs('/tmp/r2',exist_ok=True); P=shape(); paint(P,CFG,o); S=V.Scene(scene(P,o)); V.compare(S,'/tmp/r2/cmp.jpg')
    from PIL import Image; W=Image.new('RGB',(1600,800)); [W.paste(S.shot(y,p,(0,10,85),250,(400,400)),((i%4)*400,(i//4)*400)) for i,(y,p) in enumerate(((0,0),(25,0),(45,0),(65,0),(-35,0),(0,-20),(0,25),(35,20)))]; W.save('/tmp/r2/turn.jpg',quality=90)
