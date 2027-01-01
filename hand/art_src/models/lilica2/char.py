# 新しいリリカ：rig.py(3d/art_src/models/ren56) に渡す設定
# 使い方: cd 3d/art_src/models/ren56 && python3 rig.py <out.glb> ../../../../hand/art_src/models/lilica2
import os, sys
_d=os.path.dirname(os.path.abspath(__file__)); M3=os.path.abspath(_d+'/../../../../3d/art_src/models'); sys.path+=[p for p in (M3+'/ren56',M3,M3+'/basehead',_d+'/../ren2') if p not in sys.path]
import numpy as np, eyes; eyes.LOW=True
import face as F, hair, hat, wear as B
from core import Part, normals
SC=0.00188; THIN=('zz',); NAME='lilica2'; KINDS={'neck':1.0,'fore':1.0,'skin':1.0,'leg':1.0,'hair':.64,'gold':.25,'goldl':.25,'h_gold':.25}
SZ=dict(coatc=(512,768),coatd=(768,768),coata=(768,768),coats=(128,512),lin=(256,128),apron=(512,384),frill=(1024,128),neckfr=(384,48),cufff=(768,96),torso=(384,288),hood=(1280,640),cape=(896,540),sleeve=(768,768),tailb=(128,384),leg=(128,256),shaft=(480,576),bcuff=(640,160),foot=(480,768),hair=(1024,1024),h_top=(1400,440),h_und=(1024,320),h_crown=(400,400),h_loop=(512,256),h_tail=(128,512),h_band=(32,64),h_lens=(128,128))
Z=dict(head=(696,714,0.3),spine=(543,581,620),knee=(250,328),hip=(425,490),ankle=(58,92),toe=(8,44,40,70),collar=(690,712))
O='/tmp/l2/c_'; TO=lambda q:np.asarray(q,float)/B.HS+B.HOFF; U=lambda a:np.asarray(a,float)/np.linalg.norm(a); ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def _hand():
    H={}; f,t=B.joints(); wr=np.array([-131.5,16,424.])
    for m in (1,-1):
        g=lambda p:np.array([p[0]*-m,p[1],p[2]],float); r=[[g(p) for p in q] for q in f]; H[m]=dict(Wr=g(wr),a=np.array([m*1.,0,0]),b=np.array([0,1.,0]),e=U(np.mean([q[0] for q in r],0)-g(wr)),fing=r,thumb=[g(p) for p in t])
    return H
HAND=_hand()
def sheet(path): pass
_F=None
def head():
    global _F
    if _F is None:
        _F=F.shape(); s=_F['skin']; t=s['v'][s['f']]; hid=(t[...,2]>190).all(1)|((t[...,1]<-28)&(t[...,2]>40)).all(1); s['f']=s['f'][~hid]; print('顔の面',{k:len(d['f']) for k,d in _F.items() if isinstance(d,dict) and 'f' in d})
    return _F
FACE=('skin','mouth','eyeL','eyeR','lash','brow','fx'); BOTH=('smug','shock','chant','smile')
def base(out,Hinv,to):
    P=head(); F.paint(P,F.CFG,out); import basehead as BH; Q={k:dict(P[k]) for k in FACE if k in P}
    A=sorted({k for d in Q.values() for k in d['m']}); zero=lambda d:np.zeros_like(d['v'])
    for n,d in Q.items():   # 会話中は口だけ動くので、口と、目と眉(x…)を別の名前に分ける
        m={k:d['m'].get(k,zero(d)) for k in A}
        for a in BOTH: m['x'+a]=zero(d) if n in ('skin','mouth') else m[a]; m[a]=m[a] if n in ('skin','mouth') else zero(d)
        d['m']=m
    BH.MORPH=dict.fromkeys(sorted({k for d in Q.values() for k in d['m']})); print('表情',list(BH.MORPH))
    BH.write(out+'_face.glb',Q,list(Q),Hinv,lambda q:to(TO(q)))
    g=lambda q:(to(TO(np.array([q],float)))@Hinv[:3,:3].T+Hinv[:3,3])[0]; c=g((0,0,0)); A=np.stack([g(np.eye(3)[k])-c for k in range(3)],1); R=np.linalg.inv(A); np.save(out+'_fmap.npy',np.vstack([R,(-R@c)[None]]))
