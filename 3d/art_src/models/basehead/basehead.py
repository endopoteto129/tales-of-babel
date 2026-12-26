# 顔の土台（VRoidの見本モデル）から、顔・目・まつげ・口と表情の動きを取り出し、頭の骨に付く glb を書き出す
# 座標は人物の頭の単位（あご先 z=0、目 z≈88、x=本人の左、y=前）。書き出しは頭の骨から見た位置
import json,struct,io,os
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix,identity
HERE=os.path.dirname(os.path.abspath(__file__))
MORPH=dict(blink='EYE_Close',joy='EYE_Joy',eangry='EYE_Angry',esad='EYE_Sorrow',wide='EYE_Surprised',bangry='BRW_Angry',bfun='BRW_Fun',bjoy='BRW_Joy',bsad='BRW_Sorrow',bup='BRW_Surprised',a='MTH_A',i='MTH_I',u='MTH_U',e='MTH_E',o='MTH_O',smile='MTH_Fun',grin='MTH_Joy',mangry='MTH_Angry',msad='MTH_Sorrow',mup='MTH_Up',mdown='MTH_Down')
KEYS=dict(mouth='FaceMouth',white='EyeWhite',line='FaceEyeline',lash='FaceEyelash',brow='FaceBrow',iris='EyeIris',high='EyeHighlight',skin='_Face_00_SKIN')
def read(path=HERE+'/AvatarSample_G.vrm'):
    """部品名 -> dict(v,uv,f,m={表情:動く量},tex)。x=本人の左, y=前, z=上（m）"""
    b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; ct={5126:('<f4',4),5125:('<u4',4),5123:('<u2',2),5121:('u1',1)}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        if 'bufferView' in a: v=j['bufferViews'][a['bufferView']]; st=v.get('byteStride') or ct[1]*k; o=v.get('byteOffset',0)+a.get('byteOffset',0); q=np.ndarray((a['count'],k),ct[0],B,o,(st,ct[1])).copy()
        else: q=np.zeros((a['count'],k),ct[0])
        if 'sparse' in a: s=a['sparse']; g=lambda w,c,t:np.frombuffer(B,t,c,j['bufferViews'][s[w]['bufferView']].get('byteOffset',0)+s[w].get('byteOffset',0)); q[g('indices',s['count'],{5123:'<u2',5125:'<u4',5121:'u1'}[s['indices']['componentType']])]=g('values',s['count']*k,ct[0]).reshape(-1,k)
        return q
    ax=lambda q:np.stack([-q[:,0],-q[:,2],q[:,1]],1).astype(float); m=next(m for m in j['meshes'] if 'Face' in m['name']); out={}
    for p in m['primitives']:
        nm=j['materials'][p['material']]['name']; key=next((k for k,s in KEYS.items() if s in nm),None)
        if not key: continue
        f=acc(p['indices']).reshape(-1,3); u,f=np.unique(f,return_inverse=True); f=f.reshape(-1,3)[:,::-1]; names=p['extras']['targetNames']; M={}
        for a,s in MORPH.items(): i=next(i for i,q in enumerate(names) if q.endswith('Fcl_'+s)); M[a]=ax(acc(p['targets'][i]['POSITION']))[u]
        d=dict(v=ax(acc(p['attributes']['POSITION']))[u],uv=acc(p['attributes']['TEXCOORD_0'])[u].astype(float),f=f,m=M)
        t=j['materials'][p['material']]['pbrMetallicRoughness'].get('baseColorTexture')
        if t: v=j['bufferViews'][j['images'][j['textures'][t['index']]['source']]['bufferView']]; d['tex']=Image.open(io.BytesIO(B[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])).convert('RGBA')
        if key in out: a=out[key]; o=len(a['v']); a['v']=np.vstack([a['v'],d['v']]); a['uv']=np.vstack([a['uv'],d['uv']]); a['f']=np.vstack([a['f'],d['f']+o]); a['m']={k:np.vstack([a['m'][k],M[k]]) for k in M}
        else: out[key]=d
    return out
