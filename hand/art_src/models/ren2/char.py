# 新しいレン：rig.py(3d/art_src/models/ren56) に渡す設定。形は基本姿勢（左右対称）で作り、絵は設定画の立ち姿から写したものを使う
# 使い方: cd 3d/art_src/models/ren56 && python3 rig.py <out.glb> ../../../../hand/art_src/models/ren2
import os, sys
_d=os.path.dirname(os.path.abspath(__file__)); M3=os.path.abspath(_d+'/../../../../3d/art_src/models'); sys.path+=[p for p in (M3+'/ren56',M3,M3+'/basehead') if p not in sys.path]
import numpy as np, pickle, eyes; eyes.LOW=True
import face as F, hair, wear as W
from core import Part, interp, normals
SC=0.00184; THIN=('scarf_a','scarf_c'); NAME='hren2'; KINDS={'neck':1.0,'fore':1.0,'skin':1.0,'hair':.46,'gold':.25}
SZ=dict(coat=(1536,768),scarfw=(1280,512),scarf_a=(320,640),scarf_c=(320,640),scarf_a_i=(256,512),scarf_c_i=(256,512),shirt=(768,512),pantsl=(512,1024),pantsr=(512,1024),sleever=(512,768),sleevel=(16,16),cuffr=(512,256),cuffl=(16,16),bootl=(448,640),bootr=(448,640),footl=(512,768),footr=(512,768),bcuffl=(512,256),bcuffr=(512,256),hair=(1024,1024),neck=(256,128),fore=(256,128),collar=(384,96))
Z=dict(head=(792,812,0.3),spine=(638,678,716),knee=(295,375),hip=(515,585),ankle=(62,92),toe=(8,44,40,70),collar=(785,812))
O='/tmp/r2/c_'; TO=lambda q:np.asarray(q,float)/W.HS+W.HOFF; U=lambda a:np.asarray(a,float)/np.linalg.norm(a)
def _hand():
    """握った手の関節。右手を測り、左は鏡写し"""
    H={}; f,t=W.finger_joints()
    for m in (1,-1):
        g=lambda p:np.array([(p[0]-W.CX)*-m,p[1],p[2]],float); H[m]=dict(Wr=g((-108.5,-9,512)),a=np.array([m*1.,0,0]),b=np.array([0,1.,0]),e=U((m*.16,.10,-1)),fing=[[g(p) for p in q] for q in f],thumb=[g(p) for p in t])
    return H
HAND=_hand()
def sheet(path): pass
_F=None
def head():
    global _F
    if _F is None:
        _F=F.shape()
        s=_F['skin']; t=s['v'][s['f']]; hid=(t[...,2]>205).all(1)|((t[...,1]<-28)&(t[...,2]>40)).all(1); s['f']=s['f'][~hid]; print('顔の面',{k:len(d['f']) for k,d in _F.items() if isinstance(d,dict) and 'f' in d})
    return _F
FACE=('skin','mouth','eyeL','eyeR','lash','brow','fx')
def base(out,Hinv,to):
    P=head(); F.paint(P,F.CFG,out); import basehead as B; Q={k:dict(P[k]) for k in FACE}
    # 会話中は口だけ動くので、口(shout,roar,cry,smile)と、目と眉(x…)を別の名前に分ける
    A=sorted({k for d in Q.values() for k in d['m']}); zero=lambda d:np.zeros_like(d['v'])
    for n,d in Q.items():
        m={k:d['m'].get(k,zero(d)) for k in A}
        for a,x in (('shout','xangry'),('cry','xcry'),('smile','xsmile')): m[x]=zero(d) if n in ('skin','mouth') else m[a]
        for a in ('shout','shoutl','roar','cry','smile'): m[a]=m[a] if n in ('skin','mouth') else zero(d)
        d['m']=m
    B.MORPH=dict.fromkeys(sorted({k for d in Q.values() for k in d['m']}))
    B.write(out+'_face.glb',Q,list(FACE),Hinv,lambda q:to(TO(q)))
    # 骨の座標 -> 頭の単位（瞳と輪郭線のシェーダーが使う）
    g=lambda q:(to(TO(np.array([q],float)))@Hinv[:3,:3].T+Hinv[:3,3])[0]; c=g((0,0,0)); A=np.stack([g(np.eye(3)[k])-c for k in range(3)],1); R=np.linalg.inv(A); np.save(out+'_fmap.npy',np.vstack([R,(-R@c)[None]]))
