# ナインの顔：土台の顔を合わせ、肌・目の絵を描いて書き出す
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path+=[_h+'/../'+k for k in ('basehead','ren56','sona56','.')]
import numpy as np, basehead as B, faceshade as FS
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float); ss=lambda a,b,x:(lambda q:q*q*(3-2*q))(np.clip((x-a)/(b-a),0,1))
def shape():
    P=B.fit(B.read()); 
    for k in ('skin','line','lash','white','iris','high','brow'): P[k]=B.sub(P[k])
    P['skin']=B.sub(P['skin']); B.local(P,(0,29),(24,12),(.80,.92),('skin','mouth'))   # 口は幼く小さめに
    B.local(P,(41,87),(27,25),(1.10,1.12))   # 目をひと回り大きく
    for d in P.values():   # お手本（heads_v5）の比率へ：目からあごまでを短く、頬をふっくら
        v=d['v']; lo=v[:,2]<88; k=np.where(lo,.915,1.); v[:,2]=88-(88-v[:,2])*k; w=1+.045*np.exp(-((v[:,2]-46)/20)**2)*(v[:,1]>-10); v[:,0]*=w
        for m in d['m'].values(): m[:,2]*=k; m[:,0]*=w
    m=P['mouth']; u=m['uv'][m['f']].mean(1); m['f']=m['f'][~((u[:,0]<.5)&(u[:,1]<.5))]   # 歯は使わない。小さい口では端に白い切れ端が見える
    s=P['skin']; n=B.nrm(s['v'],s['f']); e=np.stack([s['v'][:,0]/95**2,(s['v'][:,1]+10)/120**2,(s['v'][:,2]-95)/190**2],1); e/=np.linalg.norm(e,axis=1,keepdims=True); s['n']=n*.55+e*.45   # 鼻と口もとの細かい凹凸で影が汚れないよう、大きな丸みの向きと混ぜる
    return P
G=lambda x,z,cx,cz,sx,sz:np.exp(-(((np.abs(x) if cx else x)-cx)/sx)**2-((z-cz)/sz)**2)
def skin(P,path):
    """肌の絵。頭の上の位置を使って描くので、赤みや影がどの角度でも顔に沿う"""
    pos,ok=B.posmap(P['skin']); o=np.asarray(P['skin']['tex'].resize((1024,1024)).convert('RGB'),float); x,y,z=np.moveaxis(pos,-1,0); fr=ss(-10,25,y)
    base=rgb('#ffdccb'); d=(o-gf(o,(14,14,0)))*1.5; keep=np.maximum(G(x,z,0,34,20,7),G(x,z,0,60,9,8)); a=base+d*keep[...,None]   # 土台の絵からは、口の線と鼻の点だけをもらう
    def add(c,m): nonlocal a; m=np.clip(m*fr,0,1)[...,None]; a=a*(1-m)+rgb(c)*m
    add('#ff7f7c',.62*G(x,z,50,60,20,13)); add('#ff9f94',.40*G(x,z,46,60,28,19))   # 頬から目の下へ広がる赤み
    add('#e08a80',.42*G(x,z,46,109,24,8)); add('#cc5f5c',.48*G(x,z,61,98,12,9)); add('#e87a74',.55*G(x,z,50,70,20,4.5))   # 上まぶた、目尻、下まぶた
    cz=104-((np.abs(x)-42)/24)**2*9+4; add('#b4625a',.75*np.exp(-((z-cz-7)/1.0)**2)*ss(26,21,np.abs(np.abs(x)-43)))   # 二重の線
    add('#f39a8c',.35*G(x,z,0,58,8,6)); add('#fffaf4',.85*G(x,z,0,64,2.6,3.2)); add('#e8877c',.30*G(x,z,0,29.5,8,2.6)); add('#fff2ea',.4*G(x,z,0,25,6,2.4)); add('#f2ae9c',.45*ss(17,6,z)+.5*ss(30,0,y))
    if FS.MASK is not None:   # 前髪がおでこに落とす、赤みのある影
        M=np.asarray(FS.MASK,float)/255; h,w=M.shape; m=mc(gf(M,4),[np.clip((260-z)/320*h,0,h-1),np.clip((x+100)/200*w,0,w-1)],order=1)*ss(10,40,y)*np.where(np.abs(x)>19,ss(116,124,z),1); a*=1-m[...,None]*(1-np.array([.96,.74,.70]))   # まぶたには影を描かない（閉じた時に縦に伸びる）
    Image.fromarray(np.clip(a,0,255).astype('uint8')).resize((2048,2048),Image.LANCZOS).save(path)
