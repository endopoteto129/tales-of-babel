# ソナ：rig.py と test_body.py に渡す設定（部品、関節、揺れる布、重み、材質）
import os, sys
import numpy as np, hairs, face, wear
KH=1/1.80; HO=np.array([0,-13,824.]); SC=0.00172; NAME='sona'; HAND=wear.HAND; THIN=('sk_','under','frill','hribbon')
SZ={'jk':(2048,1024),'face':(1024,1024),'hair':(1024,512),'collar':(1000,250),'collarin':(1000,250),'shirt':(1024,1024),'sleeve1':(700,700),'sleeve-1':(700,700),'sk_f':(640,640),'sk_b':(640,640)}
Z=dict(head=(800,824,0.3),spine=(642,684,726),knee=(292,362),hip=(560,596),ankle=(62,92),toe=(30,58,40,70),collar=(796,822))
FACE=dict(ring=.55,grow=3,wsat=36,lid_k=.3,id='sona',skin='#fdd6ba',hue=88,at=(42,92),w=26,h=20,eyes=[[(8,74),(8,146),(71,146),(70.5,100),(61,74)]],rest=[[(0,48),(0,72),(10,72),(10,48)],[(0,10),(0,48),(26,48),(20,12)]],soft=[((48,60,20,12),'#f7a48e',.42),((0,58,8,5),'#f3ac92',.45),((72,92,16,40),'#f0a48c',.35),((0,28,11,4),'#ecaa94',.45)])   # 絵で描いた顔：肌の色、瞳の色相、目の位置、部品がある範囲、ぼかして重ねる赤み
def sheet(path):
    sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import drawnface
    drawnface.sheet(path,FACE) if drawnface.has(FACE['id']) else face.sheet(path)
def parts():
    face.draw('/tmp/face_s.png'); hairs.tex('/tmp/hair_s.png'); H=hairs.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=0.8; p.grp='head'
    P=H+wear.build()
    for p in P:
        if p.name=='shirt':   # 上着の下に隠れるシャツは消す（動いたときの突き抜け防止）
            th=np.abs(np.arctan2(p.v[:,0],p.v[:,1])); z=p.v[:,2]; e=np.array([wear.thx(wear.jack,k,43) for k in z]); hid=(th>e+0.2)&(z>696)&(z<(774+22*np.clip((th-e-.35)/.3,0,1))); p.f=[q for q in p.f if not hid[list(q)].all()]
    return P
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
        S['hair']=dict(S['hair'],tex='/tmp/hair_g.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairsh','hairdark')})
    return S
