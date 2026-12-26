# 獣型モデルに骨と動きを付けて glb とアトラスを書き出す。 使い方: python3 export.py wolf 出力.glb
import sys,os,json,struct,importlib
from shape import *
from core import tri
from PIL import Image
from scipy.spatial.transform import Rotation as Ro
from scipy.optimize import least_squares
import render as R
c=importlib.import_module(sys.argv[1]); out=sys.argv[2]; R.reset(); P=c.parts(); S=c.specs(); SC=c.SC
C=lambda v:np.asarray(v,float)[...,[0,2,1]]*SC   # (左,前,上) -> glTF (X=左, Y=上, Z=前)
B=[n for n,_,_ in c.BONES]; bi={n:i for i,n in enumerate(B)}; par={n:p for n,p,_ in c.BONES}; J={n:np.array(q,float) for n,_,q in c.BONES}
hx=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)])/255.; lin=lambda v:np.where(v<=0.04045,v/12.92,((v+0.055)/1.055)**2.4)
used=sorted({p.mat for p in P}); A=2048; at=Image.new('RGB',(A,A),'#5a678c'); im=[(n,Image.open(S[n]['tex']).convert('RGB') if 'tex' in S[n] else Image.new('RGB',(16,16),S[n]['base'])) for n in used]
im=[(n,i.resize(c.SZ[n],Image.LANCZOS) if n in c.SZ else i) for n,i in im]; im.sort(key=lambda q:-q[1].height); X=Y=h=0; pos={}; g=6
for n,i in im:
    if X+i.width+2*g>A: X=0; Y+=h; h=0
    e=Image.fromarray(np.pad(np.array(i),((g,g),(g,g),(0,0)),'edge')); at.paste(e,(X,Y)); pos[n]=(X+g,Y+g,i.width,i.height); X+=e.width; h=max(h,e.height)
assert Y+h<=A
D=[[] for _ in range(8)]; o=0
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); import hairao
fur={p.mat for p in P if getattr(p,'fur',False)}; AO=hairao.bake(P,sorted(fur|set(getattr(c,'SKIN',()))),c.AOK[0],c.AOK[1]) if fur else {}   # 毛の重なりの奥を影色へ
for i,p in enumerate(P):   # 房の背の暗さを断面全体で使う（裏の点の暗さが表へにじまないように）。縁だけ少し暗く
    if getattr(p,'fur',False): AO[i]=(np.clip((AO[i].reshape(-1,6)[:,2:3]-.30)/.65,0,1)+np.array([.10,.03,0,.03,.10,.10])).reshape(-1)
print('房の背の暗さ',np.percentile(np.concatenate([AO[i] for i,p in enumerate(P) if getattr(p,'fur',False)] or [np.zeros(1)]),[10,30,50,70,90]).round(2))
for ip,p in enumerate(P):
    n=p.n if p.n is not None else normals(p.v,p.f); s=S[p.mat]; x,y,w,hh=pos[p.mat]; uv=np.clip(p.uv if p.uv is not None and 'tex' in s else np.full((len(p.v),2),.5),0,1)
    sh=lin(hx(s['mul'])) if 'tex' in s else np.clip(lin(hx(s['shade']))/np.maximum(lin(hx(s['base'])),1e-4),0,1)
    W=c.weight(p,bi); k=np.argsort(-W,1)[:,:4]; wt=np.take_along_axis(W,k,1); wt/=wt.sum(1,keepdims=True)
    for q,v in zip(D,(C(p.v),C(n)/SC,np.stack([(x+uv[:,0]*w)/A,(y+(1-uv[:,1])*hh)/A],1),(np.c_[2+AO[ip],np.full(len(p.v),.5)] if getattr(p,'fur',False) else np.tile([s.get('th',.02),s.get('kind',0.)],(len(p.v),1))),np.c_[np.tile(sh,(len(p.v),1)),(np.clip(p.ol*0.55,.03,1) if getattr(p,'fur',False) else np.full(len(p.v),np.clip(p.ol*0.55,0,1)))],k,wt,tri(p.f)[:,::-1]+o)): q.append(v)
    o+=len(p.v)
