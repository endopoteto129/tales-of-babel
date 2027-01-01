# 部品に骨の重みを付け、1枚のアトラスと1つのメッシュにまとめて glb を書き出す
# 使い方: python3 rig.py 出力.glb [人物のフォルダ]  （人物ごとの設定はそのフォルダの char.py。省略時はレン）
#    （profile.json = Godot の SkeletonProfileHumanoid の基準姿勢）
# 形はAポーズのまま。骨の休止姿勢だけTポーズにして、逆バインド行列でつなぐ
import sys,os,json,struct,io; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=([os.path.abspath(sys.argv[2])] if len(sys.argv)>2 else [])+[HERE]
import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation as Ro
import render as R, char, types
from core import normals, tri
SC=char.SC; HAND=char.HAND; Z=char.Z
C=lambda v: np.asarray(v,float)[...,[0,2,1]]*SC          # (左,前,上) -> glTF (X=左, Y=上, Z=前)
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
U=lambda a:a/np.linalg.norm(a)
# ---------- 形
R.reset(); P=char.parts()
# ---------- 骨（形の中での関節位置）
J=char.joints()
for m,s in ((1,'Left'),(-1,'Right')):
    h=HAND[m]; J[s+'Hand']=h['Wr']
    for n,f in zip(('Index','Middle','Ring','Little'),h['fing']):
        for k,q in enumerate(('Proximal','Intermediate','Distal')): J[s+n+q]=f[k]
        J['_'+s+n]=f[3]
    for k,q in enumerate(('Metacarpal','Proximal','Distal')): J[s+'Thumb'+q]=h['thumb'][k]
    J['_'+s+'Thumb']=h['thumb'][3]
prof=json.load(open(HERE+'/profile.json')); names=list(prof)
B=[]; par={}
for n in names:
    if n in J:
        q=prof[n]['parent'] or None; par[n]=q if q in J else None; B.append(n)
_o=[]
while len(_o)<len(B): _o+=[n for n in B if n not in _o and (par[n] is None or par[n] in _o)]
B=_o
CH=char.chains(P)
for n,p,js in CH:
    for k,j in enumerate(js): b='%s_%d'%(n,k); J[b]=j; par[b]=p if k==0 else '%s_%d'%(n,k-1); B.append(b)
bi={n:i for i,n in enumerate(B)}
# ---------- 休止姿勢（T）と形の姿勢（A）
Q={}; M={}; pr={}
kids={'UpperArm':'LowerArm','LowerArm':'Hand','UpperLeg':'LowerLeg','LowerLeg':'Foot','Proximal':'Intermediate','Intermediate':'Distal'}
def rot(a,b): a,b=U(a),U(b); v=np.cross(a,b); return Ro.from_rotvec(v/max(np.linalg.norm(v),1e-9)*np.arctan2(np.linalg.norm(v),a@b))
def nxt(n):
    if 'Thumb' in n: s=n[:n.index('Thumb')]; return {'Metacarpal':s+'ThumbProximal','Proximal':s+'ThumbDistal','Distal':'_'+s+'Thumb'}[n[n.index('Thumb')+5:]]
    if n.endswith('Distal'): return '_'+n[:-6]
    for k,v in kids.items():
        if n.endswith(k): return n[:-len(k)]+v
for n in B:
    q=Ro.from_quat(prof[n]['q']) if n in prof else Ro.identity(); p=par[n]; Q[n]=(Q[p]*q) if p else q; m0=M[p] if p else Ro.identity()
    if n.endswith('Hand'):
        s=1 if n[0]=='L' else -1; h=HAND[s]; f=lambda d,k:np.stack([d,k,np.cross(d,k)],1)
        d=U(C(h['e'])); a=C(h['a']); a=U(a-d*(a@d)); M[n]=Ro.from_matrix(f(d,a)@f(np.array([s,0,0.]),np.array([0,1.,0])).T)
    elif n.endswith('Foot') or n.endswith('Toes'): M[n]=Ro.identity()
    elif nxt(n): d=m0.apply(Q[n].apply([0,1,0])); M[n]=rot(d,C(J[nxt(n)])-C(J[n]))*m0
    elif n=='Head': M[n]=Ro.from_euler('x',9,degrees=True)   # モーション集はうつむき気味なので、顔を9度起こす
    else: M[n]=m0 if ('Skirt' in n or 'Cape' in n or 'Sleeve' in n) else Ro.identity()
    pr[n]=C(J[n]) if not p else pr[p]+M[p].inv().apply(C(J[n])-C(J[p]))
