# リリカの顔。作り方は ren2/face.py と同じで、寸法と色だけを concept/04_lilica.png から測った値に替える
# 横顔は全身の横向き(1画素=2.0)、正面の幅は「詠唱」の顔(ほぼ真正面)から。あご先 z=0
import os,sys; _h=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[_h+'/../ren2']
import importlib.util as _u; _s=_u.spec_from_file_location('face_core',_h+'/../ren2/face.py'); F=_u.module_from_spec(_s); _s.loader.exec_module(F)
import eyes as Y
while _h in sys.path: sys.path.remove(_h)
sys.path.append(_h+'/../ren2'); sys.path.insert(0,_h)   # hair などは、このフォルダのものを先に読む
F.WID=[(-3,1),(0,6),(4,13.5),(8,20.5),(12,27.5),(16,34),(20,40),(24,45.5),(28,50),(32,54),(36,57),(44,61.5),(52,64.5),(60,66.5),(80,70),(97,73),(115,73),(140,70)]
F.EDGE=[(-3,-9),(0,0),(2,1.5),(5,2.6),(9,3.8),(13,5),(19,7.4),(25,10.2),(31,13.3),(35,14.6),(37.5,14.8),(40,18),(44,20.2),(50,21.2),(56,22.8),(62,26.2),(67,29.6),(70.5,30.8),(73,28.6),(77,22.6),(81,17),(85,13),(89,10.8),(95,10.2),(105,10.6),(127,10.6),(145,8.2),(170,-2)]
F.PRO=[(z,y-F.LINE) for z,y in F.EDGE]; F.UND=[(35,10.),(45,8.),(55,5.6),(65,3.3),(75,1.),(83,-.3),(87,.4)]; F.TIP=70.5; F.NOSE=68
Y.BOX=(8.,82.,66.,128.); Y.XR=(21,70); Y.MID=(44,96); Y.GRID=(3,84); Y.RAD=31.; Y.SHUT=(45,83.5); Y.ARCH=(45,98)
Y.LASH=[(20.5,95.5,.6),(23.5,100.5,3.),(30,106.,5.6),(37,110.,7.2),(45,112.8,8.2),(54,113.6,9.),(62,111.8,9.8),(67.6,107.2,9.),(70.6,101.6,6.2),(69.8,95.6,3.4),(67.4,89.4,.4)]   # 正面の設定画の、つり上がった目
Y.FLICK=[[(62,111,5.),(68,111.,5.6),(73.5,113.6,3.6),(78,118.5,.4)],[(66,104.4,5.),(70,104.6,4.6),(74,106.2,3.),(77.5,109,.4)]]; Y.BOX=(8.,82.,66.,128.)
Y.OPEN=[(22.3,95.5),(23.6,89.6),(27.5,82.8),(33.5,79),(41,77.4),(49,77.9),(57,80.6),(63.4,85.8),(68,93),(69,100.4),(66.4,106.2),(61,110.2),(54,111.8),(45,111.4),(37,108.8),(30,105.),(25,100.6)]
Y.LOP=[(21,97),(23.6,90),(27.5,82.8),(33.5,79),(41,77.4),(49,77.9),(57,80.6),(63.4,85.8),(69.6,95)]
Y.FOLD=[(24,110.5,.5),(31,115.,1.1),(39,118.6,1.3),(48,121.,1.1),(57,121.4,.4)]; Y.LID=dict(smug=(.35,1.,1.35),shock=(lambda a:0*a-2.2,-1.,1.)); Y.IRIS=(43.5,94.2,12.8,17.); Y.HI=(-3.6,7.6,3.5,4.2)
Y.CORE=[(20,92),(22,102),(31,111),(43,115.5),(55,114),(66,105),(71,94),(65,84),(52,77),(40,75),(27,79)]
Y.COL=dict(base='#8a4892',lo='#dd8ac8',glow='#fbb6e2',up='#4a2456',pup='#26102f',rim='#34153c',lash='#170d14',fold='#b0644c',shade='#bfa6c4')
F.SMALL=dict(shock=(.70,.88),smug=(.82,.9))
CFG=dict(F.CFG,id='lilica',local=[((0,37),(24,12),(.76,1.),('skin','mouth'))],eye=(43.,96.),skin='#ffd9b4',keep=[(0,41,.01,.01)],brow='#3c1d40',brow_shape=[(19,121.5,1.4),(29,127.5,2.3),(41,133.6,2.4),(53,138.2,2.),(64,139.4,.8)],
  paint=[('#f7a07a',.2,49,63,20,11),('#f0a080',.16,44,114,24,7),('#d9876a',.16,0,33.5,7,2.2)])
def shape(c=CFG,fit=True):
    P=F.shape(c); f=_h+'/face_fit.npz'
    if fit and os.path.exists(f):   # 設定画の顔6枚の輪郭へ合わせた、頬と口のわきとあごの直し（fit.py が求める）
        from fit import move; C=F.np.load(f)['C']; fn=lambda p:move(p,C)
        H=P.pop('hole'); F.K.warp(P,fn); F.K.warp(H,fn); P['hole']=H
        def ear(p): q=p.copy(); w=(F.ss(62,74,F.np.abs(p[:,0]))*F.ss(26,10,p[:,1])); q[:,1]-=8*w; q[:,2]+=((p[:,2]-54)*.82+54-p[:,2])*w; return q   # 耳は横の設定画に合わせ、小さく、低く、後ろへ（絵を描く元の面は動かさない）
        H=P.pop('hole'); F.K.warp(P,ear); P['hole']=H; s=P['skin']; n=F.B.nrm(s['v'],s['f']); a,b,h=c['ball']; e=F.np.stack([s['v'][:,0]/a**2,(s['v'][:,1]+10)/b**2,(s['v'][:,2]-95)/h**2],1); e/=F.np.linalg.norm(e,axis=1,keepdims=True); k=c['round']; n=n*(1-k)+e*k; w=F.ss(34,16,s['v'][:,2])*F.ss(30,55,s['v'][:,1])*F.ss(40,22,F.np.abs(s['v'][:,0])); n[:,2]+=1.1*w; n[:,1]+=.5*w; s['n']=n   # あご先に影の帯を出さない（設定画と同じ）
    import mouth,expr; mouth.build(P,expr.SPECS); P['hole']['own_mouth']=True
    return P
def paint(P,c,o):
    F.paint(P,c,o); import mouth,expr; mouth.brows(P,expr.SPECS,c['brow_shape']); mouth.fx(P,o,slash=1.,marks=expr.MARKS)
scene=F.scene; CHIN=F.CHIN; LINE=F.LINE
if __name__=='__main__':
    import view as V; from PIL import Image; o='/tmp/l2/fc'; P=shape(); paint(P,CFG,o); W=Image.new('RGB',(2400,1200))
    for i,(y,p) in enumerate(((0,0),(-90,0),(-40,8),(-15,-8),(40,0),(-65,0),(0,20),(20,-20))): W.paste(V.Scene(scene(P,o,{},y)).shot(y,p,(0,20,85),230,(600,600),light=V.follow(y)),(i%4*600,i//4*600))
    W.save('/tmp/l2/face.jpg',quality=92)
