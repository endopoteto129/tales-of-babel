# テイルズオブハンドのブラム：rig.py(3d/art_src/models/ren56) に渡す設定。骨格と顔の土台はバベルのジョン、髪は bhead.py、服は bwear.py
# 使い方: cd 3d/art_src/models/ren56 && python3 rig.py <out.glb> ../../../../hand/art_src/models/bram
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); _a=os.path.abspath(_d+'/../../../../3d/art_src/models/john56'); sys.path+=[p for p in (_a+'/../ren56',_a+'/../sona56',_a,_a+'/..') if p not in sys.path]
import importlib.util as iu, numpy as np
_s=iu.spec_from_file_location('john_char',_a+'/char.py'); JC=iu.module_from_spec(_s); _s.loader.exec_module(JC)
import jhead, bhead, bwear
KINDS={'hair':.62,'lash':2.7}; KH,HO=JC.KH*1.13,JC.HO+np.array([0,-4,2.]); SC=0.00222; NAME='bram'; HAND=bwear.HAND; THIN=('redc','navc','grn','apron','towel','tail')
SZ={'face':(1024,1024),'hair':(1024,512),'shirt':(500,500),'collar':(800,200),'collarin':(800,200),'pants':(700,700),'plate1':(700,620),'plate-1':(700,620),'gorget':(1200,170),'tabf':(700,900),'tabb':(700,900),'grnf':(600,800),'grnb':(800,860),'apron':(1100,920),'navc':(500,560),'redc':(500,560),'boot':(500,500),'foot':(400,800),'vamb':(700,400),'lame':(700,200)}
Z=dict(JC.Z); KIT=JC.KIT
def sheet(path): import eyekit; eyekit.face(path,JC.FACE,path[:-len('_faces.png')])
def parts():
    jhead.draw('/tmp/br_face.png'); bhead.tex('/tmp/br_hair.png'); H=bhead.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=.8
    return H+bwear.build()
def specs(game=False):
    S={**bwear.specs(),**bhead.SPEC}
    if game:
        from PIL import Image
        up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.25)) for i in (1,3,5)); Image.open('/tmp/br_hair.png').point(lambda v:min(255,round(v*1.12))).save('/tmp/br_hairg.png'); S['hair']=dict(S['hair'],tex='/tmp/br_hairg.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairdark','hairline','hairsh')})
    return S
def base(out,Hinv,to):
    import nface; C=nface.CFG; C['brow']='#4a4048'; C['iris']=dict(dark='#3a2016',mid='#8a5a30',light='#d09a58',glow='#ffe2b0',pup='#1c0e0a'); C['skin']='#ffcfae'; C['brow_shape']=[(8,131,4.),(15,133.5,8.5),(32,138,9.4),(50,140,7.),(66,135.5,1.)]
    # 無精ひげ：あごと口のまわりをうすい灰茶で塗る
    C['paint']=C['paint']+[('#a8877c',.34,0,12,28,10),('#a8877c',.28,34,30,14,18),('#a8877c',.22,0,57,15,3.5)]
    nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
def joints():
    J=JC.joints(); S=bwear.SH
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*26,-7,716),s+'UpperArm':(m*S['S'][0],*S['S'][1:]),s+'LowerArm':(m*S['E'][0],*S['E'][1:])})
    return J
def chains(P):
    CH=[]
    for m,s in ((1,'L'),(-1,'R')):
        for i,th in enumerate((.32,1.05,1.85,2.75)): CH.append(('Skirt%s%d'%(s,i),('Left' if m>0 else 'Right')+'UpperLeg' if i<2 else 'Hips',[(lambda x,y:(m*x,y,z))(*bwear.SK(th,z,10)) for z in (535,450,350,240)]))
    return CH
def weight(p,W,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; S=[c for c in t.CH if c[0].startswith('Skirt')]
    if g=='vest':
        for m,s in ((1,'Left'),(-1,'Right')): k=(x*m>=0); T=np.zeros_like(W); t.shoulderW(V,T,s,.35*ss(64,96,x*m)*ss(655,705,z)); W[k]=T[k]
    elif g=='torso': 
        t.spineW(z,W)
    elif g=='cloth' or p.name=='tail': t.chainW(V,S,W)
    elif g=='belts': L('Hips',1)
    elif g.startswith('pauld'):
        s='Right' if '-1' in g else 'Left'
        if p.name.startswith('capl'): L(s+'UpperArm',.85); L(s+'Shoulder',.15)
        else: L(s+'Shoulder',.80); L(s+'UpperArm',.20)
    else: return False
    return True
