# 確認用。引数なし=設定画の3方向と並べる / face=顔5つの重ね / angles=斜め / zoom / video 0〜3=一周のコマ
import sys,os; import face,hair,view as V,numpy as np; from PIL import Image
C=os.path.dirname(os.path.abspath(__file__))+'/../../concept/'; o='/tmp/rg/s%d'%os.getpid(); HT=o+'_hair.png'; hair.texture(HT); P=face.shape(); face.paint(P,face.CFG,o); HR=hair.scene(HT); NK=hair.neck(o+'_neck.png')
JL=hair.ink([P['skin'],NK],views=(('j',hair.QS,hair.MS),('jm',hair.QS,hair.MS)))
S=lambda y,e={}:face.scene(P,o,e,y)+[NK]+hair.posed(HR,e)
if 'video' in sys.argv:
    os.makedirs('/tmp/rg/f',exist_ok=True)
    for i in range(int(sys.argv[-1]),200,4): y=i*1.8; V.Scene(S(y)).shot(y,0,(0,-15,120),400,(1080,1080),light=V.follow(y)).save('/tmp/rg/f/%03d.png'%i)
elif 'face' in sys.argv:
    import lay; lay.BOX.update(grin=('03_raiga.png',(1375,110,210)),shout=('03_raiga.png',(1375,385,220)),blush=('03_raiga.png',(1378,625,220))); lay.lay(lambda y,e:S(y,e),'/tmp/rg/lay.jpg',['grin','shout','blush'],1000)
elif 'angles' in sys.argv:
    W=Image.new('RGB',(3200,1600)); [W.paste(V.Scene(S(y)).shot(y,p,(0,-15,120),420,(800,800),light=V.follow(y)),(i%4*800,i//4*800)) for i,(y,p) in enumerate(((-30,0),(-60,0),(35,0),(65,0),(-30,25),(30,-20),(110,0),(150,10)))]; W.save('/tmp/rg/angles.jpg',quality=92)
elif 'back' in sys.argv: W=Image.new('RGB',(2700,900)); [W.paste(V.Scene(S(y)).shot(y,0,(0,-20,130),330,(900,900),light=V.follow(y)),(i*900,0)) for i,y in enumerate((180,140,-135))]; W.save('/tmp/rg/back.jpg',quality=92)
elif 'zoom' in sys.argv: W=Image.new('RGB',(2700,900)); [W.paste(V.Scene(S(y)).shot(y,0,(0,30,90),190,(900,900),light=V.follow(y)),(i*900,0)) for i,y in enumerate((0,-45,30))]; W.save('/tmp/rg/zoom.jpg',quality=92)
else:
    import lay; s=Image.open(C+'03_raiga.png').convert('RGB'); n=1000; W=Image.new("RGB",(n*3,n*3)); QB=np.array([180.,0,0,1/2.1,980,139.])
    for i,(q,(bx,by,h)) in enumerate(((hair.QF,(275,78,150)),(hair.QS,(612,78,150)),(QB,(980,78,150)))):
        y,p,r,k,tx,ty=q; rt,up=lay.basis(y,p); im=s.transform((n,n),Image.EXTENT,(bx-h/2,by-h/2,bx+h/2,by+h/2),3); c,sn=np.cos(np.radians(r)),np.sin(np.radians(r)); dx,dy=bx-tx,by-ty; u=(dx*c+dy*sn)/k; w=-(-dx*sn+dy*c)/k; N=int(n*1.3)
        m=V.Scene(S(y)).shot(y,p,tuple(rt*u+up*w),h/k*1.3,(N,N),light=V.follow(y)).rotate(-r,3,fillcolor=(255,240,222)).crop(((N-n)//2,)*2+((N+n)//2,)*2); W.paste(im,(i*n,0)); W.paste(m,(i*n,n)); W.paste(Image.blend(im,m,.5),(i*n,2*n))
    W.save('/tmp/rg/match.jpg',quality=92)
