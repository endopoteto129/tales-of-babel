# テイルズオブハンドのレン：rig.py(3d/art_src/models/ren56) に渡す設定。顔と髪の形はバベルのレン、服は hwear.py
# 使い方: cd 3d/art_src/models/ren56 && python3 rig.py <out.glb> ../../../../hand/art_src/models/ren
import os, sys
_d=os.path.dirname(os.path.abspath(__file__)); M3=os.path.abspath(_d+'/../../../../3d/art_src/models'); sys.path+=[p for p in (M3+'/ren56',M3) if p not in sys.path]
import numpy as np, head as H, hair, facetex, renhead, hwear as body
SC=0.00184; HAND=body.HAND; THIN=('scarf_f','scarf_b'); NAME='hren'; KINDS={'hairgold':.68,'lash':2.7}
SZ={'pants':(560,1120),'sleeve':(500,700),'coatup':(2048,1024),'scarfw':(1024,512),'scarff':(256,512),'scarfb':(256,1024),'face':(1024,1024),'hair':(1024,512),'hairgold':(1024,512)}
Z=dict(head=(792,812,0.3),spine=(638,678,716),knee=(290,360),hip=(575,605),ankle=(62,92),toe=(36,64,40,70),collar=(785,812))
KIT=dict(cx=41,cz=99,up=[(22,97.),(26.5,101.2),(33,104.2),(41,105.8),(50,106.4),(57.5,106.2),(63.5,104.8)],lo=[(63.5,104.8),(59,98.2),(52,93.8),(43.5,91.2),(34.5,91.4),(27,93.8),(22,97.)],
  shut=[(22.5,97),(29,93.6),(37,91.8),(46,91.8),(55,94.2),(64,99)],happy=[(22.5,93),(29,98.6),(37,102),(46,102),(55,99),(64,93)],hurt=[(23,99.5),(34,97.4),(47,96),(64,95.6)],hurt2=[(26,91),(37,93.4),(50,94.8),(61,95)],
  brow=[(12.5,105.4),(24,110.4),(37,115),(52,119.6),(68,123.4)],bw=4.6,bfade=(8,10),bshape=(.12,.85,1.0,.62,.05),browc='#241a20',bmove=dict(shut=(1.5,-1.5),angry=(-1.5,1.),hurt=(1.5,-5.5),happy=(3.5,-3.5),wide=(4.5,-1.5)),
  ink='#170d13',wine='#4a1a20',rim='#8a4038',white='#fdf6f4',crease='#8a4a3e',crk=.35,red=((24.5,96.5,4.,.4),(61.5,102.5,5.,.35)),tip=[(65.5,104.),(71.5,107.6)],wd=(1.3,2.7,3.4,3.9,3.4),drop=(1.6,2.,1.4,.6,.2),low=0.,
  tuft=dict(open=((78,1.0,(8.6,2.2),4.4,.12),(70,1.4,(7.6,4.6),3.8,.14)),shut=((78,0,(7.,.4),3.0,-.1),(68,0,(5.2,-2.4),2.6,-.1)),happy=((78,0,(6.6,-1.4),3.,.1),(70,0,(6.2,1.6),2.6,.12))),
  iris=dict(dark='#2a1408',mid='#8a4a1c',light='#d49048',glow='#ffe0a8',pup='#140a04'),iris_at=(41,99.6,10.,11.6))   # 目：切れ長、つり目、太い直線の眉（設定画の寸法）
FACE=dict(id='ren',skin='#fbd0ac',rest=[[(0,40),(0,92),(9,88),(14,40)],[(0,12),(0,54),(24,54),(20,14)]],soft=[((50,72,18,10),'#f0946f',.22),((0,66,8,6),'#ee9c7c',.28),((43,118,24,8),'#eea084',.18),((0,26,10,3),'#e59878',.35),((0,2,40,10),'#eba888',.3)],kit=KIT)   # 顔の絵：肌の色、鼻と口のある範囲、ぼかして重ねる赤み
def sheet(path): import eyekit; eyekit.face(path,FACE,path[:-len('_faces.png')])
def base(out,Hinv,to):
    """土台の顔（VRoidの見本、CC0）をレンの頭に合わせ、目・肌の絵と一緒に書き出す"""
    import nface; nface.CFG['iris']=KIT['iris']; nface.CFG['brow']='#3a2418'; nface.build(out,Hinv,lambda q:to(np.asarray(q)/2.23+[0,0,812.]))