dy=C(J['LeftFoot'])[1]-pr['LeftFoot'][1]     # 脚がまっすぐになる分だけ腰を上げ、足裏を地面に合わせる
for n in B:
    if n!='Root': pr[n]=pr[n]+[0,dy,0]
print('hips',pr['Hips'],'hand',pr['LeftHand'],'bones',len(B))
# ---------- 重み
def spineW(z,W):
    ks=[('Hips',-99),('Spine',Z['spine'][0]),('Chest',Z['spine'][1]),('UpperChest',Z['spine'][2])]
    for i,(n,a) in enumerate(ks):
        lo=ss(a-20,a+20,z) if i else 1.0; hi=ss(ks[i+1][1]-20,ks[i+1][1]+20,z) if i<3 else 0.0; W[:,bi[n]]+=lo*(1-hi)
def poly(V,js):   # 折れ線までの距離と、線に沿った位置（関節番号）
    js=np.array(js); bd=np.full(len(V),1e9); bt=np.zeros(len(V))
    for i in range(len(js)-1):
        d=js[i+1]-js[i]; t=np.clip((V-js[i])@d/(d@d),0,1); r=np.linalg.norm(V-js[i]-t[:,None]*d,axis=1); k=r<bd; bd[k]=r[k]; bt[k]=i+t[k]
    return bd,bt
def lockDT(path,tw,sel,pw=3):
    """髪の房ひと束ぶんの、骨の列ごとの割合と位置。割合は房の中で一定、位置は根元から毛先へなめらかに増やし、房の途中で骨が切り替わる段差を防ぐ"""
    from scipy.ndimage import gaussian_filter1d as gs
    n=len(path); D=[];T=[]
    for _,_,js in sel: d,t=poly(path,js); D.append(1/(d.mean()+4)**pw); T.append(np.interp(tw*(n-1),np.arange(n),gs(np.maximum.accumulate(t),n*.07,mode='nearest')))
    D=np.array(D)/sum(D); return D[:,None]*np.ones(len(tw)),T
def chainW(V,sel,W,pw=3,DT=None):
    D=[];T=[]
    for n,_,js in sel: d,t=poly(V,js); D.append(d);T.append(t)
    if DT: D,T=DT
    else: D=1/(np.array(D)+4)**pw; top=np.sort(D,0)[-min(2,len(D))]; D=np.where(D>=top,D-top*0.0,0); D/=D.sum(0)
    for (n,p,js),d,t in zip(sel,D,T):
        for k in range(len(js)-1):      # 骨kは関節k→k+1の布を動かす。関節の前後でなめらかに混ぜる
            lo=ss(k-0.35,k+0.35,t) if k else ss(0,0.3,t); hi=ss(k+0.65,k+1.35,t) if k<len(js)-2 else 0
            W[:,bi['%s_%d'%(n,k)]]+=d*lo*(1-hi)
        W[:,bi['Hips' if n[:5]=='Skirt' else p]]+=d*(1-ss(0,0.3,t))   # 前の裾は太ももに乗って動くが、腰の縫い目は腰に留める
def shoulderW(V,W,s,a):   # a=腕へついていく割合
    a=np.clip(a,0,1); X=np.zeros_like(W); spineW(V[:,2],X); W+=X*(1-a)[:,None]; W[:,bi[s+'UpperArm']]+=a
