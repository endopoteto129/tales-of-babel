# ソナ：rig.py と test_body.py に渡す設定（部品、関節、揺れる布、重み、材質）
import os, sys
import numpy as np, hairs, face, wear
KH=1/1.80; HO=np.array([0,-13,824.]); SC=0.00172; NAME='sona'; HAND=wear.HAND; THIN=('sk_','under','frill','hribbon')
SZ={'hairl1':(1024,512),'hairl2':(1024,512),'tightx':(500,1000),'jk':(2048,1024),'face':(1024,1024),'hair':(1024,512),'collar':(1000,250),'collarin':(1000,250),'shirt':(1024,1024),'sleeve1':(700,700),'sleeve-1':(700,700),'sk_f':(640,640),'sk_b':(640,640)}
Z=dict(head=(800,824,0.3),spine=(642,684,726),knee=(292,362),hip=(560,596),ankle=(62,92),toe=(30,58,40,70),collar=(796,822))
KIT=dict(cx=43,cz=90,up=[(22,86.5),(26.2,94),(33,99.6),(41,101.8),(50,101.4),(58,98.8),(64,95.2)],lo=[(64,95.2),(60.5,86.5),(53,80.2),(44,77.6),(34.5,78.2),(27,81.4),(22,86.5)],
  shut=[(23,87.5),(30,82.6),(38,80),(47,80),(56,83),(64.5,89.5)],happy=[(23,81.5),(29,89),(37,94),(46,94.4),(55,90.6),(64,83)],hurt=[(24,89.5),(35,86.6),(47,84.4),(64,83)],hurt2=[(27,78),(38,81.6),(50,84),(61,83.5)],
  brow=[(20,111.5),(31,115.4),(42,116.6),(54,114.8),(66,109.6)],bw=2.,browc='#54434a',bfade=(17,25),ink='#1c1016',wine='#6a2a34',rim='#b8564e',crease='#a0604e',crk=.55,
  red=((24.5,84,4.5,.6),(62,91.5,5.,.45)),tip=[(67,94.6),(73.5,99.8)],wd=(.7,2.4,3.8,4.8,4.2),drop=(3.4,4.2,3.2,1.8,.6),low=.5,
  tuft=dict(open=((78,1.2,(10.,4.6),5.8,.16),(71,1.6,(9.,8.),5.2,.18),(61,1.6,(5.6,7.2),3.6,.15)),shut=((78,0,(8.,.2),3.8,-.14),(69,0,(6.6,-4.2),3.4,-.14)),happy=((78,0,(8.2,-1.),3.8,.12),(70,0,(7.8,3.2),3.4,.14))),
  iris=dict(dark='#07343e',mid='#138a94',light='#56dcd2',glow='#d2fff2',pup='#041c24'),iris_at=(40.5,90,11.6,14.4))   # 目：切れ長で目尻のまつげが太く長い（設定画の寸法）
FACE=dict(id='sona',skin='#fdd6ba',rest=[[(0,48),(0,72),(8,72),(8,48)],[(0,12),(0,48),(26,48),(20,14)]],soft=[((52,64,18,10),'#ff9c88',.42),((0,62,8,5),'#f3a892',.35),((43,108,24,8),'#f2a692',.24),((43,72,24,6),'#f4a692',.18),((0,28,9,3),'#ea9c88',.4),((0,2,40,10),'#f0b098',.33)],kit=KIT)   # 顔の絵：肌の色、口と鼻のある範囲、ぼかして重ねる赤み
KINDS={'lash':2.7,'hairl1':.5,'hairl2':.5}
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def sheet(path): import eyekit; eyekit.face(path,FACE,path[:-len('_faces.png')])
def parts():
    face.draw('/tmp/face_s.png'); hairs.tex('/tmp/hair_s.png'); H=hairs.build(KIT)
    for p in H: p.v=p.v*KH+HO; p.ol*=0.8; p.grp='head'
    P=H+wear.build()
    for p in P:
        if p.name=='shirt':   # 上着の下に隠れるシャツは消す（動いたときの突き抜け防止）
            th=np.abs(np.arctan2(p.v[:,0],p.v[:,1])); z=p.v[:,2]; e=np.array([wear.thx(wear.jack,k,43) for k in z]); hid=(th>e+0.2)&(z>696)&(z<(774+22*np.clip((th-e-.35)/.3,0,1))); p.f=[q for q in p.f if not hid[list(q)].all()]
    return P
