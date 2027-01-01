# ハンドのレンの顔。CC0 の頭（VRoid の見本）を、設定画の輪郭・横顔・目の開きへ合わせる
# 寸法はすべて concept/02_ren.png から測った値（あご先 z=0、1画素=2.11）
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); _3=os.path.abspath(_h+'/../../../../3d/art_src/models'); sys.path[:0]=[_h]; sys.path+=[_3,_3+'/basehead',_3+'/ren56']
from PIL import Image
import numpy as np, basehead as B, facekit as K, eyeshape as ES, eyes as Y
from scipy.interpolate import PchipInterpolator as PI
CHIN=87.
WID=[(-3,1),(0,7),(4,15.5),(8,22.7),(12,29.3),(16,35),(20,41),(24,46.3),(28,50.7),(32,54.5),(36,57.5),(44,61.2),(52,64.2),(60,66),(80,68.5),(97,71),(115,72),(140,70)]     # 正面の輪郭：高さ -> 半幅
# 横顔：設定画の輪郭線の外側を高さごとに測り、描く線の太さ(LINE)を引いた値
LINE=3.4
EDGE=[(-3,-9),(0,2.7),(2,3.7),(4,4.7),(6,5.),(10,5.7),(14,6.7),(18,7.7),(22,9.3),(26,11.7),(30,14.),(33,14.),(36,15.3),(39,18.3),(42,20.),(46,20.3),(50,21.3),(55,24.3),(60,28.3),(65,31.7),(68,32.3),(70,31.3),(74,26.3),(78,21.3),(82,17.7),(86,15.),(90,13.2),(98,12.9),(110,13.),(125,13.2),(145,10.5),(170,0)]
PRO=[(z,y-LINE) for z,y in EDGE]
UND=[(35,9.),(47,5.),(51,4.),(59,3.1),(67,1.4),(75,-.3),(83,-.3),(87,.6)]     # あごの裏：前後 -> 高さ
TIP=68.3; SEAM=36.6; NOSE=66; NOSEW=(1.4,4.2); BASE='Base_Male.vrm'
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
def under(P):
    """あごの裏を、設定画の横顔の下の線（あご先から首まで、ほぼ水平）へ合わせる"""
    v,f=P['skin']['v'],P['skin']['f']; t=v[f]; t=t[(np.abs(t[...,0]).min(1)<8)&(t[...,2].min(1)<45)]; q=np.vstack([t[:,0]*a+t[:,1]*b+t[:,2]*(1-a-b) for a in np.linspace(0,1,7) for b in np.linspace(0,1-a,5)])
    q=q[(np.abs(q[:,0])<4)&(q[:,2]<45)]; yb=np.arange(33,86,2.); lo=np.array([q[np.abs(q[:,1]-y)<1.5,2].min(initial=99) for y in yb]); ok=lo<60; lo=np.interp(yb,yb[ok],lo[ok]); du=np.clip(PI(*np.array(UND,float).T)(np.clip(yb,35,87))-lo,-15,15); print('あご裏の差',np.c_[yb,du][::4].round(1).tolist())
    def fn(p):
        p=p.copy(); z=np.interp(p[:,1],yb,lo); p[:,2]+=np.interp(p[:,1],yb,du)*np.exp(-(p[:,0]/20)**2)*ss(16,3,p[:,2]-z)*ss(24,34,p[:,1]); return p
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
    p=p.copy(); a=np.abs(p[:,0]); p[:,2]+=(2.8*(np.minimum(a,27)/21)**2-1.4)*ss(42,24,a)*np.exp(-((p[:,2]-37)/9)**2)*ss(20,50,p[:,1]); return p
def lip(p):   # 下くちびるが前へかぶさるのを抑える
    p=p.copy(); a=np.abs(p[:,0]); p[:,1]-=2.6*np.exp(-(a/20)**2-((p[:,2]-32.5)/3.6)**2)*ss(50,70,p[:,1]); p[:,1]-=4.5*(np.minimum(a,24)/21)**2*ss(66,24,a)*np.exp(-((p[:,2]-37)/17)**2)*ss(40,60,p[:,1]); return p
