# 確認用の画像と一周動画。設定画と並べる
import view as V,face,hair,sys,subprocess,os; from PIL import Image
o='/tmp/r2/s%d'%os.getpid(); H=o+'_hair.png'; hair.texture(H); P=face.shape(); face.paint(P,face.CFG,o); S=V.Scene(face.scene(P,o)+[hair.neck()]+hair.scene(H))
if 'video' in sys.argv:
    os.makedirs('/tmp/r2/f',exist_ok=True)
    for i in range(int(sys.argv[-1]),240,3): S.shot(i*1.5,0,(0,0,140),350,(1080,1080)).save('/tmp/r2/f/%03d.png'%i)
else:
    R=(800,800); W=Image.new('RGB',(2400,1600)); B=(('front',(0,140,330)),('side',(-60,140,330)),('back',(0,140,330)))
    for i,(v,b) in enumerate(B):
        a=V.sheet(v,b,R); a=a.rotate(-4.6,Image.BICUBIC,center=(400,400+140*800/330),fillcolor=(255,240,222)) if i==0 else a; W.paste(a,(i*800,0)); W.paste(S.shot(**V.cam(v,b),res=R),(i*800,800))
    W.save('/tmp/r2/pair.jpg',quality=92); W=Image.new('RGB',(2400,1600)); [W.paste(S.shot(y,p,(0,0,140),330,R),((i%3)*800,(i//3)*800)) for i,(y,p) in enumerate(((35,0),(-35,0),(75,0),(145,0),(20,30),(25,-20)))]; W.save('/tmp/r2/six.jpg',quality=92)
