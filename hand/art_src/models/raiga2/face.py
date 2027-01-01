# ライガの顔。作り方は ren2/face.py と同じで、寸法と色だけを concept/03_raiga.png から測った値に替える
# 横顔は全身の横向き(1画素=2.1)、正面の幅は正面の立ち姿の顔から。あご先 z=0
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[_h+'/../ren2']
import importlib.util as _u; _s=_u.spec_from_file_location('face_core',_h+'/../ren2/face.py'); F=_u.module_from_spec(_s); _s.loader.exec_module(F)
import eyes as Y; from PIL import Image,ImageFilter
while _h in sys.path: sys.path.remove(_h)
sys.path.append(_h+'/../ren2'); sys.path.insert(0,_h)   # hair などは、このフォルダのものを先に読む
F.WID=[(-3,1),(0,6),(4,11.5),(8,17),(12,22.5),(16,27.5),(20,32.5),(24,37),(28,41),(32,44.5),(36,47.5),(44,52.5),(52,56),(60,58.5),(80,63.5),(97,66.5),(115,68),(140,67)]
F.EDGE=[(-3,-9),(0,0),(2,2.1),(4.2,2.8),(8.4,3.8),(12.6,4.8),(17,5.),(21,6.4),(25,9.),(28.5,11.5),(33,11.8),(36,13.4),(40,17.2),(44,18.),(48,18.7),(52.5,21.2),(56.7,25.6),(61,29.4),(65,32.),(68,32.),(71.4,27.2),(75.6,22.4),(80,17.),(84,13.4),(88,11.2),(95,10.),(105,10.4),(127,9.),(145,5.),(170,-6)]
F.PRO=[(z,y-F.LINE+1.8*F.ss(54,44,z)*F.ss(0,4,z)) for z,y in F.EDGE]; F.UND=[(35,10.5),(45,7.5),(52,5.),(65,1.8),(75,0.),(83,-.6),(87,-.2)]; F.TIP=66.5; F.NOSE=-90
exec(open(_h+'/eyeset.py').read())   # 目の形と色（Y の設定）
EAR=[]   # 耳を外した頬の面の式
def dent(p):   # 口の両わきを少し奥へ。横顔で口の線が設定画の長さに見えるように
    p=p.copy(); a=F.np.abs(p[:,0]); p[:,1]-=3.*F.np.exp(-((a-24)/10)**2-((p[:,2]-37)/11)**2)*F.ss(40,60,p[:,1]); return p
def cheek(p):   # 頬のくぼみは、真横から裏の面が見えるのでうめる
    p=p.copy(); a=F.np.abs(p[:,0]); k=F.ss(10,15,a)*F.ss(42,36,a)*F.ss(56,64,p[:,2])*F.ss(84,77,p[:,2])*F.ss(66,72,p[:,1]); p[:,1]+=k*F.np.maximum(81.6-.05*(a-12)-p[:,1],0)
    for c,h,r in (((51.5,81,69),1.7,7.),((32,82,32),1.6,7.)):   # 斜めから見た頬の輪郭の、小さなくぼみをうめる
        g=h*F.np.exp(-((a-c[0])**2+(p[:,1]-c[1])**2+(p[:,2]-c[2])**2)/(2*r*r)); p[:,0]+=F.np.sign(p[:,0])*.69*g; p[:,1]+=.72*g
    return p
def scalp(p):   # 髪の下の頭の皮が、低くした髪のすき間から見えないように沈める
    p=p.copy(); k=F.ss(164,186,p[:,2]); p[:,2]-=k*(.32*(p[:,2]-164)+4); k=F.ss(70,40,p[:,1])*F.ss(140,165,p[:,2]); p[:,:2]*=(1-.1*k)[:,None]; return p
CFG=dict(F.CFG,warp=[F.soft,F.eyefwd,dent],id='raiga',ear=0.,eye=(40.,95.),skin='#fec996',keep=[(0,41,.01,.01)],brow='#2b1016',brow_shape=BROW,local=[((0,37),(24,12),(1.12,1.),('skin','mouth'))],
  paint=[('#f0a070',.14,49,58,20,11),('#f0a080',.14,42,112,24,7),('#d9876a',.20,0,26.5,7,2.)])