RK=float(os.environ.get('RK','.62'))
def thin_tube(q):
    """髪の束（輪の列、1輪12点）の面を減らす。両端の縁の点は残す"""
    k=12; n=len(q['v'])//k; r=np.unique(np.linspace(0,n-1,max(9,round(n*RK))).round().astype(int)); c=[0,1,3,5,6,8,10]; i=(r[:,None]*k+np.array(c)[None]); m=len(c); f=q['f']; v=q['v'][i.ravel()]; I=np.arange(len(r)-1)[:,None]*m+np.arange(m)[None]; J=np.arange(len(r)-1)[:,None]*m+(np.arange(m)+1)%m
    G=np.concatenate([np.stack([I,J,J+m],-1).reshape(-1,3),np.stack([I,J+m,I+m],-1).reshape(-1,3)]); flip=tuple(f[0])!=(0,1,k+1) and (f[0][1]>f[0][2]); G=G[:,::-1] if flip else G; return i.ravel(),G
def parts():
    B.T=O; W=B.W; fresh=os.path.exists(O+'hood.png') and os.path.getmtime(O+'hood.png')>os.path.getmtime(_d+'/wear.py'); W.BAKE=not fresh; W.LOD=1.   # 絵は wear.py を直した時だけ描き直す
    if not fresh: B.build()
    hair.texture(O+'hair.png'); hat.paint(O+'h'); hat.lens(O+'h')
    W.BAKE=False; W.LOD=float(os.environ.get('LOD','.56')); P=B.build(); H=[]
    for n,q in hair.parts():
        v=np.nan_to_num(q['v'],nan=1e5); nr=hair.smooth(q,v) if n=='tail' else hair.H.calm(q,v); uv,f,ol=q['uv'],np.asarray(q['f']),np.broadcast_to(np.asarray(q['ol'],float),(len(v),))
        if n!='base': i,f=thin_tube(q); v,nr,uv,ol=v[i],nr[i],uv[i],ol[i]
        else: f=f[(abs(v[f])<9e4).all((1,2))]
        u=np.unique(f); r=np.zeros(len(v),int); r[u]=np.arange(len(u)); p=Part('hair_'+n,TO(v[u]),r[f],'hair',np.stack([uv[u,0],1-uv[u,1]],1),nr[u],ol[u]/2.6); p.grp='tail' if n=='tail' else 'temple' if n=='temple' and q['v'][:,2].min()<20 else 'head'; H.append(p)
    hat.LOW=True
    for n,q in hat.parts('@'):
        t=q['tex']; mat='h_'+t[3:-4] if isinstance(t,str) else {233:'h_gold',107:'h_brown',184:'h_red'}[t[0]]; uv=q.get('uv'); p=Part('hat_'+n,TO(q['v']),q['f'],mat,None if uv is None else np.stack([uv[:,0],1-uv[:,1]],1),q.get('n'),np.full(len(q['v']),q.get('ol',0.)/2.6)); p.grp='head'; H.append(p)
    hat.LOW=False; Q=[]
    for p in P:
        p.ol=np.asarray(p.ol,float); n0=p.name; x,y,z=p.v.T; s=1 if x.mean()>0 else -1
        if p.grp in ('arm','leg'): p.grp+=str(s)
        if n0=='torso': hid=(y<14)&(z>612); p.f=[q for q in p.f if not hid[list(q)].all()]
        if n0.startswith('leg'): p.f=[q for q in p.f if not (z[list(q)]<122).all()]   # ブーツの中
        if n0.startswith('shaft') : p.f=[q for q in p.f if not (z[list(q)]>152).all()]
        if n0.startswith('bcuff') and n0.endswith('_in'): continue
        if n0 in ('hood_in',): p.f=[q for q in p.f if (z[list(q)]>660).any()]
        if n0 in ('neckfr_in','bowt1_in','bowt-1_in'): continue
        Q.append(p)
    for m in (1,-1):   # すその下にはく短いズボン（脚を大きく上げた時に、付け根のすき間が見えないように）
        q=W.loft('short%d'%m,[((-3 if m>0 else -b,z),(b if m>0 else 3,z),c,d) for z,b,c,d in ((500,55,-42,40),(480,60,-42,44),(455,63,-36,44),(425,63,-32,41),(402,62,-29,39))],'navyin',20,10,2.1)
        for p in q: p.grp='short%d'%m; p.ol=np.asarray(.6)
        Q+=q
    return [fix(p) for p in H+Q if len(p.f)]
