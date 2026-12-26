# 土台の顔を人物に合わせ、肌・目の絵を描いて書き出す。人物ごとの寸法と色は、各フォルダの nface.py の CFG で決める
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path+=[_h,_h+'/..',_h+'/../ren56']
import numpy as np, basehead as B, faceshade as FS
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, grey_dilation as gd, map_coordinates as mc
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1))
G=lambda x,z,cx,cz,sx,sz:np.exp(-(((np.abs(x) if cx else x)-cx)/sx)**2-((z-cz)/sz)**2)   # cx=0 は真ん中に一つ、それ以外は左右に一つずつ
def warp(P,fn):
    """fn(v)->新しい位置。表情の動く量も、同じ変形を掛けた差で求め直す"""
    for d in P.values(): v=d['v'].copy(); q=fn(v); d['m']={k:fn(v+m)-q for k,m in d['m'].items()}; d['v']=q
def shape(c):
    P=B.fit(B.read(_h+'/'+c['vrm']),c['eye'],c['y'],c['yz'])
    for k in ('skin','line','lash','white','iris','high','brow'): P[k]=B.sub(P[k])
    P['skin']=B.sub(P['skin'])
    for a in c['local']: B.local(P,*a)
    for f in c['warp']: warp(P,f)
    if 'scalp' in c:   # 生え際から上は、髪の土台より内側へ収める
        C,E,k,z0=c['scalp']; v=P['skin']['v']; d=v-C; r=np.sqrt(((d/np.array(E))**2).sum(1)); t=ss(z0-10,z0+10,v[:,2]); v[:]=C+d*(1+(np.minimum(1,k/np.maximum(r,1e-6))-1)*t)[:,None]
    m=P['mouth']; u=m['uv'][m['f']].mean(1); m['f']=m['f'][~((u[:,0]<.5)&(u[:,1]<.5))]   # 歯は使わない。小さい口では端に白い切れ端が見える
    s=P['skin']; n=B.nrm(s['v'],s['f']); a,b,h=c['ball']; e=np.stack([s['v'][:,0]/a**2,(s['v'][:,1]+10)/b**2,(s['v'][:,2]-95)/h**2],1); e/=np.linalg.norm(e,axis=1,keepdims=True); k=c['round']; s['n']=n*(1-k)+e*k   # 鼻と口もとの細かい凹凸で影が汚れないよう、大きな丸みの向きと混ぜる
    return P
def skin(P,c,path):
    """肌の絵。頭の上の位置を使って描くので、赤みや影がどの角度でも顔に沿う"""
    pos,ok=B.posmap(P['skin']); o=np.asarray(P['skin']['tex'].resize((1024,1024)).convert('RGB'),float); x,y,z=np.moveaxis(pos,-1,0); fr=ss(-10,25,y); base=rgb(c['skin'])
    d=(o-gf(o,(14,14,0)))*c.get('line_gain',1.5); keep=np.max([G(x,z,*q) for q in c['keep']],0); a=base+d*keep[...,None]   # 土台の絵からは、口の線と鼻の点だけをもらう
    er=ss(22,14,y)*ss(74,80,np.abs(x)); q=np.clip(o/np.percentile(o[er>.5],85,axis=0),0,1)**1.2*[.96,.87,.83]; a*=1-er[...,None]*(1-q)   # 耳の内側の影は土台の絵のまま
    def add(h,m): nonlocal a; m=np.clip(m*fr,0,1)[...,None]; a=a*(1-m)+rgb(h)*m
    for h,w,*q in c['paint']: add(h,w*G(x,z,*q))
    h,w,cx,cz,hw,bow,t=c['crease']; add(h,w*np.exp(-((z-(cz-((np.abs(x)-cx)/hw)**2*bow))/t)**2)*ss(hw*1.08,hw*.87,np.abs(np.abs(x)-cx-1)))   # 二重の線
    h,z0,z1=c['under']; add(h,.45*ss(z1,z0,z)+.5*ss(30,0,y)*(1-er))
    if FS.MASK is not None:   # 前髪がおでこに落とす影
        M=np.asarray(FS.MASK,float)/255; hh,ww=M.shape; e=c['eye'][1]; m=mc(gf(M,4),[np.clip((260-z)/320*hh,0,hh-1),np.clip((x+100)/200*ww,0,ww-1)],order=1)*ss(10,40,y)*np.where(np.abs(x)>19,ss(e+28,e+36,z),1); a*=1-m[...,None]*(1-np.array(c['shadow']))   # まぶたには描かない（閉じた時に縦に伸びる）
    Image.fromarray(np.clip(a,0,255).astype('uint8')).resize((2048,2048),Image.LANCZOS).save(path)