def tuck(P,specs):
    """開いた口の内側へ残った肌を、奥へ下げる"""
    import mouth,expr; np=F.np; s=P['skin']; f=P['mface']; w,ix=f.w,f.ix; p=s['v'][ix]; E=w[s['f']]; E=np.vstack([E[:,[0,1]],E[:,[1,2]],E[:,[2,0]]]); E=np.vstack([E,E[:,::-1]]); se=f.seam; rim=np.hypot(p[:,0]-np.clip(p[:,0],se[0,0],se[-1,0]),p[:,2]-np.interp(p[:,0],se[:,0],se[:,1]))<1.6
    near=(p[:,1]>30)&(p[:,2]>-4)&(p[:,2]<78)&(np.abs(p[:,0])<66); deg=np.bincount(E[:,0],minlength=len(p))[:,None]
    for k,sp in specs.items():
        f.J=sp.get('jaw',0.); U,L,B=mouth.shapes(f,sp); f.J=0.
        if not B or np.abs(U-L).max()<2: continue
        if k in expr.ART and k!='shout':   # 口角のまわりの肌がしわ状に折り重ならないよう、動きをならす
            m=s['m'][k][ix]; d=m[:,[0,2]].copy(); mv=near&~rim
            for _ in range(60): a=np.stack([np.bincount(E[:,0],d[E[:,1],j],len(p)) for j in (0,1)],1)/deg; d[mv]=a[mv]
            f.J=sp.get('jaw',0.); y1=f.y(p[:,[0,2]]+d); f.J=0.; dy=(y1-f.y(p[:,[0,2]]))*F.ss(34,52,p[:,1]); n=m.copy(); n[mv]=np.c_[d[:,0],dy,d[:,1]][mv]; s['m'][k]=n[w]
        q=s['v']+s['m'][k]; C=np.vstack([U,L[::-1]]); c=C.mean(0); i=Y.inside(c+(C-c)*(1.0 if k=='smirk' else .985),q[:,[0,2]])&(q[:,1]>45); s['m'][k][i,1]-=14.; print('口の内側の肌',k,i.sum())
def shape(c=CFG,fit=True):
    P=F.shape(c); f=_h+'/face_fit.npz'
    if fit and os.path.exists(f):   # 設定画の顔4枚の輪郭へ合わせた、頬と口のわきとあごの直し（fit.py が求める）
        from fit import move; C=F.np.load(f)['C']; fn=lambda p:move(p,C)
        H=P.pop('hole'); F.K.warp(P,fn); F.K.warp(H,fn); P['hole']=H
        v=P['skin']['v']; e=v[(F.np.abs(v[:,0])>73)&(v[:,1]<26)]; lo,hi=e.min(0),e.max(0); ax=F.np.abs(e[:,0]).max(); print('耳',lo.round(),hi.round())
        def ear(p):   # 土台の耳は平らにならして頬の面へ戻す（耳は extra.ear で作り直す）
            np=F.np; a=np.abs(p[:,0]); w=F.ss(58,64,a)*F.ss(34,26,p[:,1])*F.ss(26,40,p[:,2])*F.ss(134,126,p[:,2])*F.ss(-60,-45,p[:,1]); k=(a>44)&(w<.02)&(p[:,1]>-45)&(p[:,1]<48)&(p[:,2]>30)&(p[:,2]<145); Q=lambda p:np.stack([np.ones(len(p)),p[:,1],p[:,2],p[:,1]**2,p[:,1]*p[:,2],p[:,2]**2],1)/[1,50,90,2500,4500,8100]
            
            if EAR[0] is None: EAR[0]=np.linalg.lstsq(Q(p[k]),a[k],rcond=None)[0]
            q=p.copy(); x=np.clip(Q(p)@EAR[0],50,68); q[:,0]=np.sign(p[:,0])*(a+(np.minimum(x,a)-a)*w); return q
        H=P.pop('hole'); EAR.clear(); EAR.append(None); ear(P['skin']['v']); F.K.warp(P,ear); F.K.warp(P,cheek); F.K.warp(P,scalp); P['hole']=H; s=P['skin']; n=F.B.nrm(s['v'],s['f']); a,b,h=c['ball']; e=F.np.stack([s['v'][:,0]/a**2,(s['v'][:,1]+10)/b**2,(s['v'][:,2]-95)/h**2],1); e/=F.np.linalg.norm(e,axis=1,keepdims=True); k=(F.ss(56,62,s['v'][:,2])*F.ss(88,82,s['v'][:,2])*F.ss(6,10,F.np.abs(s['v'][:,0]))*F.ss(55,62,s['v'][:,1]))[:,None]; n=n*(1-k)+e*k; n[:,0]+=F.np.sign(s['v'][:,0])*.6*k[:,0]*F.ss(34,22,F.np.abs(s['v'][:,0])); n=n*(1-c['round'])+e*c['round']; w=F.ss(34,16,s['v'][:,2])*F.ss(30,55,s['v'][:,1])*F.ss(40,22,F.np.abs(s['v'][:,0])); n[:,2]+=1.1*w; n[:,1]+=.5*w; np=F.np; v=s['v']; w=F.ss(50,56,np.abs(v[:,0]))*F.ss(34,26,v[:,1]); n=n*(1-w[:,None])+np.stack([np.sign(v[:,0]),0*w,0*w],1)*w[:,None]; s['n']=n   # あご先に影の帯を出さない（設定画と同じ）
    if os.path.exists(_h+"/expr.py"): import mouth,expr; mouth.build(P,expr.SPECS); tuck(P,expr.SPECS); P["hole"]["own_mouth"]=True
    return P