TL=types.SimpleNamespace(ss=ss,spineW=spineW,chainW=chainW,lockDT=lockDT,shoulderW=shoulderW,CH=CH,bi=bi)
def weights(p):
    V=p.v; W=np.zeros((len(V),len(B))); g=p.grp; x,y,z=V.T; L=lambda n,w:W.__setitem__((slice(None),bi[n]),W[:,bi[n]]+w)
    if char.weight(p,W,L,TL): pass
    elif g=='head':
        if p.name=='head': a=ss(Z['head'][0],Z['head'][1],z+Z['head'][2]*y); L('Head',a); L('Neck',1-a)
        else: L('Head',1)
    elif g=='torso': spineW(z,W)
    elif g=='collar':
        a=0.35*ss(*Z['collar'],z) if p.name.startswith('stand') else 0*z; X=np.zeros_like(W); spineW(z,X); W+=X*(1-a)[:,None]; L('Neck',a)
    elif g.startswith('leg') or g.startswith('boot'):
        s='Left' if g.endswith('t1') or g.endswith('g1') and not g.endswith('-1') else 'Right'; a=ss(*Z['knee'],z); h=ss(*Z['hip'],z); f=ss(*Z['ankle'],z); t=ss(*Z['toe'][:2],y)*(1-ss(*Z['toe'][2:],z))
        L('Hips',h); L(s+'UpperLeg',a*(1-h)); L(s+'LowerLeg',(1-a)*f); L(s+'Foot',(1-a)*(1-f)*(1-t)); L(s+'Toes',(1-a)*(1-f)*t)
    elif g.startswith('arm'):
        m=-1 if '-1' in g else 1; s='Left' if m>0 else 'Right'; h=HAND[m]; Sh,E=np.array(J[s+'UpperArm'],float),np.array(J[s+'LowerArm'],float); d=E-Sh; ln=np.linalg.norm(d); d/=ln; e=h['e']
        n=p.name
        if n.startswith('cap'):
            t=(V-Sh)@d; a=ss(-22,30,t); L(s+'UpperArm',a); L(s+'Shoulder',(1-a)*0.5); L('UpperChest',(1-a)*0.5)
        elif n.startswith('sleeve') or n.startswith('cuff') or n.startswith('fore'):
            if n.startswith('sleeve'): a=ss(-16,16,(V-E)@U(d+e))
            else: a=np.ones(len(V))
            w=0.7*ss(-25,0,(V-h['Wr'])@e); c=ss(-22,20,(V-Sh)@d)
            L(s+'UpperArm',(1-a)*c); L(s+'Shoulder',(1-a)*(1-c)); L(s+'LowerArm',a*(1-w)); L(s+'Hand',a*w)
        else:
            l=(V-h['Wr'])@e; a=ss(-14,4,l)
            if n.startswith('hand') or n.startswith('glove'):
                Fs=[(s+k,('Proximal','Intermediate','Distal'),f) for k,f in zip(('Index','Middle','Ring','Little'),h['fing'])]+[(s+'Thumb',('Metacarpal','Proximal','Distal'),h['thumb'])]
                D=np.array([poly(V,f)[0] for _,_,f in Fs]); T=np.array([poly(V,f)[1] for _,_,f in Fs]); b0=np.argmin(D,0); w=np.zeros(len(V))
                for i,(k,qs,f) in enumerate(Fs):
                    sel=(b0==i)&(D[i]<14); t=T[i]
                    base=ss(-0.0,0.35,t) if i<4 else ss(0.0,0.7,t)*(D[i]<10)
                    for j,q in enumerate(qs):
                        lo=base if j==0 else ss(j-0.22,j+0.22,t); hi=ss(j+0.78,j+1.22,t) if j<2 else 0; v=np.where(sel,lo*(1-hi),0); W[:,bi[k+q]]+=v; w+=v
                L(s+'Hand',np.clip(1-w,0,1)*a); L(s+'LowerArm',np.clip(1-w,0,1)*(1-a))
            elif n=='stud': L(s+'Hand',1)
            else: L(s+'LowerArm',1-a.mean()); L(s+'Hand',a.mean())
    o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); assert (w.sum(1)>1e-3).all(),(p.name,g); return o,w/w.sum(1,keepdims=True)