def parts():
    W.T=O; W.GAME=True; W.BAKE=True; W.REST=False; W.LOD=1.; W.build(); hair.texture(O+'hair.png')
    W.BAKE=False; W.REST=True; W.LOD=float(os.environ.get('LOD','.62')); P=W.build(); H=[]
    for n,q in hair.parts(): p=Part('hair_'+n,TO(q['v']),q['f'],'hair',np.stack([q['uv'][:,0],1-q['uv'][:,1]],1),hair.calm(q,q['v']),q['ol']/2.6); p.grp='head'; H.append(p)
    Q=[]
    for p in P:
        p.ol=np.asarray(p.ol,float)
        if p.name=='shirt':   # 上着の下に隠れる所は消す（動いた時に突き抜けないように）
            x,y,z=p.v.T; hid=(z>628)&((y<6)|(x<np.interp(z,[600,690,740,770],[-22,-15,-13,-9])-9)|(x>np.interp(z,[600,690,740,770],[41,30,23,16])+9)); p.f=[q for q in p.f if not hid[list(q)].all()]
        if p.name.startswith('sole'):   # 底と上の面は、側面と向きを分ける
            for up in (0,1):
                n=normals(p.v,p.f)*0; f=[q for q in p.f if (p.v[list(q),2].max()-p.v[list(q),2].min()<14)and (all(i>=len(p.v)//2 for i in q) if up else all(i<len(p.v)//2 for i in q))]; f=[q if (np.cross(p.v[q[1]]-p.v[q[0]],p.v[q[2]]-p.v[q[0]])[2]>0)==bool(up) else q[::-1] for q in f]; c=Part(p.name,p.v.copy(),f,p.mat,None,n+[0,0,1. if up else -1.],0.); c.grp=p.grp; c.ol=np.asarray(0.); Q.append(c)
            k=len(p.v)//2; p.f=[q for q in p.f if any(i<k for i in q) and any(i>=k for i in q)]
    P+=Q; seat=W.loft('seat',[((-w,z),(w,z),a,b) for z,w,a,b in ((588,57,-40,44),(562,59,-43,46),(544,55,-44,46),(528,38,-38,38),(517,18,-24,24),(512,3,-5,5))],'seat',24,16,2.2,0.)   # 脚を開いた時に、付け根のすき間から中が見えないようにする
    for p in seat: p.grp='belts'; p.ol=np.asarray(0.)
    P+=seat
    return [fix(p) for p in H+P if len(p.f)]
def fix(p):
    if np.ndim(p.ol): p.olw=np.asarray(p.ol)*1.; p.ol=np.array(1.)
    return p
def joints():
    J={'Root':(0,0,0),'Hips':(0,-3,600),'Spine':(0,-3,635),'Chest':(0,-4,675),'UpperChest':(0,-6,715),'Neck':(0,-11,785),'Head':(0,-8,818)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*20,-10,757),s+'UpperArm':(m*80,-18,752),s+'LowerArm':(m*100,-21,635),s+'UpperLeg':(m*31,0,585),s+'LowerLeg':(m*51,-16,335),s+'Foot':(m*74,-36,72),s+'Toes':(m*79,26,18)})
    return J
def chains(P):
    cp={p.name:p for p in P}; CH=[]
    for nm,part,vs in (('CapeB0','scarf_c',(.08,.3,.53,.77,1)),('CapeB1','scarf_a',(.08,.38,.7,1))): g=cp[part].grid; n=len(g); CH.append((nm,'UpperChest',[g[round(v*(n-1)),g.shape[1]//2] for v in vs]))
    return CH
def weight(p,W_,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss
    if g=='coat':
        for m,s in ((1,'Left'),(-1,'Right')): k=(x*m>=0); T=np.zeros_like(W_); t.shoulderW(V,T,s,0.55*ss(48,82,x*m)*ss(685,735,z)); W_[k]=T[k]
    elif g=='belts': L('Hips',1)
    elif p.name.startswith('band'): s='Left' if p.name.endswith('d1') else 'Right'; L(s+'LowerArm',.6); L(s+'Hand',.4)   # 手首の帯は、曲げの途中に置く
    elif g=='neck': a=ss(804,824,z); b=ss(745,785,z)*(1-a); L('Head',a); L('Neck',b); L('UpperChest',1-a-b)
    elif g=='scarf':
        if p.name.startswith('scarf_w'): L('UpperChest',.7); L('Neck',.3)
        else: t.chainW(V,[c for c in t.CH if c[0]==('CapeB0' if p.name.startswith('scarf_c') else 'CapeB1')],W_)
    else: return False
    return True
def specs(game=False): S=W.specs(); S['seat']={'base':'#5e3e33','shade':'#4a3029','th':-.75}; S['hair']={'tex':O+'hair.png','mul':'#b39ea3','th':.02}; return S
