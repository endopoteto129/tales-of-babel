# 絵として描いた顔（art_src/faces/<id>/n0..n7.png、つるりとした頭の正面図）を、奥行きのある層に分けて 4x2 の表情の絵にする
#   <名前>_faces.png : 肌・鼻・口・白目（A=目の開いている所）
#   <名前>_iris.png  : 瞳（白目の奥に置く。見る向きでずれる）
#   <名前>_lash.png  : まつげ・二重・眉（肌より手前に置く）
#   <名前>_fshade.png: 顔の影の地図。光が正面から横へ何度回ったら影になるか
# 座標：x −160..160、z 260（上）..−60 を N 画素で扱う。模型へ貼る範囲は x −100..100
import os
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFilter
DIR=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','faces'); N=1280; K=N/320
rgb=lambda h:np.array([int(h[j:j+2],16) for j in (1,3,5)],float)
def has(cid): return all(os.path.exists(os.path.join(DIR,cid,'n%d.png'%i)) for i in range(8))
def mask(polys,blur=6,both=True):
    m=Image.new('L',(N,N),0); d=ImageDraw.Draw(m)
    for q in polys:
        for s in ((1,-1) if both else (1,)): d.polygon([(N/2+s*x*K,(260-z)*K) for x,z in q],fill=255)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(blur)),float)/255
def norm(cid,i,skin):   # 肌に近い色だけを基準の肌色へ寄せる。白目や瞳の色は変えない
    a=np.asarray(Image.open(os.path.join(DIR,cid,'n%d.png'%i)).convert('RGB').resize((N,N),Image.LANCZOS),float); b=np.median(a[int(.37*N):int(.43*N),int(.46*N):int(.54*N)].reshape(-1,3),0); to=rgb(skin)
    d=np.abs(a-b).max(-1,keepdims=True); return a*(1+(to/b-1)*np.clip(1-d/90,0,1)),d[...,0]
def fill(col,known):   # わからない画素を、いちばん近いわかる画素の色で埋める
    from scipy.ndimage import distance_transform_edt as edt
    i=edt(~known,return_distances=False,return_indices=True); return col[i[0],i[1]]
def shrink(a,k,cx,cz,r0,r1):   # 目のまわりだけを縮める。r0の内側は一様に縮め、r1で元の大きさへ戻す
    Y,X=np.mgrid[0:N,0:N].astype('float32'); mx,my=X.copy(),Y.copy()
    for s in (1,-1):
        x0,y0=N/2+s*cx*K,(260-cz)*K; dx,dy=(X-x0)/K,(Y-y0)/K; r=np.sqrt(dx*dx+dy*dy); t=np.clip((r-r0*k)/(r1-r0*k),0,1); f=np.where(r<r0*k,1/k,(r0+(r1-r0)*t)/np.maximum(r,1e-3)); on=(r<r1)&(s*(X-N/2)>0); mx[on]=(x0+dx*f*K)[on]; my[on]=(y0+dy*f*K)[on]
    return cv2.remap(a.astype('float32'),mx,my,cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE).astype(float)
def side_top(m,xs,ys,X):   # 列ごとの、見えている瞳の上端。まぶたの線を消さないための目印
    l,r=xs.min()+4,xs.max()-4; t=np.argmax(m,0).astype(float); c=np.clip(X,l,r); return np.maximum(t[c],np.interp(X[0],[l-14,l,r,r+14],[t[l]+8,t[l],t[r],t[r]+8])[None])