def eyefwd(p):   # 横から見て瞳が前寄りに見えるよう、目の内側の面を前へ張る
    p=p.copy(); a=np.abs(p[:,0]); p[:,1]+=5.*np.exp(-((a-43)/13)**2-((p[:,2]-96)/24)**2)*ss(40,60,p[:,1]); return p
def ears(p):   # 設定画の耳：高さ 47〜104、張り出し 92
    p=p.copy(); a=np.abs(p[:,0]); e=ss(62,74,a)*ss(26,10,p[:,1]); s=np.sign(p[:,0]); t=np.stack([s*(74+(a-74)*1.2),(p[:,1]-12)*1.06+12,76+(p[:,2]-76)*np.where(p[:,2]<76,1.4,1.1)],1); return p+(t-p)*e[:,None]
CFG=dict(id='ren',vrm='Base_Male.vrm',eye=(40.,97.),y=96.,yz=122.,local=[((0,37),(24,12),(.92,1.),('skin','mouth'))],warp=[soft,eyefwd,ears],ball=(92,120,190),round=.55,
  skin='#fecfa2',keep=[(0,41,.01,.01)],line_gain=1.2,paint=[('#b04a2e',.9,0,66,1.9,4.6),('#f7a07a',.16,48,62,20,11),('#f0a080',.18,42,114,24,7),('#e59880',.22,0,67,6,5),('#d9876a',.20,0,33.5,7,2.2)],
  eyes=dict(up=[(25.5,100.5),(28,103.8),(33,106),(38,107.2),(44,107.3),(52.5,104),(59,96.8),(62.5,88.5)],lo=[(25.5,99),(27,89),(31,82.5),(37,79.8),(45,79.6),(53,81.4),(59,85),(62.5,88.5)],iris=(39.2,95.,11.,15.8),
    wu=[(0,2.5),(.15,4.8),(.45,5.7),(.8,5.8),(.93,5.6),(1,3.2)],wl=[(0,.25),(.4,.25),(.8,.3),(1,.5)],spu=[],spl=[],shade=6.5,reach=26.),
  fold=('#b06a50',0.,9.4,1.),nose=('#c0603f',1.2,0.),side=('#e8b088',.18,52,78),ear=.6,under=('#e9b08c',6,20),shadow=(.90,.70,.60),ink=('#1a0f0e','#2a1412','#8a4a38'),thick=(13,7),brow='#2a1814',
  brow_shape=[(24,129.,2.),(31,131.6,2.8),(42,132.6,3.),(54,130.,2.6),(63,125.,1.4)],iris=dict(dark='#33160f',mid='#5a2c1c',light='#a8603c',glow='#c98250',pup='#160805'))