def base(out,Hinv,to):
    """土台の顔（VRoidの見本、CC0）を頭に合わせ、目・肌の絵と一緒に書き出す"""
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import nface; nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
def joints():
    J={'Root':(0,0,0),'Hips':(0,-2,595),'Spine':(0,-2,640),'Chest':(0,-2,682),'UpperChest':(0,-6,724),'Neck':(0,-9,796),'Head':(0,-12,830)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*16,-10,772),s+'UpperArm':(m*70,-20,766),s+'LowerArm':(m*124,-28,655),s+'UpperLeg':(m*36,0,578),s+'LowerLeg':(m*58,-3,328),s+'Foot':(m*79,-14,74),s+'Toes':(m*85,42,18)})
    return J
def chains(P):
    CH=[]
    for m,s in ((1,'L'),(-1,'R')):
        for i,th in enumerate((0.35,1.15,1.95,2.8)): CH.append(('Skirt%s%d'%(s,i),('Left' if m>0 else 'Right')+'UpperLeg' if i<2 else 'Hips',[(lambda x,y:(m*x,y,z))(*wear.skirt(th,(634-z)/122)) for z in (628,585,537,486)]))
    r=[p for p in P if p.name=='hribbon']
    for i,p in enumerate(r): q=p.v.reshape(14,6,3).mean(1); CH.append(('CapeH%d'%i,'Head',[q[k] for k in (0,4,9,13)])); p.ch='CapeH%d'%i
    return CH
def weight(p,W,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; sk=[c for c in t.CH if c[0].startswith('Skirt')]
    def sh(V,W):
        for m,s in ((1,'Left'),(-1,'Right')):
            k=(V[:,0]*m>=0); T=np.zeros_like(W); t.shoulderW(V,T,s,0.5*ss(50,82,V[:,0]*m)*ss(700,745,V[:,2])); W[k]=T[k]
    if p.name=='hribbon': t.chainW(V,[c for c in t.CH if c[0]==p.ch],W)
    elif g=='shirt': t.spineW(z,W)
    elif g in ('jacket','harness'): sh(V,W)
    elif g=='skirt' or p.name.startswith('belt2'): t.chainW(V,sk,W)
    elif g=='belts': L('Hips',1)
    elif g=='pouch': t.chainW(np.tile(p.ctr,(len(V),1)),sk,W)
    elif g=='thigh': L('LeftUpperLeg' if x.mean()>0 else 'RightUpperLeg',1)
    else: return False
    return True
def specs(game=False):
    S={**wear.specs(),**hairs.SPEC}
    if game:   # char_toon は髪を暗めに出すので、灰茶の髪はその分明るくしておく
        from PIL import Image
        up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.24)) for i in (1,3,5)); Image.open('/tmp/hair_s.png').point(lambda v:min(255,round(v*1.24))).save('/tmp/hair_g.png')
        for m_,c_ in (('hairl1',(.88,.84,.88)),('hairl2',(.74,.68,.75))): Image.merge('RGB',[q.point(lambda v,g=g:round(v*g)) for q,g in zip(Image.open('/tmp/hair_g.png').convert('RGB').split(),c_)]).save('/tmp/%s_s.png'%m_); S[m_]=dict(S[m_],tex='/tmp/%s_s.png'%m_)
        S['hair']=dict(S['hair'],tex='/tmp/hair_g.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairsh','hairdark')})
    return S
