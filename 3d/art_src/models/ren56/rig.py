# 部品に骨の重みを付け、1枚のアトラスと1つのメッシュにまとめて glb を書き出す
# 使い方: python3 rig.py 出力.glb    （profile.json = Godot の SkeletonProfileHumanoid の基準姿勢）
# 形はAポーズのまま。骨の休止姿勢だけTポーズにして、逆バインド行列でつなぐ
import sys,os,json,struct,io; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation as Ro
import render as R, head as H, hair, facetex, body
from core import normals, tri
SC=0.00184
C=lambda v: np.asarray(v,float)[...,[0,2,1]]*SC          # (左,前,上) -> glTF (X=左, Y=上, Z=前)
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
U=lambda a:a/np.linalg.norm(a)
# ---------- 形
R.reset(); facetex.draw('/tmp/face.png'); hair.tex('/tmp/hair.png')
hp=[H.head()]+H.ears()+hair.build()
for p in hp: p.v=p.v/2.23+np.array([0,0,812.]); p.ol*=0.72; p.grp='head'
P=hp+body.build()
def edge(z): return np.interp(z,[600,642,700,740,765,785],[0.36,0.44,0.52,0.52,0.50,0.62])
for p in P:
    if p.name=='shirt':   # コートの下に隠れるシャツは消す（動いたときの突き抜け防止）
        th=np.abs(np.arctan2(p.v[:,0],p.v[:,1]+3)); hid=(th>edge(p.v[:,2])+0.16)&(p.v[:,2]>606)&(p.v[:,2]<772); p.f=[q for q in p.f if not hid[list(q)].all()]
    if p.name.endswith('_in') or (p.name=='brooch_b' and p.v[:,1].mean()<0): p.ol=0.0
# ---------- 骨（形の中での関節位置）
J={'Root':(0,0,0),'Hips':(0,-3,600),'Spine':(0,-3,635),'Chest':(0,-4,675),'UpperChest':(0,-5,715),'Neck':(0,-8,785),'Head':(0,-10,818)}
for m,s in ((1,'Left'),(-1,'Right')):
    J[s+'Shoulder']=(m*18,-6,757); J[s+'UpperArm']=(m*76,-6,752); J[s+'LowerArm']=(m*131,-10,618); h=body.HAND[m]; J[s+'Hand']=h['Wr']
    for n,f in zip(('Index','Middle','Ring','Little'),h['fing']):
        for k,q in enumerate(('Proximal','Intermediate','Distal')): J[s+n+q]=f[k]
        J['_'+s+n]=f[3]
    for k,q in enumerate(('Metacarpal','Proximal','Distal')): J[s+'Thumb'+q]=h['thumb'][k]
    J['_'+s+'Thumb']=h['thumb'][3]
    J[s+'UpperLeg']=(m*29,-3,585); J[s+'LowerLeg']=(m*52,3,325); J[s+'Foot']=(m*67,0,72); J[s+'Toes']=(m*75,50,20)
prof=json.load(open(HERE+'/profile.json')); names=list(prof)
B=[]; par={}
for n in names:
    if n in J:
        q=prof[n]['parent'] or None; par[n]=q if q in J else None; B.append(n)
_o=[]
while len(_o)<len(B): _o+=[n for n in B if n not in _o and (par[n] is None or par[n] in _o)]
B=_o
# 揺れる布の鎖：名前, 親, 関節の列
sk=lambda th,z,m:(lambda x,y:(m*x,y,z))(*body.skirt(th,(616-z)/370,0))
CH=[]
for m,s in ((1,'L'),(-1,'R')):
    for i,th in enumerate((0.45,1.25,2.1,2.95)): CH.append(('Skirt%s%d'%(s,i),('Left' if m>0 else 'Right')+'UpperLeg' if i<2 else 'Hips',[sk(th,z,m) for z in (606,520,430,340,248)]))
cp={p.name:p for p in P}
for nm,part,us,vs in (('CapeB','cape_b',(0.08,0.5,0.92),(0.03,0.22,0.42,0.62,0.81,1)),('CapeF','cape_f',(0.08,0.5,0.92),(0.03,0.25,0.5,0.75,1))):
    g=cp[part].grid
    for i,u in enumerate(us): CH.append(('%s%d'%(nm,i),'UpperChest',[g[round(v*(g.shape[0]-1)),round(u*(g.shape[1]-1))] for v in vs]))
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
        s=1 if n[0]=='L' else -1; h=body.HAND[s]; f=lambda d,k:np.stack([d,k,np.cross(d,k)],1)
        d=U(C(h['e'])); a=C(h['a']); a=U(a-d*(a@d)); M[n]=Ro.from_matrix(f(d,a)@f(np.array([s,0,0.]),np.array([0,1.,0])).T)
    elif n.endswith('Foot') or n.endswith('Toes'): M[n]=Ro.identity()
    elif nxt(n): d=m0.apply(Q[n].apply([0,1,0])); M[n]=rot(d,C(J[nxt(n)])-C(J[n]))*m0
    elif n=='Head': M[n]=Ro.from_euler('x',9,degrees=True)   # モーション集はうつむき気味なので、顔を9度起こす
    else: M[n]=m0 if ('Skirt' in n or 'Cape' in n) else Ro.identity()
    pr[n]=C(J[n]) if not p else pr[p]+M[p].inv().apply(C(J[n])-C(J[p]))