VV,NN,T0,T1,CO,JJ,WW,FF=[np.concatenate(q) for q in D]; NN=np.nan_to_num(NN); NN/=np.maximum(np.linalg.norm(NN,axis=1,keepdims=True),1e-9); NN[np.linalg.norm(NN,axis=1)<.5]=[0,1,0]
ar=np.linalg.norm(np.cross(VV[FF[:,1]]-VV[FF[:,0]],VV[FF[:,2]]-VV[FF[:,0]]),axis=1); FF=FF[ar>1e-12]
# ---------- 動き：体の姿勢と足先の位置から、脚の角度を解く（x軸まわりの角度だけ使う）
rx=lambda a:Ro.from_euler('x',a,degrees=True)
def solve(p):
    q={n:Ro.identity() for n in B}; t={n:C(J[n])-(C(J[par[n]]) if par[n] else 0) for n in B}
    if hasattr(c,'pose'):   # 骨ごとの角度(x,y,z)をそのまま使うモデル
        t['Hips']=t['Hips']+C(p['root']); q.update({n:Ro.from_euler('xyz',v,degrees=True) for n,v in p.items() if n!='root'}); return q,t
    t['Hips']=t['Hips']+C(p['root']); q['Hips']=Ro.from_euler('zx',[p['roll'],p['pitch']],degrees=True); q['Chest']=rx(p['chest']); q['Neck']=Ro.from_euler('yx',[p['yaw'],p['neck']],degrees=True); q['Head']=Ro.from_euler('yx',[p['yaw']*.5,p['head']],degrees=True)
    for i in range(5): q['T%d'%i]=Ro.from_euler('yx',[p['wag'][i],p['tail'][i]],degrees=True)
    for n,v in p.get('x',{}).items(): q[n]=Ro.from_euler('xyz',v,degrees=True)
    G={}
    def fk(n):
        if n in G: return G[n]
        if par[n] is None: G[n]=(q[n],t[n]); return G[n]
        a,b=fk(par[n]); G[n]=(a*q[n],b+a.apply(t[n])); return G[n]
    for k,ch in c.LEG.items():
        dy,dz,tilt=p[k]; a0,b0=fk(ch[0])[0]*q[ch[0]].inv(),fk(ch[0])[1]; off=[C(J[ch[i+1]])-C(J[ch[i]]) for i in range(len(ch)-1)]; tg=C(J[ch[-1]]+np.array([0,dy,dz]))
        def f(th):
            r=a0; x=b0
            for a,d in zip(th,off): r=r*rx(a); x=x+r.apply(d)
            return np.r_[(x-tg)[1:]*400,np.array(th)*0.05]
        th=least_squares(f,np.zeros(len(off)),bounds=([-95]*len(off),[95]*len(off))).x; r=a0
        for n,a in zip(ch,th): q[n]=rx(a); r=r*rx(a)
        q[ch[-1]]=r.inv()*rx(tilt)
    return q,t
buf=bytearray(); views=[]; acc=[]
def put(a,ct,ty,target=None,mm=False):
    while len(buf)%4: buf.append(0)
    views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,**({'target':target} if target else {})}); buf.extend(a.tobytes())
    acc.append({'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':ty,**({'min':np.atleast_1d(a.min(0)).tolist(),'max':np.atleast_1d(a.max(0)).tolist()} if mm else {})}); return len(acc)-1
f4=lambda a:np.asarray(a).astype('<f4')
atr={'POSITION':put(f4(VV),5126,'VEC3',34962,True),'NORMAL':put(f4(NN),5126,'VEC3',34962),'TEXCOORD_0':put(f4(T0),5126,'VEC2',34962),'TEXCOORD_1':put(f4(T1),5126,'VEC2',34962),'COLOR_0':put(f4(CO),5126,'VEC4',34962),'JOINTS_0':put(JJ.astype('<u2'),5123,'VEC4',34962),'WEIGHTS_0':put(f4(WW),5126,'VEC4',34962)}
ix=put(FF.astype('<u4').reshape(-1),5125,'SCALAR',34963); ib=[]
for n in B: m=np.eye(4); m[:3,3]=-C(J[n]); ib.append(m.T.reshape(-1))
ibm=put(f4(ib),5126,'MAT4'); nodes=[]
for n in B:
    t=C(J[n])-(C(J[par[n]]) if par[n] else 0); ch=[bi[k] for k in B if par[k]==n]; nodes.append({'name':n,'translation':t.tolist(),**({'children':ch} if ch else {})})
nodes.append({'name':'Body','mesh':0,'skin':0}); anims=[]
for name,(ln,keys) in c.clips().items():
    ts=put(f4([k for k,_ in keys]),5126,'SCALAR',None,True); so=[solve(p) for _,p in keys]; sm=[];cn=[]
    for n in B:
        qs=np.array([q[n].as_quat() for q,_ in so])
        for i in range(1,len(qs)):
            if qs[i]@qs[i-1]<0: qs[i]*=-1
        sm.append({'input':ts,'output':put(f4(qs),5126,'VEC4'),'interpolation':'LINEAR'}); cn.append({'sampler':len(sm)-1,'target':{'node':bi[n],'path':'rotation'}})
    sm.append({'input':ts,'output':put(f4([t['Hips'] for _,t in so]),5126,'VEC3'),'interpolation':'LINEAR'}); cn.append({'sampler':len(sm)-1,'target':{'node':bi['Hips'],'path':'translation'}}); anims.append({'name':name,'samplers':sm,'channels':cn})
while len(buf)%4: buf.append(0)
G={'asset':{'version':'2.0','generator':'ToBa beast56/export.py'},'scene':0,'scenes':[{'nodes':[0,len(B)]}],'nodes':nodes,'meshes':[{'name':'Body','primitives':[{'attributes':atr,'indices':ix,'material':0}]}],'materials':[{'name':c.NAME,'pbrMetallicRoughness':{'metallicFactor':0}}],'skins':[{'joints':list(range(len(B))),'inverseBindMatrices':ibm,'skeleton':0}],'animations':anims,'buffers':[{'byteLength':len(buf)}],'bufferViews':views,'accessors':acc}
js=json.dumps(G).encode(); js+=b' '*(-len(js)%4); open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf))
at.save(out[:-4]+'_atlas.png'); print('ok',len(VV),'verts',len(FF),'tris',os.path.getsize(out)//1024,'KB')
