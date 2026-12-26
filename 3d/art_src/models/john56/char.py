# ジョン：rig.py と test_body.py に渡す設定
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); sys.path+=[p for p in (_d+'/../ren56',_d+'/../sona56') if p not in sys.path]
import numpy as np, jhead, jwear
KINDS={'hair':.62,'lash':2.7}; KH=1/2.85; HO=np.array([0,6,767.]); SC=0.00216; NAME='john'; HAND=jwear.HAND; THIN=('red_',)
SZ={'face':(1024,1024),'hair':(1024,512),'vest':(1600,800),'shirt':(700,700),'collar':(900,225),'collarin':(900,225),'pants1':(800,800),'pants-1':(800,800),'plate1':(700,525),'plate-1':(700,525),'red_a':(800,800),'red_b':(700,700),'boot':(500,500),'foot':(400,800)}
Z=dict(head=(752,772,.3),spine=(540,598,655),knee=(212,280),hip=(455,498),ankle=(48,80),toe=(22,52,40,70),collar=(740,768))
KIT=dict(top=155,cx=36,cz=119,up=[(17.5,117.2),(22.5,121.4),(29,124.2),(36.5,125.4),(44.5,125.4),(52,124.4),(58.5,122.4)],lo=[(58.5,122.4),(53.5,116.8),(46.5,114.2),(38.5,112.9),(30,113.2),(22.5,115.2),(17.5,117.2)],
  shut=[(18.5,117),(25,113.6),(32.5,112),(41,112),(49.5,114.2),(59,118.6)],happy=[(18.5,113.5),(25,118.6),(32.5,121.6),(41,121.6),(49.5,119),(59,113.5)],hurt=[(19.5,119.5),(30,117.4),(42,116),(59,115.4)],hurt2=[(21.5,111),(32,113.4),(44.5,114.8),(56,115)],
  brow=[(8.5,127.4),(20,131.8),(34,137),(52,142.6),(68,138.6)],bw=6.6,bfade=(7,9),bshape=(.55,.95,1.0,.9,.05),browc='#33201c',bmove=dict(shut=(1.5,-1.5),angry=(-1.5,1.),hurt=(1.5,-5.),happy=(4.5,-4.5),wide=(5.5,-2.)),
  ink='#1a0f12',wine='#4a2420',rim='#94503c',white='#fdf7f2',crease='#8a4a36',crk=.35,red=((21,116.5,3.5,.35),(56.5,119.5,4.,.3)),tip=[(61,122.6),(66,124.6)],wd=(1.2,2.4,3.0,3.3,2.8),drop=(1.6,1.8,1.2,.6,.2),low=0.,
  tuft=dict(open=((78,.8,(6.2,1.4),3.2,.1),),shut=((78,0,(5.,.4),2.4,-.1),),happy=((78,0,(5.,-1.4),2.4,.1),)),
  iris=dict(dark='#0f2e1a',mid='#2f8048',light='#8fd06c',glow='#e2ffb4',pup='#07140c'),iris_at=(36.5,119.4,8.6,9.6))   # 目：細く切れ長、太い直線の眉（設定画の寸法）
FACE=dict(id='john',skin='#fcc795',rest=[[(0,62),(0,124),(16,120),(18,62)],[(0,14),(0,68),(38,68),(32,16)]],rest3=[[(0,62),(0,98),(15,98),(18,62)],[(0,14),(0,68),(38,68),(32,16)]],soft=[((46,78,20,12),'#ee9c74',.24),((0,76,9,6),'#e8946c',.25),((38,137,24,7),'#e39a72',.16),((0,2,46,10),'#e6a67e',.3)],kit=KIT)   # 顔の絵：肌の色、鼻と口のある範囲、ぼかして重ねる赤み
sys.path.append(os.path.dirname(_d)); jhead.KIT=KIT
def sheet(path): import eyekit; eyekit.face(path,FACE,path[:-len('_faces.png')])
def parts():
    jhead.draw('/tmp/jo_face.png'); jhead.tex('/tmp/jo_hair.png'); H=jhead.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=.8
    return H+jwear.build()
def specs(game=False):
    S={**jwear.specs(),**jhead.SPEC}
    if game:   # char_toon は髪を暗めに出すので、その分だけ明るくしておく
        from PIL import Image
        k=(1.06,1.0,.98); up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.35)) for i in (1,3,5)); im=Image.open('/tmp/jo_hair.png').split(); Image.merge('RGB',[q.point(lambda v,g=g:min(255,round(v*g))) for q,g in zip(im,k)]).save('/tmp/jo_hairg.png')
        S['hair']=dict(S['hair'],tex='/tmp/jo_hairg.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairdark','hairline')})
    return S
def base(out,Hinv,to):
    """土台の顔（VRoidの見本、CC0）を頭に合わせ、目・肌の絵と一緒に書き出す"""
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import nface; nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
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