def fix(p):
    if np.ndim(p.ol): p.olw=np.asarray(p.ol)*1.; p.ol=np.array(1.)
    return p
def joints():
    J={'Root':(0,0,0),'Hips':(0,-3,505),'Spine':(0,-3,541),'Chest':(0,-5,579),'UpperChest':(0,-7,619),'Neck':(0,-10,690),'Head':(0,-6,720)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*18,-6,664),s+'UpperArm':(m*60,2,660),s+'LowerArm':(m*87,4,540),s+'UpperLeg':(m*31,2,490),s+'LowerLeg':(m*31,6,288),s+'Foot':(m*60,-18,74),s+'Toes':(m*60,28,18)})
    return J
ZS=(532,466,398,330,262); AZ=dict(F=0,L0=34,L1=76,L2=124,B=180,R2=-124,R1=-76,R0=-34)   # 裾の骨：腰の輪に沿った8列
TB=dict(CapeHBL0=((66,-70,70),(150,-165,-20),(214,-212,-125),(258,-236,-230),(250,-244,-330),(240,-246,-400)),CapeHBL1=((60,-70,66),(128,-160,-20),(172,-206,-110),(206,-236,-200),(206,-250,-300),(150,-250,-345)),
 CapeHBR0=((-66,-70,70),(-150,-150,0),(-236,-190,-80),(-280,-202,-180),(-310,-208,-265),(-320,-212,-365)),CapeHBR1=((-60,-70,60),(-118,-150,-20),(-165,-190,-100),(-212,-216,-180),(-226,-232,-260),(-210,-232,-315)),CapeHBN0=((66,-62,60),(80,-88,-20),(100,-112,-110),(96,-118,-196)),CapeHBN1=((-66,-62,60),(-80,-88,-20),(-100,-112,-110),(-96,-118,-196)),
 CapeHFL=((90,22,70),(84,30,20),(72,48,-20),(72,62,-96)),CapeHFR=((-90,22,70),(-84,30,20),(-72,48,-20),(-72,62,-96)))
def chains(P):
    C=[('Skirt'+n,'Hips',[tuple(B.COAT(-np.radians(a),z)) for z in ZS]) for n,a in AZ.items()]
    C+=[('Sleeve'+s[0],s+'LowerArm',[(m*87,4,540),(m*124,3,434)]) for m,s in ((1,'Left'),(-1,'Right'))]   # 広い袖口を、腕を上げた時に重さで垂らす骨（look_mod.gd が回す）
    return C+[(n,'Head',[tuple(TO(q)) for q in c]) for n,c in TB.items()]
def skirtW(V,W,t):
    """裾は、腰のまわりの向きで左右となりの2列の骨へ、高さで上下の骨へ分ける"""
    a=np.degrees(np.arctan2(V[:,0],V[:,1])); ns=sorted(AZ,key=lambda n:AZ[n] if AZ[n]>-170 else 0); az=np.array([AZ[n] for n in ns],float); CH={c[0]:c for c in t.CH}; n=len(ns); D=np.zeros((n,len(V))); az2=np.r_[az[-1]-360,az,az[0]+360]; i=np.clip(np.searchsorted(az2,a)-1,0,n); k=ss(0,1,(a-az2[i])/(az2[i+1]-az2[i])); o=np.arange(len(V)); ix=np.r_[n-1,np.arange(n),0]
    np.add.at(D,(ix[i],o),1-k); np.add.at(D,(ix[i+1],o),k); T=np.interp(-V[:,2],[-z for z in ZS],range(len(ZS))); t.chainW(V,[CH['Skirt'+m] for m in ns],W,DT=(D,[T]*n))
