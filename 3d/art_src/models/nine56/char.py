# ナイン：rig.py と test.py に渡す設定
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); sys.path+=[p for p in (_d+'/../ren56',_d+'/../sona56') if p not in sys.path]
import numpy as np, nhead, nwear, face
KINDS={'hair':.68,'haircap':.68}; KH=.51; HO=np.array([0,-12,675.]); SC=0.00170; NAME='nine'; HAND=nwear.HAND; THIN=('sk_','bow','frneck','sailor')
SZ={'face':(1024,1024),'hair':(1024,512),'haircap':(1024,512),'sk_over':(2400,600),'sk_under':(1000,250),'sk_frill':(1000,125),'vest':(700,525),'sailor':(800,400),'blouse':(700,700)}
Z=dict(head=(656,676,.3),spine=(530,565,600),knee=(228,292),hip=(400,440),ankle=(38,66),toe=(18,46,30,56),collar=(648,672))
FACE=dict(id='nine',skin='#fdd6ba',hue=105,eye=.84,at=(43,88),r=(38,50),w=30,h=26,eyes=[[(8,66),(8,162),(75,162),(74,90),(70,66)]],rest=[[(0,54),(0,78),(10,78),(10,54)],[(0,12),(0,56),(26,56),(22,14)]],soft=[((50,62,19,12),'#fba48c',.5),((0,64,8,6),'#f7ae94',.5),((1.5,69,2.6,2.2),'#fffaf2',.95),((74,96,16,40),'#f3a894',.35),((0,30,11,4),'#f0ac94',.45)])   # 絵で描いた顔：肌の色、瞳の色相、目の位置、部品がある範囲、ぼかして重ねる赤み
def sheet(path): sys.path.append(os.path.dirname(_d)); import drawnface; drawnface.sheet(path,FACE)
def parts():
    nhead.setup(); face.draw('/tmp/ni_face.png',*face.FACES[0]); nhead.tex('/tmp/ni_hair.png'); H=nhead.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=1.1
    return H+nwear.build()
def joints():
    J={'Root':(0,0,0),'Hips':(0,0,470),'Spine':(0,0,525),'Chest':(0,0,565),'UpperChest':(0,-2,600),'Neck':(0,-4,650),'Head':(0,-6,676)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*14,-4,638),s+'UpperArm':(m*56,-3,636),s+'LowerArm':(m*106,-6,562),s+'UpperLeg':(m*36,2,425),s+'LowerLeg':(m*61,-8,262),s+'Foot':(m*74,-20,50),s+'Toes':(m*78,32,14)})
    return J
def chains(P):
    CH=[]; b=lambda q:tuple(np.array(q,float)*KH+HO)
    for m,s in ((1,'L'),(-1,'R')):
        for i,th in enumerate((.3,.8,1.35,2.0,2.8)): CH.append(('Skirt%s%d'%(s,i),('Left' if m>0 else 'Right')+'UpperLeg' if i<3 else 'Hips',[(lambda x,y:(m*x,y,z))(*nwear.sk(th,z)) for z in (524,478,430,384)]))
        for nm,l in (('A',((104,-66,200),(156,-130,232),(216,-178,140),(196,-178,30),(200,-176,-80))),('B',((104,-72,196),(146,-146,226),(196,-200,130),(170,-180,20),(182,-192,-84)))): CH.append(('CapeH%s%s'%(nm,s),'Head',[b((m*x,y,z)) for x,y,z in l]))
    return CH
def weight(p,W,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; S=lambda k:[c for c in t.CH if c[0].startswith(k)]
    if g.startswith('tail'): q='R' if '-1' in g else 'L'; t.chainW(V,S('CapeHA'+q)+S('CapeHB'+q),W)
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
        k=(1.06,1.05,1.0); up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.35)) for i in (1,3,5)); im=Image.open('/tmp/ni_hair.png').split(); Image.merge('RGB',[q.point(lambda v,g=g:min(255,round(v*g))) for q,g in zip(im,k)]).save('/tmp/ni_hairg.png')
        im=Image.open('/tmp/ni_cap.png').split(); Image.merge('RGB',[q.point(lambda v,g=g:min(255,round(v*g))) for q,g in zip(im,k)]).save('/tmp/ni_capg.png'); S['haircap']=dict(S['haircap'],tex='/tmp/ni_capg.png')
        S['hair']=dict(S['hair'],tex='/tmp/ni_hairg.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairdark','hairline')})
    return S