def line(im,path,ink,wine,thick,gain=1.7,flat=None):
    """白黒の線の絵を、ink から wine へ変わる色に替え、線を太らせる。flat があれば一色"""
    im=im.resize((im.width*2,im.height*2),Image.LANCZOS); q=np.asarray(im,float); l=q[...,:3].mean(-1)/255; al=q[...,3]/255
    if thick: al=gf(gd(al,(thick,3)),1.); l=np.clip(l*1.2-.45,0,1)
    k=np.array(rgb(flat))[None,None]*np.ones((*l.shape,1)) if flat else rgb(ink)+(rgb(wine)-rgb(ink))*np.clip(l*1.1,0,1)[...,None]; Image.fromarray(np.dstack([k,np.clip(al*gain,0,1)*255]).astype('uint8')).save(path)
def brow(P,c,path):
    """眉を、頭の上の位置で形を決めて描く。c['brow_shape']=[(x,z,太さ)…] 眉頭から眉尻へ"""
    from scipy.interpolate import PchipInterpolator as PI
    d=P['brow']; pos,ok=B.posmap(d,2048); x,y,z=np.moveaxis(pos,-1,0); q=np.array(c['brow_shape'],float); a=np.abs(x); t=np.clip(a,q[0,0],q[-1,0]); m=PI(q[:,0],q[:,1])(t); w=PI(q[:,0],q[:,2])(t)/2; e=np.hypot(a-t,z-m); al=np.clip((w-e)/.35+.5,0,1)*ok
    k=rgb(c['brow']); Image.fromarray(np.dstack([np.broadcast_to(k,(*al.shape,3)),al*255]).astype('uint8')).resize((1024,1024),Image.LANCZOS).save(path)
def iris(P,c,path):
    """瞳の絵を描き、土台の瞳の場所へ左右とも置く"""
    import eyekit as K; t='/tmp/%s_iris.png'%c['id']; K.iris(t,c['iris']); I=Image.open(t)
    t=P['iris']['tex']; al=np.asarray(t)[...,3]>60; W,H=t.size; al[int(H*.85):]=False; o=Image.new('RGBA',(W*2,H*2),(*[int(v) for v in rgb(c['iris']['dark'])],0))
    for h in (0,1): m=al.copy(); m[:,(W//2 if h==0 else 0):(W if h==0 else W//2)]=False; yy,xx=np.where(m); a,b,r,d=xx.min(),yy.min(),xx.max()+1,yy.max()+1; o.paste(I.resize(((r-a)*2,(d-b)*2),Image.LANCZOS),(a*2,b*2))
    o.save(path)
def build(c,out,Hinv,to):
    mask='/tmp/%s_mask.png'%c['id']
    if FS.MASK is not None: FS.MASK.save(mask)
    P=shape(c); skin(P,c,out+'_fskin.png'); iris(P,c,out+'_firis.png'); i,w,w2=c['ink']; tl,ta=c['thick']; line(P['line']['tex'],out+'_fline.png',i,w,tl); line(P['lash']['tex'],out+'_flash.png',i,w2,ta); brow(P,c,out+'_fbrow.png') if 'brow_shape' in c else line(P['brow']['tex'],out+'_fbrow.png','','',0,1.6,c['brow'])
    for k in ('mouth','white','high'): P[k]['tex'].save(out+'_f%s.png'%k)
    B.write(out+'_face.glb',P,['skin','mouth','white','iris','high','line','lash','brow'],Hinv,to)
def quick(c,char,to):
    """体は書き出さず、顔だけを作り直す。to=頭の単位 -> 体の単位"""
    import json,struct; out=_h+'/../../../assets/models/%s56'%c['id']; b=open(out+'.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); D=b[28+n:]; s=j['skins'][0]; i=[j['nodes'][k]['name'] for k in s['joints']].index('Head'); a=j['accessors'][s['inverseBindMatrices']]; v=j['bufferViews'][a['bufferView']]
    H=np.frombuffer(D,'<f4',16,v.get('byteOffset',0)+64*i).reshape(4,4).T; C=lambda v:np.asarray(v,float)[...,[0,2,1]]*char.SC; m='/tmp/%s_mask.png'%c['id']
    if os.path.exists(m): FS.MASK=Image.open(m)
    build(c,out,H,lambda q:C(to(np.asarray(q))))