def brow(P,c,o,n=48):
    """眉。設定画の太さの帯を、顔の面のすぐ上に置く"""
    np=F.np; q=np.array(c['brow_shape'],float); d=np.r_[0,np.cumsum(np.hypot(*np.diff(q[:,:2],axis=0).T))]; t=np.linspace(0,d[-1],n); x,z,w=(F.PI(d,q[:,k])(t) for k in range(3)); g=np.stack([np.gradient(x),np.gradient(z)],1); g/=np.linalg.norm(g,axis=1,keepdims=True); V=[];T=[]
    for i,s in enumerate((1,-1)):
        p=np.vstack([np.stack([x-g[:,1]*w*k,z+g[:,0]*w*k],1) for k in (-1,-.5,0,.5,1)])*[s,1]; V.append(np.c_[p[:,0],P['mface'].y(p)+1.5,p[:,1]]); f=np.array([u for r in range(4) for j in range(n-1) for a in (r*n+j,) for u in ((a,a+1,a+n+1),(a,a+n+1,a+n))]); T.append((f if s<0 else f[:,::-1])+i*5*n)
    v=np.vstack(V); f=np.vstack(T); k=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])[:,1].sum(); P['brow']=dict(v=v,f=f if k>0 else f[:,::-1],uv=np.full((len(v),2),.5),m={k:np.zeros_like(v) for k in P['skin']['m']}); Image.new('RGBA',(8,8),c['brow']).save(o+'_fbrow.png')
NOSE=[(280.3,102),(282.4,109),(283.4,115),(284.6,120.2),(281.4,117.9),(280.1,114.8),(280.2,108.6)]   # 鼻すじの影（正面、叫び、照れの3枚で同じ側にある）
def nose(P,o):
    from PIL import ImageDraw; import fit; np=F.np; q=np.load(_h+'/face_fit.npz')['q_front']; g=P['mface'].onto(np.array(NOSE,float),q,0.); pos,ok=F.B.posmap(P['hole']['skin']); x,z=pos[...,0],pos[...,2]; k=16; m=Image.new('L',(60*k,70*k)); ImageDraw.Draw(m).polygon([((u+30)*k,(w-45)*k) for u,w in g],fill=255); m=np.asarray(m.filter(ImageFilter.GaussianBlur(5)),float)/255
    from scipy.ndimage import map_coordinates as mc; t=mc(m,[(z-45)*k,(x+30)*k],order=1,cval=0)*F.ss(-.4,0.,x+np.interp(z,[68,84],[4.,2.4]))*(pos[...,1]>60)*F.ss(92,84,z); I=Image.open(o+'_fskin.png').convert('RGB'); t=np.asarray(Image.fromarray((t*255).astype('uint8')).resize(I.size,Image.BICUBIC),float)[...,None]/255; a=np.asarray(I,float); Image.fromarray((a+(np.array([196,104,72.])-a)*t*.95).clip(0,255).astype('uint8')).save(o+'_fskin.png')