# ---------- 材質 -> アトラス
hx=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)])/255.; lin=lambda c:np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
S=char.specs(True)
used=sorted({p.mat for p in P}); SZ=char.SZ
A=4096; at=Image.new('RGB',(A,A),'#2c2a45'); im=[(n,Image.open(S[n]['tex']).convert('RGB')) for n in used if 'tex' in S[n]]
im=[(n,i.resize(SZ.get(n,(min(i.width,500),min(i.height,500))),Image.LANCZOS)) for n,i in im]+[(n,Image.new('RGB',(16,16),S[n]['base'])) for n in used if 'tex' not in S[n]]
im.sort(key=lambda q:-max(q[1].size)); pos={}; g=8; free=[(0,0,A,A)]   # 空いた四角の一覧へ、いちばんぴったり収まる所から詰める
for n,i in im:
    w,h=i.width+2*g,i.height+2*g; fit=[(min(r[2]-w,r[3]-h),r) for r in free if r[2]>=w and r[3]>=h]; assert fit,('アトラスに入りきらない',n)
    X,Y=min(fit)[1][:2]; e=Image.fromarray(np.pad(np.array(i),((g,g),(g,g),(0,0)),'edge')); at.paste(e,(X,Y)); pos[n]=(X+g,Y+g,i.width,i.height); cut=[]
    for a,b,c,d in free:
        if X>=a+c or X+w<=a or Y>=b+d or Y+h<=b: cut.append((a,b,c,d)); continue
        cut+=[r for r in ((a,b,X-a,d),(X+w,b,a+c-X-w,d),(a,b,c,Y-b),(a,Y+h,c,b+d-Y-h)) if r[2]>2*g and r[3]>2*g]
    cut=list(set(cut)); free=[r for r in cut if not any(q!=r and q[0]<=r[0] and q[1]<=r[1] and q[0]+q[2]>=r[0]+r[2] and q[1]+q[3]>=r[1]+r[3] for q in cut)]
# ---------- 1つのメッシュへ
KIND={**dict.fromkeys(('gold','goldlit','gold_flat','metlit','plate1','plate-1','hplate'),.25),'face':2.0,'skin':1.0,'neckd':1.0,'hair':0.5,'hairdark':0.5,'napeg':0.5,'hairline':0.5,'hairsh':0.69,'hairgold':0.69,'hairb':0.69}   # 0.69=明るさは服と同じまま、線と影だけ髪の扱い
KIND.update(getattr(char,'KINDS',{}))   # 髪の明るさをキャラごとに変えるとき（shaderのhair_gainに掛かる）
def face_rec(v):   # 同じ高さの正面（鼻の脇）より、どれだけ奥へ引っ込んでいるか。目尻より外では0へ戻す
    x=np.abs(v[:,0]); W=np.interp(v[:,2],*(lambda z:(z,[x[(np.abs(v[:,2]-k)<4)].max(initial=1.) for k in z]))(np.linspace(v[:,2].min(),v[:,2].max(),40)))
    k=(x>12)&(x<24)&(v[:,1]>30); o=np.argsort(v[k,2]); z0=v[k,2][o]; y0=v[k,1][o]; b=np.arange(z0.min(),z0.max(),4); ref=np.interp(v[:,2],b,[y0[np.abs(z0-q)<8].max(initial=y0.min()) for q in b])
    return np.clip(ref-v[:,1],0,60)*np.clip((W+1-x)/10,0,1)*(v[:,1]>0)
