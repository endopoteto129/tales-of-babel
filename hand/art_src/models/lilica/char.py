# テイルズオブハンドのリリカ：バベルのアンジー(angie56)の形を使い、髪を紫に、眉と色を変える。
# 使い方: cd 3d/art_src/models/ren56 && python3 rig.py <out.glb> ../../../../hand/art_src/models/lilica
# 元: アンジー：rig.py と test_body.py に渡す設定（部品、関節、揺れる布と髪、重み、材質）
import os,sys; _d=os.path.dirname(os.path.abspath(__file__)); _a=os.path.abspath(_d+'/../../../../3d/art_src/models/angie56'); sys.path+=[p for p in (_a,_a+'/../ren56',_a+'/../sona56',_a+'/../beast56',_a+'/..') if p not in sys.path]
import numpy as np, ahair, face, awear
KH=1.25/2.146; HO=np.array([0,2,842.5]); SC=0.00172; NAME='lilica'; KINDS={'lash':2.7,'hairl':.5}; HAND=awear.HAND; THIN=('coat_','ruf','redin','capelet','bowt')
SZ={'rufin':(900,300),'face':(1024,1024),'hair':(1024,512),'hairl':(1024,512),'coat_lol':(900,900),'coat_lor':(900,900),'coat_upl':(800,800),'coat_upr':(800,800),'coat_back':(700,700),'capelet':(1400,700),'brim':(1600,400),'crown':(800,800),'bodice':(800,800),'collar':(700,176)}
Z=dict(head=(818,842,.3),spine=(655,690,732),knee=(288,358),hip=(560,596),ankle=(62,92),toe=(30,58,40,70),collar=(812,842))
KIT=dict(cx=43,cz=94,up=[(20.5,90.5),(25.5,96.6),(32.5,100.8),(41,102.9),(50,103.6),(58.5,103.),(65,101.4)],lo=[(65,101.4),(61,92.8),(53,86.8),(44,84.4),(34.5,84.6),(26.5,87.2),(20.5,90.5)],
  shut=[(21.5,91),(29,87),(38,85),(47,85.2),(56,88),(65,94.5)],happy=[(21.5,86.5),(28,93.4),(36.5,97.8),(46,98),(55.5,94.6),(65,88)],hurt=[(22,94),(34,91.4),(47,89.6),(65,89.4)],hurt2=[(26,84.4),(37,87.4),(50,89),(62,89)],
  brow=[(16,109.6),(28,113.8),(41,117.8),(54,121.2),(68,123.6)],bw=2.7,browc='#3e2258',bfade=(12,19),bshape=(.2,.85,1.05,.65,.05),bmove=dict(shut=(-.5,-1.5),angry=(-3.5,3.),hurt=(-1.,-5.5),happy=(1.5,-3.5),wide=(4.,-2.)),
  ink='#200e18',wine='#702438',rim='#b04a54',crease='#9c4a50',crk=.6,red=((23,88.4,4.5,.5),(63,97.5,5.,.4)),tip=[(68.5,101.6),(75,107.)],wd=(.8,2.5,3.7,4.8,4.4),drop=(2.2,2.8,2.,1.,.3),low=.6,
  tuft=dict(open=((78,1.2,(9.6,5.),5.8,.16),(71,1.6,(8.4,7.4),4.8,.18)),shut=((78,0,(8.,.4),3.6,-.14),(69,0,(6.4,-4.),3.2,-.14)),happy=((78,0,(8.,-1.),3.6,.12),(70,0,(7.4,3.),3.2,.14))),
  iris=dict(dark='#2e0c48',mid='#8c2ca4',light='#e07ae6',glow='#ffd8ff',pup='#1c062c'),iris_at=(40,93.8,11.,12.8))   # 目：つり目、切れ長、細い眉（設定画の寸法）
FACE=dict(id='angie',skin='#fdd6ba',rest=[[(0,50),(0,74),(8,74),(8,50)],[(0,12),(0,50),(26,50),(20,14)]],soft=[((52,66,18,10),'#ff968c',.34),((0,63,8,5),'#f3a892',.33),((43,110,24,8),'#f2a096',.24),((43,76,24,6),'#f4a098',.16),((0,29,9,3),'#e8909a',.45),((0,2,40,10),'#f0b098',.33)],kit=KIT)   # 顔の絵：肌の色、口と鼻のある範囲、ぼかして重ねる赤み
ahair.KIT=KIT; ahair.face.BROW='#4a2a6a'
def sheet(path): import eyekit; eyekit.face(path,FACE,path[:-len('_faces.png')])
def parts():
    ahair.setup(); face.draw('/tmp/ag_face.png',btilt=6,bup=-6,mouth='flat'); ahair.tex('/tmp/ag_hair.png'); H=ahair.build()
    for p in H: p.v=p.v*KH+HO; p.ol*=.85
    return H+awear.build()
def specs(game=False):
    S={**awear.specs(),**ahair.SPEC}
    if game:   # char_toon は髪を暗めに出すので、その分だけ明るくしておく
        from PIL import Image
        CR=[min(255,round(v*1.14*k)) for k in (.62,1.30,1.85) for v in range(256)]   # 紅の髪を紫へ（RGBごとの掛け率）
        up=lambda h:'#'+''.join('%02x'%min(255,round(int(h[i:i+2],16)*1.14*k)) for i,k in zip((1,3,5),(.62,1.30,1.85))); Image.open('/tmp/ag_hair.png').point(CR).save('/tmp/ag_hairg.png')
        Image.open('/tmp/ag_hairl.png').point(CR).save('/tmp/ag_hairlg.png'); S['hairl']=dict(S['hairl'],tex='/tmp/ag_hairlg.png')
        S['hair']=dict(S['hair'],tex='/tmp/ag_hairg.png'); S.update({k:dict(S[k],base=up(S[k]['base']),shade=up(S[k]['shade'])) for k in ('hairdark','hairline','hairsh')})
    return S
def base(out,Hinv,to):
    """土台の顔（VRoidの見本、CC0）を頭に合わせ、目・肌の絵と一緒に書き出す"""
    sys.path.insert(0,_a); import nface; nface.CFG['brow']='#3e2258'; nface.build(out,Hinv,lambda q:to(np.asarray(q)*KH+HO))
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