dy=C(J['LeftFoot'])[1]-pr['LeftFoot'][1]     # 脚がまっすぐになる分だけ腰を上げ、足裏を地面に合わせる
for n in B:
    if n!='Root': pr[n]=pr[n]+[0,dy,0]
print('hips',pr['Hips'],'hand',pr['LeftHand'],'bones',len(B))
# ---------- 重み
def spineW(z,W):
    ks=[('Hips',-99),('Spine',638),('Chest',678),('UpperChest',716)]
    for i,(n,a) in enumerate(ks):
        lo=ss(a-20,a+20,z) if i else 1.0; hi=ss(ks[i+1][1]-20,ks[i+1][1]+20,z) if i<3 else 0.0; W[:,bi[n]]+=lo*(1-hi)
def poly(V,js):   # 折れ線までの距離と、線に沿った位置（関節番号）
    js=np.array(js); bd=np.full(len(V),1e9); bt=np.zeros(len(V))
    for i in range(len(js)-1):
        d=js[i+1]-js[i]; t=np.clip((V-js[i])@d/(d@d),0,1); r=np.linalg.norm(V-js[i]-t[:,None]*d,axis=1); k=r<bd; bd[k]=r[k]; bt[k]=i+t[k]
    return bd,bt
def chainW(V,sel,W,pw=3):
    D=[];T=[]
    for n,_,js in sel: d,t=poly(V,js); D.append(d);T.append(t)
    D=1/(np.array(D)+4)**pw; top=np.sort(D,0)[-2]; D=np.where(D>=top,D-top*0.0,0); D/=D.sum(0)
    for (n,p,js),d,t in zip(sel,D,T):
        for k in range(len(js)-1):      # 骨kは関節k→k+1の布を動かす。関節の前後でなめらかに混ぜる
            lo=ss(k-0.35,k+0.35,t) if k else ss(0,0.3,t); hi=ss(k+0.65,k+1.35,t) if k<len(js)-2 else 0
            W[:,bi['%s_%d'%(n,k)]]+=d*lo*(1-hi)
        W[:,bi['Hips' if n[:5]=='Skirt' else p]]+=d*(1-ss(0,0.3,t))   # 前の裾は太ももに乗って動くが、腰の縫い目は腰に留める
def shoulderW(V,W,s,a):   # a=腕へついていく割合
    a=np.clip(a,0,1); X=np.zeros_like(W); spineW(V[:,2],X); W+=X*(1-a)[:,None]; W[:,bi[s+'UpperArm']]+=a
def weights(p):
    V=p.v; W=np.zeros((len(V),len(B))); g=p.grp; x,y,z=V.T; L=lambda n,w:W.__setitem__((slice(None),bi[n]),W[:,bi[n]]+w)
    if g=='head':
        if p.name=='head': a=ss(792,812,z+0.3*y); L('Head',a); L('Neck',1-a)
        else: L('Head',1)
    elif g=='torso': spineW(z,W)
    elif g=='coat' and p.name.startswith('coat_up'):
        for m,s in ((1,'Left'),(-1,'Right')):
            k=(x*m>=0); T=np.zeros_like(W); shoulderW(V,T,s,0.55*ss(58,92,x*m)*ss(685,735,z)); W[k]=T[k]
    elif g=='coat':
        sel=[c for c in CH if c[0].startswith('Skirt')]
        if p.name.startswith('coat_skirt'): sel=[c for c in sel if c[0][5]==('L' if x.mean()>0 else 'R')]
        chainW(V,sel,W)
    elif g=='collar':
        a=0.35*ss(785,812,z) if p.name.startswith('stand') else 0*z; X=np.zeros_like(W); spineW(z,X); W+=X*(1-a)[:,None]; L('Neck',a)
    elif g=='belts':
        if x.mean()>15 and 395<z.mean()<500: L('LeftUpperLeg',1)
        elif p.name.startswith('sash') or z.mean()<602: chainW(V,[c for c in CH if c[0].startswith('Skirt')],W)
        else: L('Hips',1)
    elif g=='cape':
        if p.name.startswith('cape_b'): chainW(V,[c for c in CH if c[0].startswith('CapeB')],W)
        elif p.name.startswith('cape_f'): chainW(V,[c for c in CH if c[0].startswith('CapeF')],W)
        elif p.name.startswith('brooch'): L('UpperChest',1)
        else: shoulderW(V,W,'Left',0.7*ss(62,125,x))
    elif g=='chains': shoulderW(V,W,'Left',0.7*ss(62,125,x)) if x.mean()>30 else spineW(z,W)
    elif g.startswith('leg') or g.startswith('boot'):
        s='Left' if g.endswith('t1') or g.endswith('g1') and not g.endswith('-1') else 'Right'; a=ss(290,360,z); h=ss(575,605,z); f=ss(62,92,z); t=ss(36,64,y)*(1-ss(40,70,z))
        L('Hips',h); L(s+'UpperLeg',a*(1-h)); L(s+'LowerLeg',(1-a)*f); L(s+'Foot',(1-a)*(1-f)*(1-t)); L(s+'Toes',(1-a)*(1-f)*t)
    elif g.startswith('arm'):
        m=-1 if '-1' in g else 1; s='Left' if m>0 else 'Right'; h=body.HAND[m]; Sh,E=np.array(J[s+'UpperArm'],float),np.array(J[s+'LowerArm'],float); d=E-Sh; ln=np.linalg.norm(d); d/=ln; e=h['e']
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
class Cap:   # body.mats の定義をそのまま読み取る
    def toon(s,n,spec,l): return spec