def weight(p,W_,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; S=lambda k:[c for c in t.CH if c[0].startswith(k)]; nm=p.name
    if g in ('coat','skirt'): skirtW(V,W_,t)
    elif g=='sash':
        if nm.startswith(('tailb','tailf')): X=np.zeros_like(W_); skirtW(V,X,t); k=ss(530,480,z); W_+=X*k[:,None]; L('Hips',1-k)
        else: L('Hips',1)
    elif g=='torso' and nm!='neck': t.spineW(z,W_)
    elif nm=='neck': a=ss(700,718,z); b=ss(672,700,z)*(1-a); L('Head',a); L('Neck',b); L('UpperChest',1-a-b)
    elif g=='collar': a=ss(686,714,z)*.6 if nm.startswith('neckfr') else 0*z; L('Neck',a); L('UpperChest',1-a)
    elif g=='cape':
        if nm.startswith('hood'): L('UpperChest',1)
        else:
            X=np.zeros_like(W_); t.spineW(np.maximum(z,600),X)
            for m,s in ((1,'Left'),(-1,'Right')): k=x*m>=0; T=np.zeros_like(W_); a=.72*ss(34,92,x*m)*(1-ss(672,694,z)); T+=X*(1-a)[:,None]; T[:,:]=T; W_[k]=T[k]; W_[k,t.bi[s+'UpperArm']]+=a[k]
    elif g=='tail':
        s='L' if x.mean()>0 else 'R'; far=np.abs(x).max()>67 or z.min()<610; t.chainW(V,S('CapeHB'+s) if far else S('CapeHBN'+'01'[s=='R']),W_)
    elif g=='temple': t.chainW(V,S('CapeHF'+('L' if x.mean()>0 else 'R')),W_)
    elif g.startswith('arm') and nm.startswith(('sleeve','cuff')):
        m=-1 if '-' in g else 1; s='Left' if m>0 else 'Right'; Sh,E,Hm=np.array([m*60,2,660.]),np.array([m*87,4,540.]),np.array([m*124,3,434.]); d=U(E-Sh); e=U(Hm-E); a=ss(-16,16,(V-E)@U(d+e)) if nm.startswith('sleeve') else np.ones(len(V)); c=ss(-22,20,(V-Sh)@d); k=ss(18,95,(V-E)@e)*a*(.75 if nm.startswith('cuff') else 1)
        L(s+'UpperArm',(1-a)*c); L(s+'Shoulder',(1-a)*(1-c)); L('Sleeve%s_0'%s[0],k); L(s+'LowerArm',a-k)
    elif g.startswith('short'): h=ss(425,490,z); s='Left' if '-' not in g else 'Right'; L('Hips',h); L(s+'UpperLeg',1-h)
    elif g.startswith('arm') and not nm.startswith(('hand','finger','sleeve','cuff','fore')): L(('Left' if g[-2]!='-' else 'Right')+'LowerArm',1)
    elif g.startswith('leg') and nm.startswith(('btail','bloop','bstrap','buckle','prong','bstar','bcuff')): L(('Left' if g[-2]!='-' else 'Right')+'LowerLeg',1)
    else: return False
    return True
def specs(game=False):
    S=B.specs(); S['hair']={'tex':O+'hair.png','mul':'#a391ad','th':.02}
    for k,m in dict(top='#b8adc7',und='#ffffff',crown='#b3a8c7',loop='#a88094',tail='#a88094',band='#b38c9e',lens='#ffffff').items(): S['h_'+k]={'tex':O+'h_h%s.png'%k,'mul':m,'th':-.05}
    S.update(h_gold={'base':'#e9a243','shade':'#b5813f'},h_brown={'base':'#6b4630','shade':'#4a3024'},h_red={'base':'#b8384a','shade':'#7c2438'}); return S