def edge(z): return np.interp(z,[600,642,700,740,765,785],[0.36,0.44,0.52,0.52,0.50,0.62])
def hairtex(path):   # 設定画の明るい茶髪。金の筋はなし（同じ茶色）
    hair.cleantex(path,'#7a4c30','#4e2e1e','#24140c','#a06c44','#cf9c6c','#46281a',tipd=.5,vary=(1.,1.1,.93,1.05))
    hair.cleantex(path.replace('.png','g.png'),'#7a4c30','#4e2e1e','#24140c','#a06c44','#cf9c6c','#46281a',tipd=.5,vary=(1.05,1.,.95,1.08))
def parts():
    facetex.draw('/tmp/face.png'); hairtex('/tmp/hair.png'); H.LASHKIT=KIT; hp=renhead.head()+hair.build()
    for p in hp: p.v=p.v/2.23+np.array([0,0,812.]); p.ol*=0.72; p.grp='head'
    P=hp+body.build()
    for p in P:
        if p.name=='shirt':   # コートの下に隠れるシャツは消す（動いたときの突き抜け防止）
            th=np.abs(np.arctan2(p.v[:,0],p.v[:,1]+3)); hid=(th>edge(p.v[:,2])+0.16)&(p.v[:,2]>630)&(p.v[:,2]<772); p.f=[q for q in p.f if not hid[list(q)].all()]
        if p.name.endswith('_in') or (p.name=='brooch_b' and p.v[:,1].mean()<0): p.ol=0.0
    return P
def joints():
    J={'Root':(0,0,0),'Hips':(0,-3,600),'Spine':(0,-3,635),'Chest':(0,-4,675),'UpperChest':(0,-5,715),'Neck':(0,-8,785),'Head':(0,-10,818)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*18,-6,757),s+'UpperArm':(m*76,-6,752),s+'LowerArm':(m*131,-10,618),s+'UpperLeg':(m*29,-3,585),s+'LowerLeg':(m*52,3,325),s+'Foot':(m*67,0,72),s+'Toes':(m*75,50,20)})
    return J
def chains(P):   # 揺れる布の鎖：マフラーの2本の房
    cp={p.name:p for p in P}; CH=[]
    for nm,part,us,par in (('CapeB','scarf_b',(0.5,),'UpperChest'),('CapeF','scarf_f',(0.5,),'UpperChest')):
        g=cp[part].grid; n=g.shape[0]
        for i,u in enumerate(us): CH.append(('%s%d'%(nm,i),par,[g[round(v*(n-1)),round(u*(g.shape[1]-1))] for v in ((0.12,0.35,0.6,0.8,1) if nm=='CapeB' else (0.1,0.5,1))]))
    return CH
def weight(p,W,L,t):   # 服ごとの重み。t = rig.py の道具（ss, spineW, chainW, shoulderW, CH）
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss
    if g=='coat':
        for m,s in ((1,'Left'),(-1,'Right')):
            k=(x*m>=0); T=np.zeros_like(W); t.shoulderW(V,T,s,0.55*ss(58,92,x*m)*ss(685,735,z)); W[k]=T[k]
    elif g=='belts': L('Hips',1)
    elif g=='scarf':
        if p.name.startswith('scarf_b'): t.chainW(V,[c for c in t.CH if c[0].startswith('CapeB')],W)
        elif p.name.startswith('scarf_f'): t.chainW(V,[c for c in t.CH if c[0].startswith('CapeF')],W)
        else: L('UpperChest',0.6); L('Neck',0.4)
    else: return False
    return True
class Cap:   # body.mats の定義をそのまま読み取る
    def toon(s,n,spec,l): return spec
def specs(game=False):
    S=body.mats(Cap(),None); S['lash']={'base':'#1c1016','shade':'#1c1016','th':-.35}; S['neckd']={'base':'#dc9e88','shade':'#cf907c'}; S['face']={'tex':'/tmp/face.png','mul':'#dea493','th':-0.05}; S['hair']={'tex':'/tmp/hair.png','mul':'#e6d4cc','th':0.12}
    S['hairgold']={'tex':'/tmp/hairg.png','mul':'#e6d4cc','th':0.12}; S['hairdark']={'base':'#3a2216','shade':'#3a2216'}; S['hairline']={'base':'#24140c','shade':'#1c0f08'}; return S
