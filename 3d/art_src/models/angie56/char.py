# アンジー：rig.py と test_body.py に渡す設定（部品、関節、揺れる布と髪、重み、材質）
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); sys.path+=[p for p in (_d+'/../ren56',_d+'/../sona56',_d+'/../beast56') if p not in sys.path]
import numpy as np, ahair, face, awear
KH=1.25/2.146; HO=np.array([0,2,842.5]); SC=0.00172; NAME='angie'; HAND=awear.HAND; THIN=('coat_','ruf','redin','capelet','bowt')
SZ={'face':(1024,1024),'hair':(1024,512),'coat_lol':(900,900),'coat_lor':(900,900),'coat_upl':(800,800),'coat_upr':(800,800),'coat_back':(700,700),'capelet':(1400,700),'brim':(1600,400),'crown':(800,800),'bodice':(800,800),'collar':(700,176)}
Z=dict(head=(818,842,.3),spine=(655,690,732),knee=(288,358),hip=(560,596),ankle=(62,92),toe=(30,58,40,70),collar=(812,842))
FACE=dict(ring=.55,grow=3,wsat=36,lid_k=.3,id='angie',skin='#fdd6ba',hue=150,at=(42,94),w=26,h=20,eyes=[[(8,76),(8,146),(72,146),(71.3,103),(61,76)]],rest=[[(0,50),(0,74),(10,74),(10,50)],[(0,10),(0,50),(26,50),(20,12)]],soft=[((48,60,20,12),'#f7a094',.42),((0,60,8,5),'#f3ac92',.45),((72,92,16,40),'#f0a48c',.35),((0,28,11,4),'#ecaa94',.45)])   # 絵で描いた顔：肌の色、瞳の色相、目の位置、部品がある範囲、ぼかして重ねる赤み
def sheet(path):
    sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import drawnface
    drawnface.sheet(path,FACE) if drawnface.has(FACE['id']) else face.sheet(path)
def parts():
    ahair.setup(); face.draw('/tmp/ag_face.png',btilt=6,bup=-6,mouth='flat'); ahair.tex('/tmp/ag_hair.png'); H=ahair.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=.85
    return H+awear.build()
def specs(game=False):
    S={**awear.specs(),**ahair.SPEC}
    if game:   # char_toon は髪を暗めに出すので、その分だけ明るくしておく
        from PIL import Image
        up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.3)) for i in (1,3,5)); Image.open('/tmp/ag_hair.png').point(lambda v:min(255,round(v*1.3))).save('/tmp/ag_hairg.png')
        S['hair']=dict(S['hair'],tex='/tmp/ag_hairg.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairdark','hairline')})
    return S
def joints():
    J={'Root':(0,0,0),'Hips':(0,2,600),'Spine':(0,3,645),'Chest':(0,3,688),'UpperChest':(0,0,732),'Neck':(0,-2,808),'Head':(0,-4,846)}
    for m,s in ((1,'Left'),(-1,'Right')): J.update({s+'Shoulder':(m*16,-4,796),s+'UpperArm':(m*76,-4,794),s+'LowerArm':(m*131,-12,690),s+'UpperLeg':(m*36,4,580),s+'LowerLeg':(m*55,4,322),s+'Foot':(m*61,-6,78),s+'Toes':(m*64,44,18)})
    return J
def chains(P):
    CH=[]; b=lambda q:tuple(np.array(q,float)*KH+HO)
    for m,s in ((1,'L'),(-1,'R')):
        for i,l in enumerate(([(25,58,640),(30,62,590),(34,66,540),(38,70,490)],[(50,28,640),(85,35,560),(115,20,470),(150,-10,350)],[(56,-10,640),(115,-55,530),(170,-90,410),(215,-125,290)],[(25,-44,640),(50,-100,500),(70,-135,370),(85,-150,250)])):
            CH.append(('Skirt%s%d'%(s,i),('Left' if m>0 else 'Right')+'UpperLeg' if i<2 else 'Hips',[(m*x,y,z) for x,y,z in l]))
        CH.append(('CapeHF'+s,'Head',[b((m*x,y,z)) for x,y,z in ((122,34,20),(140,84,-80),(170,115,-190),(236,102,-310))]))
    for i,a in enumerate(np.radians((120,150,180,210,240))):
        CH.append(('CapeHB%d'%i,'Head',[b((np.sin(a)*r,-24+np.cos(a)*.8*r,z)) for r,z in ((118,20),(140,-90),(225,-210),(275,-320),(310,-415))]))
    CH.append(('CapeHT','Head',[b(q) for q in ((82,62,40),(84,88,-20),(86,112,-80),(86,122,-140),(86,122,-215))])); return CH
def weight(p,W,L,t):
    V=p.v; g=p.grp; x,y,z=V.T; ss=t.ss; S=lambda k:[c for c in t.CH if c[0].startswith(k)]
    if g=='long': t.chainW(V,S('CapeHF')+S('CapeHB') if y.max()>40 else S('CapeHB'),W)
    elif g=='braid': t.chainW(V,S('CapeHT'),W)
    elif g=='capelet':
        t.spineW(z,W)
        for m,s in ((1,'Left'),(-1,'Right')):
            k=x*m>=0; T=np.zeros_like(W); t.shoulderW(V,T,s,0.45*ss(50,115,x*m)*(1-ss(800,825,z))); W[k]=T[k]
    elif g in('coat','under') or p.name.startswith('beltx'): t.chainW(V,S('Skirt'),W)
    elif g=='belts': L('Hips',1)
    elif g=='book': t.chainW(np.tile(p.ctr,(len(V),1)),S('Skirt'),W)
    elif g=='thigh': L('RightUpperLeg',1)
    else: return False
    return True