def lash_rec(q):   # まつげは、すぐ下の顔の面と同じ量だけ動かす
    from scipy.interpolate import griddata
    f=next(p for p in P if p.mat=='face'); k=f.v[:,1]>f.v[:,1].mean(); a=f.v[k][:,[0,2]]; b=face_rec(f.v)[k]; o=griddata(a,b,q.v[:,[0,2]]); return np.where(np.isnan(o),griddata(a,b,q.v[:,[0,2]],method='nearest'),o)
HAIR=[m for m in set(p.mat for p in P) if .3<KIND.get(m,0.)<.7]; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); import hairao; AO=hairao.bake(P,HAIR) if hasattr(char,'base') else {}   # 髪の重なりの暗がり。UV2.x に 2+暗さ として入れる
CAO=hairao.bake(P,[m for m in set(p.mat for p in P) if m not in HAIR+['face','lash']],1.5,24.) if hasattr(char,'base') else {}   # 服と肌：奥まった所ほど早く影に入る（影の境目をずらす）
VV=[];NN=[];T0=[];T1=[];CO=[];JJ=[];WW=[];FF=[];o=0
for ip,p in enumerate(P):
    n=p.n if p.n is not None else normals(p.v,p.f); x,y,w,hh=pos[p.mat]; uv=p.uv if (p.uv is not None and 'tex' in S[p.mat]) else np.full((len(p.v),2),0.5); uv=np.clip(uv,0,1)
    s=S[p.mat]; sh=lin(hx(s['mul'])) if 'tex' in s else np.clip(lin(hx(s['shade']))/np.maximum(lin(hx(s['base'])),1e-4),0,1)
    j,wt=weights(p); 
    if hasattr(p,'lash'): T=np.stack([p.lash[1],p.lash[2]],1)   # まつげ：目の中心からの高さと、赤茶の混ざり
    elif p.mat=='face': T=np.stack([uv[:,0],1-uv[:,1]],1)   # 顔だけは表情シート(4x2)を専用のUVで貼る
    else: T=np.stack([(x+uv[:,0]*w)/A,(y+(1-uv[:,1])*hh)/A],1)
    VV.append(C(p.v)); NN.append(np.nan_to_num(C(n)/SC)); T0.append(T); T1.append(np.c_[lash_rec(p)*SC,np.full(len(p.v),2.7)] if hasattr(p,'lash') else np.c_[face_rec(p.v)*SC,np.full(len(p.v),2.0)+.4*getattr(p,'under',0.)] if p.mat=='face' else np.tile([p.th if p.mat=='skin' and getattr(p,'th',None) else s.get('th',0.02),0.1 if p.name.startswith(char.THIN) else KIND.get(p.mat,0.0)],(len(p.v),1)))
    if p.mat=='napeg' and ip in AO: AO[ip]=np.clip(AO[ip]*.45,0,.4)   # えり足は上の髪の陰に入って一色につぶれるので、暗さを抑えて毛筋を残す
    if ip in AO: T1[-1][:,0]=2+np.clip(AO[ip],0,.98)
    elif ip in CAO and not hasattr(p,'lash'): T1[-1][:,0]=np.minimum(T1[-1][:,0]+np.clip(CAO[ip]-.30,0,.1 if p.name.startswith(('hand','finger')) else .6)*1.5,1.2)   # 指先は、開いた時に暗いまま残らないよう浅くする
   
    ol=p.ol*getattr(p,'olw',np.ones(len(p.v))); ol=np.maximum(ol,.05) if ol.max()>.05 else ol; CO.append(np.tile([p.lash[0]/10,0,0,0],(len(p.v),1)) if hasattr(p,'lash') else np.c_[np.tile(sh,(len(p.v),1)),np.clip(ol/2,0,1)]); JJ.append(j); WW.append(wt); FF.append(tri(p.f)[:,::-1]+o); o+=len(p.v)