def shape(c=CFG):
    if c['id']=='ren': Y.LID=dict(shout=(lambda a:np.interp(a,[24,34,46,62],[10.,7.5,5.5,2.]),3.,1.05),smile=(lambda a:np.interp(a,[24,34,46,62],[3.,4.5,5.,2.]),lambda a:np.interp(a,[25,34,44,54,63],[0.,3.,4.,3.,0.]),1.),
        cry=(lambda a:90.5-.045*(np.clip(a,24,63)-25)+2.2*(1-((a-43)/20)**2),None,lambda a:np.interp(a,[24,34,50],[.4,.85,1.25]))); Y.SPIKE=dict(cry=[[(56,91),(62.5,88.5),(70,91.5)],[(54,89.5),(61,87.5),(67,84)],[(30,91.5),(26,90.5),(22.5,87.5)]])
    if c['id']=='ren': Y.LID['roar']=Y.LID['shoutl']=Y.LID['shout']
    if c['id']=='ren': SMALL.update(shout=(.84,.84),shoutl=(.84,.84),roar=(.84,.84),smile=(.94,.84))
    P=B.fit(B.read(_3+'/basehead/'+c['vrm']),c['eye'],c['y'],c['yz'])
    for k in ('skin','line','lash','white','iris','high','brow'): P[k]=B.sub(P[k])
    P['skin']=B.sub(P['skin'])
    for a in c['local']: B.local(P,*a)
    K.warp(P,lift(P)); K.warp(P,contour(P))
    for f in c['warp']: K.warp(P,f)
    K.warp(P,contour(P)); K.warp(P,contour(P)); K.warp(P,ES.reshape(P,c['eyes'])); disc(P,c['eyes']['iris'])
    K.warp(P,lip); K.warp(P,grin); smile(P,.5); K.warp(P,contour(P)); K.warp(P,under(P)); K.warp(P,contour(P)); K.warp(P,under(P))
    m=P['mouth']; u=m['uv'][m['f']].mean(1); m['f']=m['f'][~((u[:,0]<.5)&(u[:,1]<.5))]
    P['hole']={k:(dict(d) if isinstance(d,dict) else d) for k,d in P.items()}; Y.build(P,B.nrm)   # hole=まぶたの穴がある元の面（肌の絵を描く時だけ使う）
    s=P['skin']; n=B.nrm(s['v'],s['f']); a,b,h=c['ball']; e=np.stack([s['v'][:,0]/a**2,(s['v'][:,1]+10)/b**2,(s['v'][:,2]-95)/h**2],1); e/=np.linalg.norm(e,axis=1,keepdims=True); k=c['round']; s['n']=n*(1-k)+e*k
    if c['id']=='ren': import mouth,expr_ren; mouth.build(P,expr_ren.specs()); Y.PUSH=dict(shout=11.,shoutl=11.,roar=11.); Y.push(P); P['hole']['own_mouth']=True
    return P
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
def paint(P,c,out):
    draw(P,c,out)
    if c['id']=='ren':
        import mouth,expr_ren; mouth.brows(P,expr_ren.specs(),c['brow_shape']); Y.push(P,('brow',)); mouth.fx(P,out,slash=-1.,marks=expr_ren.MARKS()); Y.push(P,('fx',))
def draw(P,c,out):
    Y.paint(out); full,P=P,P['hole']; K.skin(P,c,out+'_fskin.png')
    I=Image.open(out+'_fskin.png').convert('RGB'); a=np.asarray(I.resize((1024,1024)),float); pos,ok=B.posmap(P['skin']); x,y,z=np.moveaxis(pos,-1,0); e=K.ss(74,79,np.abs(x))*K.ss(16,10,y)   # 耳の内側：影の面と、ふちの線
    el=lambda cy,cz,ry,rz:np.hypot((y-cy)/ry,(z-cz)/rz); q=el(-12,89,11,18); a=a+(K.rgb('#cf7a52')-a)*(e*K.ss(1.02,.92,q)*1.)[...,None]; a=a+(K.rgb('#f3b98c')-a)*(e*K.ss(1.02,.9,el(-9,82,6,9)))[...,None]; a=a+(K.rgb('#7a3a28')-a)*(e*np.exp(-((q-1)/.10)**2)*K.ss(78,92,z))[...,None]
    s=P['skin']; E=np.sort(np.vstack([s['f'][:,[0,1]],s['f'][:,[1,2]],s['f'][:,[2,0]]]),1); _,ix,w=np.unique(np.round(s['v'],4),axis=0,return_index=True,return_inverse=True); E=np.sort(w.ravel()[E],1); u,n=np.unique(E,axis=0,return_counts=True); b=s['v'][ix][np.unique(u[n==1])]; b=b[(np.abs(b[:,0])<34)&(b[:,2]>28)&(b[:,2]<52)&(b[:,1]>60)]; hw=np.abs(b[:,0]).max()   # 口の合わせ目に沿う線
    zs=np.array([b[np.abs(np.abs(b[:,0])-t)<3.,2].mean() for t in np.linspace(0,hw,9)]); ax=np.abs(x); zl=np.interp(ax,np.r_[np.linspace(0,hw,9),hw+4],np.r_[zs,zs[-1]+2.2])+1.3; hw+=4; m=(0. if P.get('own_mouth') else 1.)*np.exp(-((z-zl)/(.7+.4*K.ss(hw*.5,hw*.9,ax)))**2)*K.ss(hw+2,hw-1,ax)*(.6+.3*K.ss(hw*.45,hw,ax))*(y>40); a=a+(K.rgb('#6a2a1e')-a)*m[...,None]
    nw=(1.,3.6) if c['id']=='ren' else NOSEW; t=K.ss(1.15,.8,np.hypot((x+1.6)/nw[0],(z-NOSE)/nw[1]))*(y>70)*.8; a=a+(K.rgb('#a8483a')-a)*t[...,None]   # 鼻先の縦の一筆
    Image.fromarray(a.clip(0,255).astype('uint8')).resize((2048,2048),Image.LANCZOS).save(out+'_fskin.png')
    K.brow(P,c,out+'_fbrow.png'); full['brow']=P['brow']
    if full['mouth'].get('own'): full['mouth']['tex'].save(out+'_fmouth.png'); return
    t=np.asarray(P['mouth']['tex'].convert('RGB')).copy(); h=len(t)//2; t[h:]=K.rgb('#a4524a'); t[:h,h:]=K.rgb('#bf6c62'); Image.fromarray(t).save(out+'_fmouth.png')   # 口の中は平らな2色。奥の暗い色は、斜めから見ると端に黒い点で残る
