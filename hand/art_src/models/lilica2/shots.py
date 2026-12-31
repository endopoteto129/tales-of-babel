# 確認用。shots.py=設定画の3方向と並べる / face=顔4つの重ね / angles=斜め / video 0〜3=一周のコマ
import sys,os; import face,hair,hat,view as V,numpy as np; from PIL import Image
C=os.path.dirname(os.path.abspath(__file__))+'/../../concept/'; o='/tmp/l2/s%d'%os.getpid(); H=o+'_hair.png'; hair.texture(H); P=face.shape(); face.paint(P,face.CFG,o); hat.paint(o); hat.lens(o); HT=hat.scene(o); HR=hair.scene(H)
S=lambda y,p=0,h=True,e={}:face.scene(P,o,e,y)+[hair.neck(o+'_neck.png')]+HR+(HT if h else [])
if 'video' in sys.argv:
    os.makedirs('/tmp/l2/f',exist_ok=True)
    for i in range(int(sys.argv[-1]),200,4 if len(sys.argv)<4 else 20): y=i*1.8; V.Scene(S(y)).shot(y,0,(0,-40,20),960,(1080,1080),light=V.follow(y)).save('/tmp/l2/f/%03d.png'%i)
elif 'face' in sys.argv: import lay; lay.lay(lambda y,e:S(y,0,False,e),'/tmp/l2/lay.jpg')
elif 'faceh' in sys.argv: import lay; lay.lay(lambda y,e:S(y,0,True,e),'/tmp/l2/layh.jpg',['smug2','shock'],1000)
elif 'angles' in sys.argv:
    W=Image.new('RGB',(3200,1600)); [W.paste(V.Scene(S(y,p)).shot(y,p,(0,-30,100),640,(800,800),light=V.follow(y)),(i%4*800,i//4*800)) for i,(y,p) in enumerate(((-30,0),(-60,0),(35,0),(65,0),(-30,25),(30,-20),(110,0),(150,10)))]; W.save('/tmp/l2/angles.jpg',quality=92)
else:
    s=Image.open(C+'04_lilica_v2.png').convert('RGB'); n=900; h=900; W=Image.new('RGB',(n*3,n*2))
    for i,(x,z,y,cc) in enumerate(((250.5,216,0,(0,0,0)),(673,206,-90,(0,87,0)),(1000,206,180,(0,0,0)))):
        q=h/2/2; off=-60 if i==1 else 0; W.paste(s.transform((n,n),Image.EXTENT,(x+off-q,z-q,x+off+q,z+q),3,fillcolor=(255,240,222)),(i*n,0)); c=np.array(cc,float)+np.array([0,off*2 if i==1 else 0,0]); W.paste(V.Scene(S(y)).shot(y,0,tuple(c),h,(n,n),light=V.follow(y)),(i*n,n))
    W.save('/tmp/l2/match.jpg',quality=92)
if 'zoom' in sys.argv: W=Image.new('RGB',(2700,900)); [W.paste(V.Scene(S(y)).shot(y,0,(0,30,90),190,(900,900),light=V.follow(y)),(i*900,0)) for i,y in enumerate((0,-45,30))]; W.save('/tmp/l2/zoom.jpg',quality=92)
if 'side' in sys.argv: W=Image.new('RGB',(3000,1000)); [W.paste(V.Scene(S(y)).shot(y,0,(0,-190,-190) if abs(y)>20 else (0,0,-190),480,(1000,1000),light=V.follow(y)),(i*1000,0)) for i,y in enumerate((-90,90,-180))]; W.save('/tmp/l2/side.jpg',quality=92)