VV,NN,T0,T1,CO,JJ,WW,FF=[np.concatenate(q) for q in (VV,NN,T0,T1,CO,JJ,WW,FF)]
NN/=np.maximum(np.linalg.norm(NN,axis=1,keepdims=True),1e-9); NN[np.linalg.norm(NN,axis=1)<.5]=[0,1,0]
ar=np.linalg.norm(np.cross(VV[FF[:,1]]-VV[FF[:,0]],VV[FF[:,2]]-VV[FF[:,0]]),axis=1); FF=FF[ar>1e-12]; print('verts',len(VV),'tris',len(FF))
# ---------- glb
buf=bytearray(); views=[]; acc=[]
def put(a,ct,ty,target=None,mm=False):
    while len(buf)%4: buf.append(0)
    views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,**({'target':target} if target else {})}); buf.extend(a.tobytes())
    acc.append({'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':ty,**({'min':a.min(0).tolist(),'max':a.max(0).tolist()} if mm else {})}); return len(acc)-1
f4=lambda a:a.astype('<f4')
at_={'POSITION':put(f4(VV),5126,'VEC3',34962,True),'NORMAL':put(f4(NN),5126,'VEC3',34962),'TEXCOORD_0':put(f4(T0),5126,'VEC2',34962),'TEXCOORD_1':put(f4(T1),5126,'VEC2',34962),'COLOR_0':put(f4(CO),5126,'VEC4',34962),'JOINTS_0':put(JJ.astype('<u2'),5123,'VEC4',34962),'WEIGHTS_0':put(f4(WW),5126,'VEC4',34962)}
ix=put(FF.astype('<u4').reshape(-1),5125,'SCALAR',34963)
ib=[]
for n in B:
    m=np.eye(4); m[:3,:3]=(M[n]*Q[n]).as_matrix(); m[:3,3]=C(J[n]); ib.append(np.linalg.inv(m).T.reshape(-1))
ibm=put(f4(np.array(ib)),5126,'MAT4')
nodes=[]
for n in B:
    p=par[n]; q=(Q[p].inv()*Q[n]) if p else Q[n]; t=Q[p].inv().apply(pr[n]-pr[p]) if p else pr[n]
    nodes.append({'name':n,'rotation':q.as_quat().tolist(),'translation':t.tolist(),**({'children':[bi[c] for c in B if par[c]==n]} if any(par[c]==n for c in B) else {})})
nodes.append({'name':'Body','mesh':0,'skin':0}); out=sys.argv[1]
G={'asset':{'version':'2.0','generator':'ToBa ren56/rig.py'},'scene':0,'scenes':[{'nodes':[bi['Root'],len(B)]}],'nodes':nodes,'meshes':[{'name':'Body','primitives':[{'attributes':at_,'indices':ix,'material':0}]}],
 'materials':[{'name':char.NAME,'pbrMetallicRoughness':{'metallicFactor':0}}],'skins':[{'joints':list(range(len(B))),'inverseBindMatrices':ibm,'skeleton':bi['Root']}],'buffers':[{'byteLength':0}],'bufferViews':views,'accessors':acc}
while len(buf)%4: buf.append(0)
G['buffers'][0]['byteLength']=len(buf); js=json.dumps(G).encode(); js+=b' '*(-len(js)%4)
open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf))
at.save(os.path.splitext(out)[0]+'_atlas.png'); char.sheet(os.path.splitext(out)[0]+'_faces.png')
if any(p.mat=='face' for p in P) and (os.path.exists(os.path.splitext(out)[0]+'_iris.png') or os.path.exists(os.path.splitext(out)[0]+'_eyei.png')): import drawnface; drawnface.shade_map(next(p for p in P if p.mat=='face'),os.path.splitext(out)[0]+'_fshade.png')   # 層に分けた顔だけ、影の地図も作る
if hasattr(char,'base'): char.base(os.path.splitext(out)[0],np.array(ib[bi['Head']]).reshape(4,4).T,C)   # 土台の顔を使う人物は、顔だけ別のメッシュに書き出す
print('ok',out,os.path.getsize(out)//1024,'KB')
