# テイルズオブハンドのシエラ：rig.py(3d/art_src/models/ren56) に渡す設定。骨格と顔の土台はバベルのソナ、髪は shead.py、服は swear.py
# 使い方: cd 3d/art_src/models/ren56 && python3 rig.py <out.glb> ../../../../hand/art_src/models/sierra
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); _a=os.path.abspath(_d+'/../../../../3d/art_src/models/sona56'); sys.path+=[p for p in (_a,_a+'/../ren56',_a+'/..') if p not in sys.path]
import importlib.util as iu, numpy as np
_s=iu.spec_from_file_location('sona_char',_a+'/char.py'); SC_=iu.module_from_spec(_s); _s.loader.exec_module(SC_)
import face, shead, swear
KH,HO=SC_.KH,SC_.HO; SC=0.00174; NAME='sierra'; HAND=swear.HAND; THIN=('coat_','lin_','capelet','hribbon','tail'); KINDS={'lash':2.7,'hair':.68,'hairsh':.68,'hairl1':.5,'hairl2':.5}; Z=dict(SC_.Z); KIT=SC_.KIT; FACE=SC_.FACE
SZ={'face':(1024,1024),'hair':(1024,512),'hairl1':(16,16),'hairl2':(16,16),'jk':(1200,600),'capelet':(1400,620),'coat_l':(1100,1100),'coat_r':(1100,1100),'collar':(900,225),'collarin':(900,225),'shirt':(800,800),'sleeve1':(500,500),'sleeve-1':(500,500),'pants':(400,800),'lin':(400,400),'cuffn':(500,200),'boottop':(400,160)}
sheet=SC_.sheet; joints=SC_.joints
def parts():
    face.draw('/tmp/face_s.png'); shead.tex(None); H=shead.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=.8; p.grp='head'; p.mat='hair' if p.mat in('hairl1','hairl2') else p.mat
    return H+swear.build()
def specs(game=False):
    return {**shead.SPEC,**swear.specs()}
def base(out,Hinv,to):
    import nface; C=nface.CFG; C['brow']='#a08a80'; C['brow_shape']=[(18,115,1.6),(28,117,2.8),(42,117.5,2.8),(54,115,2.),(66,109.5,.6)]; C['iris']=dict(dark='#0b3b40',mid='#1f8f8c',light='#6fd8cc',glow='#dcfff4',pup='#06222a'); nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
def chains(P):
    CH=[]
    for m,s in ((1,'L'),(-1,'R')):
        for i,th in enumerate((.55,1.2,1.95,2.8)): CH.append(('Skirt%s%d'%(s,i),('Left' if m>0 else 'Right')+'UpperLeg' if i<1 else 'Hips',[(lambda x,y:(m*x,y,z))(*swear.CS(th,z,2)) for z in (630,520,410,300,180)]))
    for i,p in enumerate([p for p in P if p.name=='hribbon']): q=p.v.reshape(14,6,3).mean(1); CH.append(('CapeH%d'%i,'Head',[q[k] for k in (0,4,9,13)])); p.ch='CapeH%d'%i
    return CH
def weight(p,W,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; sk=[c for c in t.CH if c[0].startswith('Skirt')]
    def sh(a):
        for m,s in ((1,'Left'),(-1,'Right')): k=(x*m>=0); T=np.zeros_like(W); t.shoulderW(V,T,s,a(x*m)); W[k]=T[k]
    if p.name=='hribbon': t.chainW(V,[c for c in t.CH if c[0]==p.ch],W)
    elif g=='shirt' or p.name=='sling': t.spineW(z,W)
    elif g=='jacket': sh(lambda q:.5*ss(50,82,q)*ss(700,745,z))
    elif g=='capelet': sh(lambda q:.60*ss(46,105,q)*(1-.5*ss(785,803,z)))
    elif g=='coat' : t.chainW(V,sk,W)
    elif g=='belts': L('Hips',1)
    elif g=='satchel': L('Hips',1)
    else: return False
    return True
