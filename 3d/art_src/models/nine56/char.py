# ナイン：rig.py と test.py に渡す設定
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); sys.path+=[p for p in (_d+'/../ren56',_d+'/../sona56') if p not in sys.path]
import numpy as np, nhead, nwear, face
KINDS={'hair':.68,'hairlow':.68,'napeg':.68,'haircap':.68,'lash':2.7}; KH=.51; HO=np.array([0,-12,675.]); SC=0.00170; NAME='nine'; HAND=nwear.HAND; THIN=('sk_','bow','frneck','sailor')
SZ={'face':(1024,1024),'hair':(1024,512),'haircap':(1024,512),'sk_over':(2400,600),'sk_under':(1000,250),'sk_frill':(1000,125),'vest':(700,525),'sailor':(800,400),'blouse':(700,700)}
Z=dict(head=(656,676,.3),spine=(530,565,600),knee=(228,292),hip=(400,440),ankle=(38,66),toe=(18,46,30,56),collar=(648,672))
FACE=dict(id='nine',skin='#fedccb',rest=[[(0,54),(0,66.5),(5,66.5),(5,54)],[(0,14),(0,54),(24,54),(20,16)]],
  kit=dict(up=[(22.5,83.5),(27,91),(33.5,96.6),(42.5,99),(52,97.6),(59.5,93.6),(65,88)],lo=[(65,88),(61,79.5),(54,74),(45,72),(35,73.2),(27,77.4),(22.5,83.5)],wd=(.8,2.6,4.8,6.4,5.6),tip=[(68,87),(74,92.5)],ink='#34141a',wine='#9a3a3c',crk=.8),soft=[((52,68,22,14),'#ff8f86',.58),((48,68,36,24),'#fdaea0',.42),((60,97,15,9),'#c8605a',.42),((40,102,24,6),'#d8786a',.30),((58,73,14,5),'#e0706a',.38),((0,65,9,6),'#f7ae94',.40),((43,108,24,8),'#f3a894',.28),((43,72,24,6),'#f6a892',.22),((0,29.5,9,3),'#ee9f88',.42),((0,2,40,10),'#f3b49c',.35)])   # 顔の絵：肌の色、口と鼻のある範囲、ぼかして重ねる赤み
def sheet(path): sys.path.append(os.path.dirname(_d)); import eyekit; eyekit.face(path,FACE,path[:-len('_faces.png')])
def parts():
    nhead.setup(); face.draw('/tmp/ni_face.png',*face.FACES[0]); nhead.tex('/tmp/ni_hair.png'); H=nhead.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=1.1
    return H+nwear.build()
def base(out,Hinv,to):
    """土台の顔（VRoidの見本、CC0）をナインの頭に合わせ、目・肌の絵と一緒に書き出す"""
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import nface; nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
def joints():
    J={'Root':(0,0,0),'Hips':(0,0,470),'Spine':(0,0,525),'Chest':(0,0,565),'UpperChest':(0,-2,600),'Neck':(0,-4,650),'Head':(0,-6,676)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*14,-4,638),s+'UpperArm':(m*56,-3,636),s+'LowerArm':(m*106,-6,562),s+'UpperLeg':(m*36,2,425),s+'LowerLeg':(m*61,-8,262),s+'Foot':(m*74,-20,50),s+'Toes':(m*78,32,14)})
    return J
def chains(P):
    CH=[]; b=lambda q:tuple(np.array(q,float)*KH+HO)
    for m,s in ((1,'L'),(-1,'R')):
        for i,th in enumerate((.3,.8,1.35,2.0,2.8)): CH.append(('Skirt%s%d'%(s,i),('Left' if m>0 else 'Right')+'UpperLeg' if i<3 else 'Hips',[(lambda x,y:(m*x,y,z))(*nwear.sk(th,z)) for z in (524,478,430,384)]))
        # 結び目から山なりに出る所までは頭に留め、垂れ始める所から先だけを揺らす（横へ出た骨は重さで垂れ下がり、房の形が崩れる）
        for nm,l in (('A',((172,-118,212),(205,-138,130),(205,-140,40),(215,-140,-40))),('B',((150,-150,212),(165,-190,120),(162,-200,30),(172,-190,-80)))): CH.append(('CapeH%s%s'%(nm,s),'Head',[b((m*x,y,z)) for x,y,z in l]))
    return CH
def weight(p,W,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; S=lambda k:[c for c in t.CH if c[0].startswith(k)]
    if g.startswith('tail'): q='R' if '-1' in g else 'L'; sel=S('CapeHA'+q)+S('CapeHB'+q); n=len(getattr(p,'path',())); t.chainW(V,sel,W,DT=t.lockDT(p.path,getattr(p,'tw',np.repeat(np.arange(n)/max(n-1,1),5)),sel) if n and len(V)==n*5 else None)
    elif g=='top':
        if p.name.removesuffix('_in') in('blouse','vest','sailor'):   # 裏地も表と同じ骨に付ける
            for m,s in ((1,'Left'),(-1,'Right')): k=(x*m>=0); T=np.zeros_like(W); t.shoulderW(V,T,s,.35*ss(38,56,x*m)*ss(605,635,z)); W[k]=T[k]
        else: t.spineW(np.maximum(z,620),W)
    elif g=='skirt': t.chainW(V,S('Skirt'),W)
    elif g=='pouch': t.chainW(np.tile(p.ctr,(len(V),1)),S('SkirtL'),W)
    elif g=='belts':
        if p.name.startswith('bow'): t.chainW(V,S('SkirtL4')+S('SkirtR4'),W)
        else: L('Hips',.4); L('Spine',.6)
    else: return False
    return True
def specs(game=False):
    S={**nwear.specs(),**nhead.SPEC}
    if game:
        from PIL import Image
        k=(1.06,.985,.96); up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.35)) for i in (1,3,5)); im=Image.open('/tmp/ni_hair.png').split(); Image.merge('RGB',[q.point(lambda v,g=g:min(255,round(v*g))) for q,g in zip(im,k)]).save('/tmp/ni_hairg.png')
        im=Image.open('/tmp/ni_cap.png').split(); Image.merge('RGB',[q.point(lambda v,g=g:min(255,round(v*g))) for q,g in zip(im,k)]).save('/tmp/ni_capg.png'); S['haircap']=dict(S['haircap'],tex='/tmp/ni_capg.png')
        S['hair']=dict(S['hair'],tex='/tmp/ni_hairg.png'); S['napeg']=dict(S['napeg'],tex='/tmp/ni_hairnp.png'); im=Image.open('/tmp/ni_hairg.png').split(); Image.merge('RGB',[q.point(lambda v,g=g:round(v*g)) for q,g in zip(im,(.90,.77,.66))]).save('/tmp/ni_hairlow.png'); Image.merge('RGB',[q.point(lambda v,g=g:round(v*g)) for q,g in zip(im,(.80,.70,.62))]).save('/tmp/ni_hairnp.png'); S['hairlow']=dict(S['hairlow'],tex='/tmp/ni_hairlow.png')   # 前髪の下の段は一段暗く、重なりを見せる
        S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairdark','hairline')})
    return S