def sub(d):
    """Loop の細分。形は同じ位置の点をまとめて丸め、絵の座標は切れ目を保つ。表情の動く量にも同じ計算を掛ける"""
    v,uv,f=d['v'],d['uv'],d['f']; _,w=np.unique(np.round(v,6),axis=0,return_inverse=True); w=w.ravel(); nw=w.max()+1; first=np.zeros(nw,int); first[w[::-1]]=np.arange(len(v))[::-1]
    fw=w[f]; k=(fw[:,0]!=fw[:,1])&(fw[:,1]!=fw[:,2])&(fw[:,0]!=fw[:,2]); f=f[k]; fw=fw[k]
    E=np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1); Eu,ei=np.unique(E,axis=0,return_inverse=True); ei=ei.ravel()
    Ew=np.sort(np.concatenate([fw[:,[0,1]],fw[:,[1,2]],fw[:,[2,0]]]),1); Wu,wi=np.unique(Ew,axis=0,return_inverse=True); wi=wi.ravel(); opp=np.concatenate([fw[:,2],fw[:,0],fw[:,1]]); cnt=np.bincount(wi)
    # 辺の点
    r=[];c=[];q=[]; bd=cnt!=2
    for s in (0,1): r.append(np.arange(len(Wu))); c.append(Wu[:,s]); q.append(np.where(bd,.5,.375))
    k=~bd[wi]; r.append(wi[k]); c.append(opp[k]); q.append(np.full(k.sum(),.125)); Pe=coo_matrix((np.concatenate(q),(np.concatenate(r),np.concatenate(c))),(len(Wu),nw)).tocsr()
    # 元の点
    A=coo_matrix((np.ones(2*len(Wu)),(np.r_[Wu[:,0],Wu[:,1]],np.r_[Wu[:,1],Wu[:,0]])),(nw,nw)).tocsr(); G=Wu[cnt==1]; Bd=coo_matrix((np.ones(2*len(G)),(np.r_[G[:,0],G[:,1]],np.r_[G[:,1],G[:,0]])),(nw,nw)).tocsr(); nb=np.asarray(Bd.sum(1)).ravel(); dg=np.maximum(np.asarray(A.sum(1)).ravel(),1)
    be=np.where(dg==3,3/16,3/(8*dg)); D=lambda x:coo_matrix((x,(np.arange(nw),np.arange(nw))),(nw,nw)).tocsr(); inn=nb==0; cv=nb==2
    Pv=D(np.where(inn,1-dg*be,np.where(cv,.75,1.)))+D(np.where(inn,be,0))@A+D(np.where(cv,.125,0))@Bd
    e_w=np.zeros(len(Eu),int); e_w[ei]=wi; Fw=lambda x:(lambda X:np.vstack([(Pv@X)[w],(Pe@X)[e_w]]))(x[first]); n=len(v); m=len(f); a,b_,c_=n+ei[:m],n+ei[m:2*m],n+ei[2*m:]
    nf=np.vstack([np.stack(t,1) for t in ((f[:,0],a,c_),(a,f[:,1],b_),(c_,b_,f[:,2]),(a,b_,c_))]); return {**d,'v':Fw(v),'uv':np.vstack([uv,uv[Eu].mean(1)]),'f':nf,'m':{k:Fw(x) for k,x in d['m'].items()}}
def nrm(v,f):
    _,w=np.unique(np.round(v,6),axis=0,return_inverse=True); w=w.ravel(); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); n=np.zeros((w.max()+1,3)); [np.add.at(n,w[f[:,k]],fn) for k in range(3)]; n=n[w]; return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
def fit(P,eye=(42.5,88.),y=88.,yz=118.):
    """あご先を0、目の高さを eye[1] に合わせ、縦横同じ率で拡大。前後は高さ yz の額が y に来るように置く"""
    s=P['skin']; v=s['v']; mid=np.abs(v[:,0])<.012; front=v[:,1]>v[:,1].max()-.06; chin=v[mid&front,2].min(); ez=P['iris']['v'][:,2]; ez=(ez.max()+ez.min())/2; ex=np.abs(P['iris']['v'][:,0]); ex=(ex.max()+ex.min())/2; k=eye[1]/(ez-chin)
    q=(v-[0,0,chin])*k; m=(np.abs(q[:,0])<14)&(np.abs(q[:,2]-yz)<14); dy=y-q[m,1].max(); print('拡大 %.1f 目の横 %.1f 顔の幅 %.1f 前後 %.1f'%(k,ex*k,np.abs(q[np.abs(q[:,2]-70)<8,0]).max(),dy))
    for d in P.values(): d['v']=(d['v']-[0,0,chin])*k+[0,dy,0]; d['m']={a:x*k for a,x in d['m'].items()}
    return P