def layers(cid,i,F):
    a,_=norm(cid,i,F['skin']); sk=rgb(F['skin'])
    if F.get('eye',1)!=1: a=np.clip(shrink(a,F['eye'],*F['at'],F['r'][0],F['r'][1]),0,255)
    d=np.abs(a-sk).max(-1); ft=np.clip((d-5)/12,0,1); out=lambda m:sk+(a-sk)*(ft*m)[...,None]
    E=mask(F['eyes'],3); face=out(mask(F['rest'],5)); mn,mx=a.min(-1),a.max(-1); sat=mx-mn; cz=F['at'][1]
    hue=cv2.cvtColor(np.clip(a,0,255).astype('uint8'),cv2.COLOR_RGB2HSV)[...,0].astype(int); dh=np.abs((hue-F['hue']+90)%180-90)
    zone=mask([[(F['at'][0]-F['w'],cz-F['h']),(F['at'][0]-F['w'],cz+F['h']),(F['at'][0]+F['w'],cz+F['h']),(F['at'][0]+F['w'],cz-F['h'])]],0)>.5
    ir=zone&(dh<F.get('dh',16))&((sat>F.get('sat',40))|((sat>28)&(sat>.5*mx))); wh=zone&(mn>150)&(sat<F.get('wsat',46)); op=np.zeros((N,N),bool); rim=np.zeros((N,N)); IR=np.zeros((N,N,4)); ker=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(7,7))
    for s in (1,-1):
        side=np.zeros((N,N),bool); side[:,N//2:] = s>0; side[:,:N//2]= s<0; q=(ir&side).astype('uint8'); n,l,st,_=cv2.connectedComponentsWithStats(cv2.morphologyEx(q,cv2.MORPH_CLOSE,ker))
        if n<2 or st[1:,4].max()<900: continue
        j=1+st[1:,4].argmax(); m=(l==j).astype('uint8'); c,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); m=cv2.drawContours(np.zeros((N,N),'uint8'),c,-1,1,-1).astype(bool)   # 瞳孔と光の点の穴を埋める
        ys,xs=np.nonzero(m); wd=np.array([xs[ys==y].max()-xs[ys==y].min() for y in np.unique(ys)]); u=np.unique(ys); y0=np.median(u[wd>=wd.max()-2]); rx=wd.max()/2+1; x0=np.mean([np.percentile(xs,.5),np.percentile(xs,99.5)]); ry=max(ys.max()-y0+1,rx*1.02); y0=ys.max()+1-ry
        w=(wh&side)|m; w=cv2.morphologyEx(w.astype('uint8'),cv2.MORPH_CLOSE,ker); n2,l2=cv2.connectedComponents(w); w=l2==np.bincount(l2[m]).argmax(); op|=w
        Y,X=np.mgrid[0:N,0:N]; e=np.sqrt(((X-x0)/rx)**2+((Y-y0)/ry)**2); al=np.clip((1-e)*rx/1.5+.5,0,1); inn=m&(cv2.erode(m.astype('uint8'),ker)>0); col=fill(a,inn); g=F.get('ring',0); col=col*(1-g*np.clip((e-.8)/.16,0,1))[...,None]; rim=np.maximum(rim,(g>0)*np.clip((1+9/rx-e)*rx/3,0,1)*np.clip((.8-np.abs(Y-y0)/ry)/.1,0,1)*np.clip((Y-side_top(m,xs,ys,X)-5)/4,0,1)); k=al>0; IR[k,:3]=col[k]; IR[...,3]=np.maximum(IR[...,3],al*255); a_ir=k&w; wh=wh&~a_ir
    f3=lambda m,r:cv2.dilate(m.astype('uint8'),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1)))>0
    if op.any():
        core=op&(IR[...,3]<1)&(mn>140)&(sat<60); core=cv2.erode(core.astype('uint8'),np.ones((3,3)))>0; big=f3(op,F.get('grow',9)); wc=np.minimum(cv2.GaussianBlur(fill(a,core),(0,0),3),255)
        soft=cv2.GaussianBlur(big.astype(float),(0,0),1.0)[...,None]; face=face*(1-soft)+wc*soft
    # まつげ・眉：目の開いている所を除いた線。色は肌との混ざりを戻す
    al=np.clip((d-7)/F.get('ink',70),0,1)*np.clip((205-mn)/50,0,1)*E*(1-cv2.GaussianBlur(cv2.erode(op.astype('uint8'),np.ones((3,3))).astype(float),(0,0),.8))*(1-rim); col=np.clip(sk+(a-sk)/np.maximum(np.clip((d-7)/F.get('ink',70),0,1),.15)[...,None],0,255); fat=cv2.GaussianBlur(al,(0,0),4.5); wn=np.clip((.62-fat)/.45,0,1)[...,None]*F.get('wine_k',.75); col=col*(1-wn)+(rgb(F.get('wine','#8a3a34'))*.6+col*.4)*wn   # 細い所と縁ほど赤茶に。真っ黒な線が肌から浮かない
    if op.any():   # 目の縁の赤みと、上まぶたの薄い影
        near=cv2.GaussianBlur(cv2.dilate(op.astype('uint8'),np.ones((9,9))).astype(float),(0,0),5.5*K/4*2)*(1-cv2.GaussianBlur(op.astype(float),(0,0),1.2)); face=face*(1-(F.get('lid_k',.42)*near)[...,None])+rgb(F.get('lid','#ee9080'))*(F.get('lid_k',.42)*near)[...,None]
    LA=np.dstack([col*(al>.02)[...,None]+rgb('#2a1712')*(al<=.02)[...,None],al*255])
    return face,cv2.GaussianBlur(op.astype(float),(0,0),1.0)*255,IR,LA
