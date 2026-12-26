# ジョン：rig.py と test_body.py に渡す設定
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); sys.path+=[p for p in (_d+'/../ren56',_d+'/../sona56') if p not in sys.path]
import numpy as np, jhead, jwear
KINDS={'hair':.62}; KH=1/2.85; HO=np.array([0,6,767.]); SC=0.00216; NAME='john'; HAND=jwear.HAND; THIN=('red_',)
SZ={'face':(1024,1024),'hair':(1024,512),'vest':(1600,800),'shirt':(700,700),'collar':(900,225),'collarin':(900,225),'pants1':(800,800),'pants-1':(800,800),'plate1':(700,525),'plate-1':(700,525),'red_a':(800,800),'red_b':(700,700),'boot':(500,500),'foot':(400,800)}
Z=dict(head=(752,772,.3),spine=(540,598,655),knee=(212,280),hip=(455,498),ankle=(48,80),toe=(22,52,40,70),collar=(740,768))
FACE=dict(ring=.55,grow=3,wsat=36,lid_k=.3,id='john',skin='#fcc795',hue=60,at=(38,116),w=26,h=20,eyes=[[(6,100),(6,164),(70,164),(70,100)]],rest=[[(0,62),(0,132),(18,132),(18,62)],[(0,14),(0,68),(38,68),(32,16)]],soft=[((46,76,20,12),'#ee9c74',.32),((72,96,16,44),'#e4926c',.35)])   # 絵で描いた顔：肌の色、瞳の色相、目の位置、部品がある範囲、ぼかして重ねる赤み
def sheet(path):
    sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import drawnface
    drawnface.sheet(path,FACE) if drawnface.has(FACE['id']) else jhead.sheet(path)
def parts():
    jhead.draw('/tmp/jo_face.png'); jhead.tex('/tmp/jo_hair.png'); H=jhead.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=.8
    return H+jwear.build()
def specs(game=False):
    S={**jwear.specs(),**jhead.SPEC}
    if game:   # char_toon は髪を暗めに出すので、その分だけ明るくしておく
        from PIL import Image
        k=(1.08,1.16,1.34); up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.35)) for i in (1,3,5)); im=Image.open('/tmp/jo_hair.png').split(); Image.merge('RGB',[q.point(lambda v,g=g:min(255,round(v*g))) for q,g in zip(im,k)]).save('/tmp/jo_hairg.png')
        S['hair']=dict(S['hair'],tex='/tmp/jo_hairg.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairdark','hairline')})
    return S
def joints():
    J={'Root':(0,0,0),'Hips':(0,-4,495),'Spine':(0,-4,545),'Chest':(0,-5,600),'UpperChest':(0,-6,655),'Neck':(0,-8,738),'Head':(0,-6,774)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*22,-7,712),s+'UpperArm':(m*88,-8,706),s+'LowerArm':(m*143,-12,603),s+'UpperLeg':(m*42,-4,478),s+'LowerLeg':(m*76,-12,242),s+'Foot':(m*83,-18,58),s+'Toes':(m*99,42,18)})
    return J
def chains(P):
    return [('SkirtR0','RightUpperLeg',[(-44,62,512),(-68,64,440),(-90,60,370),(-104,56,310)]),('SkirtR1','RightUpperLeg',[(-84,10,512),(-112,8,420),(-136,4,330),(-156,-6,230)]),('SkirtR3','RightUpperLeg',[(-68,44,512),(-98,42,430),(-122,38,345),(-140,30,262)]),('SkirtR4','RightUpperLeg',[(-70,-30,512),(-98,-42,430),(-112,-52,345),(-118,-58,268)]),('SkirtR2','Hips',[(-50,-58,512),(-66,-78,440),(-78,-90,370),(-70,-92,315)]),
            ('SkirtL0','LeftUpperLeg',[(74,30,520),(86,34,485),(94,36,450)]),('SkirtL1','Hips',[(60,-50,520),(66,-62,480),(70,-68,440)])]
def weight(p,W,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; S=lambda k:[c for c in t.CH if c[0].startswith(k)]
    if g=='vest' and not p.name.startswith('collar'):
        for m,s in ((1,'Left'),(-1,'Right')): k=(x*m>=0); T=np.zeros_like(W); t.shoulderW(V,T,s,.4*ss(56,86,x*m)*ss(655,705,z)); W[k]=T[k]
    elif g in('vest','torso'): t.spineW(z,W)
    elif g=='red': t.chainW(V,S('SkirtL') if p.name.startswith('flapl') else S('SkirtR'),W)
    elif g in('belts','pouch'): L('Hips',1)
    elif g.startswith('pauld'): s='Right' if '-1' in g else 'Left'; L(s+'Shoulder',.88); L(s+'UpperArm',.12)
    else: return False
    return True