def write(out,P,order,Hinv,to):
    """Hinv=頭の骨の逆バインド行列(4x4), to=頭の単位 -> glTF(m) の関数"""
    buf=bytearray(); views=[]; acc=[]; prims=[]; mats=[]
    def put(a,ct,ty,tg=34962,mm=False):
        while len(buf)%4: buf.append(0)
        views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,'target':tg}); buf.extend(a.tobytes()); acc.append({'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':ty,**({'min':a.min(0).tolist(),'max':a.max(0).tolist()} if mm else {})}); return len(acc)-1
    f4=lambda a:a.astype('<f4'); R=Hinv[:3,:3]; mv=lambda q:to(q)@R.T+Hinv[:3,3]; dv=lambda q:(to(q)-to(np.zeros((1,3))))@R.T
    for k in order:
        d=P[k]; n=d.get('n'); n=nrm(d['v'],d['f']) if n is None else n; n=dv(n); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12); f=d['f'][:,::-1]
        prims.append({'attributes':{'POSITION':put(f4(mv(d['v'])),5126,'VEC3',mm=True),'NORMAL':put(f4(n),5126,'VEC3'),'TEXCOORD_0':put(f4(d['uv']),5126,'VEC2')},'indices':put(f.astype('<u4').reshape(-1),5125,'SCALAR',34963),'material':len(mats),'targets':[{'POSITION':put(f4(dv(d['m'][a])),5126,'VEC3',mm=True)} for a in MORPH]}); mats.append({'name':k})
    while len(buf)%4: buf.append(0)
    G={'asset':{'version':'2.0','generator':'ToBa basehead.py'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':'Face','mesh':0}],'meshes':[{'name':'Face','primitives':prims,'weights':[0]*len(MORPH),'extras':{'targetNames':list(MORPH)}}],'materials':mats,'buffers':[{'byteLength':len(buf)}],'bufferViews':views,'accessors':acc}
    js=json.dumps(G).encode(); js+=b' '*(-len(js)%4); open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf))
def local(P,c,r,k,keys=None):
    """中心 c（|x|,z）のまわり半径 r で、大きさをなめらかに k 倍にする。目や口の大きさの調整用"""
    for n,d in P.items():
        if keys and n not in keys: continue
        v=d['v']; sg=np.where(v[:,0]<0,-1,1) if c[0] else 1.; dx=v[:,0]*sg-c[0]; dz=v[:,2]-c[1]; e=np.hypot(dx/r[0],dz/r[1]); t=np.clip((1.8-e)/1.0,0,1); t=t*t*(3-2*t); q=1+(np.array(k)-1)*t[:,None]; v[:,0]=(c[0]+dx*q[:,0])*sg; v[:,2]=c[1]+dz*q[:,1]
        for m in d['m'].values(): m[:,0]*=q[:,0]; m[:,2]*=q[:,1]
def posmap(d,n=1024):
    """絵の1画素ごとに、頭の上の位置を求める（絵へ影や赤みを、立体の位置で描くため）"""
    out=np.zeros((n,n,3)); ok=np.zeros((n,n),bool); T=d['uv'][d['f']]*n-.5; X=d['v'][d['f']]
    for t,x in zip(T,X):
        a=np.floor(t.min(0)).astype(int).clip(0,n-1); b=np.ceil(t.max(0)).astype(int).clip(0,n-1)+1; gx,gy=np.meshgrid(np.arange(a[0],b[0]),np.arange(a[1],b[1])); M=np.array([[t[1][0]-t[0][0],t[2][0]-t[0][0]],[t[1][1]-t[0][1],t[2][1]-t[0][1]]]); D=np.linalg.det(M)
        if abs(D)<1e-9: continue
        w=np.einsum('ij,jkl->ikl',np.linalg.inv(M),np.stack([gx-t[0][0],gy-t[0][1]])); k=(w[0]>-.02)&(w[1]>-.02)&(w.sum(0)<1.02); out[gy[k],gx[k]]=(x[0]+w[0][...,None]*(x[1]-x[0])+w[1][...,None]*(x[2]-x[0]))[k]; ok[gy[k],gx[k]]=True
    from scipy.ndimage import distance_transform_edt as E; i=E(~ok,return_distances=False,return_indices=True); return out[i[0],i[1]],ok
if __name__=='__main__':
    P=fit(read()); 
    for k,d in P.items(): print(k,len(d['v']),len(d['f']),d['v'].min(0).round(1),d['v'].max(0).round(1),d['uv'].min(0).round(2),d['uv'].max(0).round(2)); a=nrm(d['v'],d['f']); print('   normal y mean',a[:,1].mean().round(2))
    q=sub(P['skin']); print(len(q['v']),len(q['f']))