S=body.mats(Cap(),None); S['face']={'tex':'/tmp/face.png','mul':'#dea493','th':-0.05}; S['hair']={'tex':'/tmp/hair.png','mul':'#a9a0c0','th':0.12}
S['hairgold']={'base':'#f0b24c','shade':'#b8752c','th':0.12}; S['hairdark']={'base':'#1d1926','shade':'#1d1926'}; S['hairline']={'base':'#17121f','shade':'#130e1a'}
used=sorted({p.mat for p in P}); SZ={'skirt':(1536,1536),'coatup':(2048,1024),'capef':(1000,1700),'capeb':(1000,1700),'capef2':(500,1000),'capes':(1000,500),'collar':(1000,250),'collarin':(1000,250),'face':(1024,1024),'hair':(1024,512)}
A=4096; at=Image.new('RGB',(A,A),'#2c2a45'); im=[(n,Image.open(S[n]['tex']).convert('RGB')) for n in used if 'tex' in S[n]]
im=[(n,i.resize(SZ.get(n,(min(i.width,500),min(i.height,500))),Image.LANCZOS)) for n,i in im]+[(n,Image.new('RGB',(16,16),S[n]['base'])) for n in used if 'tex' not in S[n]]
im.sort(key=lambda q:-q[1].height); X=Y=h=0; pos={}; g=8
for n,i in im:
    if X+i.width+2*g>A: X=0; Y+=h; h=0
    e=Image.fromarray(np.pad(np.array(i),((g,g),(g,g),(0,0)),'edge')); at.paste(e,(X,Y)); pos[n]=(X+g,Y+g,i.width,i.height); X+=e.width; h=max(h,e.height)
assert Y+h<=A,(Y,h)
# ---------- 1つのメッシュへ
KIND={'face':2.0,'skin':1.0,'hair':0.5,'hairdark':0.5,'hairline':0.5}
VV=[];NN=[];T0=[];T1=[];CO=[];JJ=[];WW=[];FF=[];o=0
for p in P:
    n=p.n if p.n is not None else normals(p.v,p.f); x,y,w,hh=pos[p.mat]; uv=p.uv if (p.uv is not None and 'tex' in S[p.mat]) else np.full((len(p.v),2),0.5); uv=np.clip(uv,0,1)
    s=S[p.mat]; sh=lin(hx(s['mul'])) if 'tex' in s else np.clip(lin(hx(s['shade']))/np.maximum(lin(hx(s['base'])),1e-4),0,1)
    j,wt=weights(p); 
    if p.mat=='face': T=np.stack([uv[:,0],1-uv[:,1]],1)   # 顔だけは表情シート(4x2)を専用のUVで貼る
    else: T=np.stack([(x+uv[:,0]*w)/A,(y+(1-uv[:,1])*hh)/A],1)
    VV.append(C(p.v)); NN.append(np.nan_to_num(C(n)/SC)); T0.append(T); T1.append(np.tile([s.get('th',0.02),0.1 if p.name.startswith(('cape_','coat_skirt','lining')) else KIND.get(p.mat,0.0)],(len(p.v),1)))
    ol=p.ol*getattr(p,'olw',np.ones(len(p.v))); CO.append(np.c_[np.tile(sh,(len(p.v),1)),np.clip(ol/2,0,1)]); JJ.append(j); WW.append(wt); FF.append(tri(p.f)[:,::-1]+o); o+=len(p.v)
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
 'materials':[{'name':'ren','pbrMetallicRoughness':{'metallicFactor':0}}],'skins':[{'joints':list(range(len(B))),'inverseBindMatrices':ibm,'skeleton':bi['Root']}],'buffers':[{'byteLength':0}],'bufferViews':views,'accessors':acc}
while len(buf)%4: buf.append(0)
G['buffers'][0]['byteLength']=len(buf); js=json.dumps(G).encode(); js+=b' '*(-len(js)%4)
open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf))
at.save(os.path.splitext(out)[0]+'_atlas.png'); facetex.sheet(os.path.splitext(out)[0]+'_faces.png'); print('ok',out,os.path.getsize(out)//1024,'KB')