SMALL={}   # 表情ごとの瞳の大きさ(横,縦)
def IRISZ(e):
    q=[SMALL[k] for k,w in e.items() if k in SMALL and w>.5]; return q[0] if q else (1.,1.)
def scene(P,out,expr={},yaw=0):
    if expr: Y.shown(P,expr,out,size=IRISZ(expr))
    S=[]; o=dict(skin=0,mouth=1,eyeL=2,eyeR=3,lash=4,brow=7)
    for k,i in o.items():
        d=P[k]; v=d['v']+sum(w*d['m'][a] for a,w in expr.items() if a in d['m']) if expr else d['v']; q=dict(v=v,f=d['f'],uv=d['uv'],n=d.get('n'),tex=out+'_f%s.png'%k,order=i,sh=(.93,.72,.66),th=-.32,soft=.12)
        if k=='skin': a=np.abs(v[:,0]); q.update(ol=LINE,back=np.maximum.reduce([14*ss(1.5,.9,np.hypot((v[:,1]-6)/10,(v[:,2]-55)/9))*(a>50),60*ss(52,40,a)*ss(8,20,v[:,2])*ss(66,58,v[:,2])*(v[:,1]>50),110*ss(48,38,a)*ss(48,56,v[:,2])*ss(136,126,v[:,2])*np.maximum(ss(4,10,a),ss(100,88,v[:,2]))*(v[:,1]>50)]))   # 口もとの線は奥へ下げ、頬の手前には出さない
        elif k=='mouth': q.update(sh=(1,1,1))
        elif k in ('eyeL','eyeR'): q.update(mode=2,bias=1.,**(dict(tex=out+'_f%s_x.png'%k) if expr else {}))
        else: q.update(mode=2,bias=2.)
        q['rid']=dict(skin=2,mouth=2).get(k,0); S.append(q)
    if 'fx' in P and any(expr.get(k) for k in ('f_blush','f_tear')):
        import mouth; mouth.fx_show(out,expr.get('f_blush',0.),expr.get('f_tear',0.)); d=P['fx']; S.append(dict(v=d['v']+sum(w*d['m'][a] for a,w in expr.items() if a in d['m']),f=d['f'],uv=d['uv'],tex=out+'_ffx_x.png',order=8,mode=2,bias=1.5,sh=(1,1,1),rid=0))
    return S
if __name__=='__main__':
    import view as V,time; o='/tmp/r2/ren56'; os.makedirs('/tmp/r2',exist_ok=True); P=shape(); paint(P,CFG,o); S=V.Scene(scene(P,o)); V.compare(S,'/tmp/r2/cmp.jpg')
    from PIL import Image; W=Image.new('RGB',(1600,800)); [W.paste(S.shot(y,p,(0,10,85),250,(400,400)),((i%4)*400,(i//4)*400)) for i,(y,p) in enumerate(((0,0),(25,0),(45,0),(65,0),(-35,0),(0,-20),(0,25),(35,20)))]; W.save('/tmp/r2/turn.jpg',quality=90)