def line(im,path,ink,wine,thick,gain=1.7,flat=None):
    """白黒の線の絵を、こげ茶から赤茶へ変わる色に替え、線を太らせる"""
    from scipy.ndimage import grey_dilation as gd
    im=im.resize((im.width*2,im.height*2),Image.LANCZOS); q=np.asarray(im,float); l=q[...,:3].mean(-1)/255; al=q[...,3]/255
    if thick: al=gf(gd(al,(thick,3)),1.); l=np.clip(l*1.2-.45,0,1)
    c=np.array(rgb(flat))[None,None]*np.ones((*l.shape,1)) if flat else rgb(ink)+(rgb(wine)-rgb(ink))*np.clip(l*1.1,0,1)[...,None]; Image.fromarray(np.dstack([c,np.clip(al*gain,0,1)*255]).astype('uint8')).save(path)
def iris(P,path):
    """瞳の絵を描き、土台の瞳の場所へ左右とも置く"""
    sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); import eyekit as K; K.iris('/tmp/ni_iris.png',dict(dark='#13205a',mid='#2562b8',light='#62bdf0',glow='#c4f0ff',pup='#0b1338'))
    t=P['iris']['tex']; al=np.asarray(t)[...,3]>60; W,H=t.size; o=Image.new('RGBA',(W*2,H*2),(18,36,92,0)); I=Image.open('/tmp/ni_iris.png')
    for h in (0,1): m=al.copy(); m[:,(W//2 if h==0 else 0):(W if h==0 else W//2)]=False; yy,xx=np.where(m); a,b,c,d=xx.min(),yy.min(),xx.max()+1,yy.max()+1; j=I.resize(((c-a)*2,(d-b)*2),Image.LANCZOS); o.paste(j,(a*2,b*2))
    o.save(path)
def build(out,Hinv,to):
    if FS.MASK is not None: FS.MASK.save('/tmp/ni_mask.png')
    P=shape(); skin(P,out+'_fskin.png'); iris(P,out+'_firis.png'); line(P['line']['tex'],out+'_fline.png','#260d13','#84343a',9); line(P['lash']['tex'],out+'_flash.png','#260d13','#9a4040',5); line(P['brow']['tex'],out+'_fbrow.png','','',0,1.6,'#9a5426')
    for k in ('mouth','white','high'): P[k]['tex'].save(out+'_f%s.png'%k)
    B.write(out+'_face.glb',P,['skin','mouth','white','iris','high','line','lash','brow'],Hinv,to)
def quick():
    """体は書き出さず、顔だけを作り直す"""
    import json,struct,char; out='../../../assets/models/nine56'; b=open(out+'.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B_=b[28+n:]; s=j['skins'][0]; i=[j['nodes'][k]['name'] for k in s['joints']].index('Head'); a=j['accessors'][s['inverseBindMatrices']]; v=j['bufferViews'][a['bufferView']]
    H=np.frombuffer(B_,'<f4',16,v.get('byteOffset',0)+64*i).reshape(4,4).T; C=lambda v:np.asarray(v,float)[...,[0,2,1]]*char.SC
    if os.path.exists('/tmp/ni_mask.png'): FS.MASK=Image.open('/tmp/ni_mask.png')
    build(out,H,lambda q:C(np.asarray(q)*char.KH+char.HO))
if __name__=='__main__': quick()