def paint(face,F):   # 頬と鼻先の赤み、下唇の下と小鼻の影、額のやわらかい明るさ。肌の部分だけに薄く重ねる
    Y,X=np.mgrid[0:N,0:N]; x=np.abs((X-N/2)/K); z=260-Y/K; g=lambda cx,cz,rx,rz:np.exp(-(((x-cx)/rx)**2+((z-cz)/rz)**2)); sk=rgb(F['skin']); isk=np.clip(1-np.abs(face-sk).max(-1)/30,0,1)
    for (cx,cz,rx,rz),c,k in F['soft']: face=face*(1-(k*g(cx,cz,rx,rz)*isk)[...,None])+rgb(c)*(k*g(cx,cz,rx,rz)*isk)[...,None]
    return face
def sheet(path,F):
    import faceshade as FS
    A=lambda ch:Image.new('RGBA',(3200,2560)); o=[A(0),A(0),A(0)]; crop=lambda a:Image.fromarray(np.clip(a,0,255).astype('uint8')).crop((N//2-400,0,N//2+400,N))
    for i in range(8):
        f,op,ir,la=layers(F['id'],i,F); f=paint(f,F); xy=((i%4)*800,(i//4)*1280)
        for im,c,al in ((o[0],f,op),(o[1],ir[...,:3],ir[...,3]),(o[2],la[...,:3],la[...,3])):
            c=FS.on(crop(c)); c.putalpha(crop(al)); im.paste(c,xy)
    b=path[:-len('_faces.png')]
    for im,n in zip(o,('_faces','_iris','_lash')): im.save(b+n+'.png')
def shade_map(p,path,nose=1.0):
    """頭の形から、光が正面(0度)から横・後ろ(180度)へ回るとき、どこで影に入るかを画素ごとに求める。目のくぼみは無視し、鼻の落とす影は残す"""
    from core import normals
    from scipy.interpolate import griddata
    from scipy.ndimage import gaussian_filter as gf
    k=(p.uv[:,0]>.015)&(p.uv[:,0]<.985); u=p.uv[k]; v=np.c_[u[:,0]*200-100,p.v[k,1],u[:,1]*320-60]; v[:,1]/=np.ptp(p.v[k,0])/np.ptp(v[:,0]); w,h=200,320   # 貼り付けの座標から、頭の単位へ戻す
    gx,gz=np.meshgrid((np.arange(w)+.5)-100,260-(np.arange(h)+.5)); y=griddata(v[:,[0,2]],v[:,1],(gx,gz),method='linear'); y=np.where(np.isnan(y),griddata(v[:,[0,2]],v[:,1],(gx,gz),method='nearest'),y); y=(y+y[:,::-1])/2
    ys=gf(y,(7,6)); det=gf(y,1.0)-ys; nz=np.exp(-(gx/13)**2)*np.clip((gz-44)/6,0,1)*np.clip((112-gz)/12,0,1); Y=ys+det*nz*nose
    dy,dx=np.gradient(Y); n=np.dstack([-dx,np.ones_like(Y),dy*(.3+.7*nz)]); n/=np.linalg.norm(n,axis=2,keepdims=True); A=np.radians(np.arange(0,181,3)); T=np.full((h,w),181.); xi,zi=np.meshgrid(np.arange(w),np.arange(h))
    for a in A[::-1]:
        L=np.array([np.sin(a),np.cos(a),.35]); L/=np.linalg.norm(L); dark=n@L<-.2
        for t in range(2,46,2):   # 高さの地図の上を光の来る方へたどり、鼻に当たれば影
            X=np.clip(xi+L[0]*t,0,w-1).astype(int); Z=np.clip(zi-L[2]*t,0,h-1).astype(int); dark|=(Y[Z,X]>Y+L[1]*t+1.2)&(np.abs(X-100)<14)&(np.abs(xi-100)<46)
        T[dark]=np.degrees(a)
    lo=gf(T,(16,6)); mono=np.maximum.accumulate(lo,1); T2=.5*mono+.5*np.minimum.accumulate(lo[:,::-1],1)[:,::-1]   # 光の来る側から反対の頬まで、影が途中で途切れない順番にそろえる
    nb=np.exp(-(gx/20)**4)*np.clip((gz-34)/12,0,1)*np.clip((118-gz)/12,0,1); T=gf(T,2.5)*nb+gf(T2,(12,8))*(1-nb); Image.fromarray(np.clip(T/180*255,0,255).astype('uint8')).resize((400,640),Image.BICUBIC).save(path)