def paint(P,c,o):
    F.paint(P,c,o); import mouth,expr; brow(P,c,o); mouth.brows(P,expr.SPECS,c['brow_shape']); mouth.fx(P,o,slash=-1.,marks=expr.MARKS); nose(P,o); import extra; extra.jaw(P,o,F.B); P['ear']=extra.ear(o+'_fear.png')
    for k,(l,r) in TILT.items():   # 目とまつ毛を左右別に上げ下げする
        for n in ('eyeL','eyeR','lash'): v=P[n]['v']; d=F.np.where(v[:,0]>0,l,r); g=lambda z:P['mface'].y(F.np.c_[v[:,0],z]); P[n]['m'].setdefault(k,F.np.zeros_like(v)); P[n]['m'][k][:,1]+=g(v[:,2]+d)-g(v[:,2]); P[n]['m'][k][:,2]+=d
        b=P['brow']; z=b['v']; d=F.np.where(z[:,0]>0,l,r+2.5); u=P['mface'].y(F.np.c_[z[:,0],z[:,2]+d])-P['mface'].y(z[:,[0,2]]); b['m'][k]=F.np.c_[u*0,u,d]   # 眉は、ふだんの形のまま目と一緒に上下する
    Y.PUSH=dict(smirk=(10.,0.)); Y.push(P,('skin','eyeL','eyeR','lash','brow'))   # にやりの絵のように、斜めから見た奥の目がつぶれない
def scene(P,out,expr={},yaw=0):
    np=F.np; ss=F.ss; S=F.scene(P,out,expr,yaw); q=S[0]; v=q['v']; a=np.abs(v[:,0]); z=v[:,2]; y=v[:,1]   # 顔の内側へ入る線は奥へ下げる
    q['th']=-.62   # 斜め後ろから見た頬に、にじんだ影を出さない
    q['back']=np.maximum.reduce([45*ss(57,53,a)*ss(30,36,a)*ss(52,60,z)*ss(122,112,z)*(y>50),14*ss(1.5,.9,np.hypot((y-8)/10,(z-62)/9))*(a>50),10*ss(30,38,a)*ss(28,22,z)*ss(16,24,y)*ss(66,58,y),9*ss(32,24,a)*ss(5,9,z)*ss(26,20,z)*(y>62),12*ss(56,46,a)*ss(8,20,z)*ss(66,58,z)*(y>45),60*ss(36,28,a)*ss(8,20,z)*ss(66,58,z)*(y>50),90*ss(50,42,a)*ss(48,56,z)*ss(136,126,z)*np.maximum(ss(4,10,a),ss(100,88,z))*(y>50),(60 if expr.get('shout') else 14)*ss(40,34,a)*(ss(-.5,1.5,z) if expr.get('shout') else ss(4,7,z))*ss(28,22,z)*(y>56)]); q['ol']=np.broadcast_to(np.asarray(q['ol'],float),(len(v),))*.8; S[4]['bias']=5.; S[5]['bias']=6.; S.append(P['ear']); return S
CHIN=F.CHIN; LINE=F.LINE
if __name__=='__main__':
    import view as V; from PIL import Image; o='/tmp/rg/fc'; P=shape(); paint(P,CFG,o); W=Image.new('RGB',(2400,1200))
    for i,(y,p) in enumerate(((0,0),(-90,0),(-40,8),(-15,-8),(40,0),(-65,0),(0,20),(20,-20))): W.paste(V.Scene(scene(P,o,{},y)).shot(y,p,(0,20,85),230,(600,600),light=V.follow(y)),(i%4*600,i//4*600))
    W.save('/tmp/rg/face.jpg',quality=92)
