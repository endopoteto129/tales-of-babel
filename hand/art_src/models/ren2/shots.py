# 確認用。shots.py=設定画・模型・重ねた差の3段、shots.py angles=斜め、shots.py video 0〜3=一周動画のコマ（4つ同時に動かす）
import view as V,face,hair,match as M,sys,os,numpy as np; from PIL import Image,ImageDraw,ImageFont
o='/tmp/r2/s%d'%os.getpid(); H=o+'_hair.png'; hair.texture(H); P=face.shape(); face.paint(P,face.CFG,o); M.BYAW[0]=180+hair.BY
def S(y,p=0): hair.PITCH[0]=p; return face.scene(P,o,{},y)+[hair.neck(o+'_neck.png',y)]+hair.scene(H,y)
def F(n): import glob; return ImageFont.truetype([p for p in glob.glob('/usr/share/fonts/**/*.*t*',recursive=True) if 'CJK' in p or 'othic' in p][0],n)
if 'video' in sys.argv:
    os.makedirs('/tmp/r2/f',exist_ok=True)
    for i in range(int(sys.argv[-1]),200,4): y=i*1.8;  V.Scene(S(y)).shot(y,0,(0,0,140),360,(1080,1080),light=V.follow(y)).save('/tmp/r2/f/%03d.png'%i)
elif 'angles' in sys.argv:
    W=Image.new('RGB',(3200,1600)); [W.paste(V.Scene(S(y,p)).shot(y,p,(0,0,140),360,(800,800),light=V.follow(y)),(i%4*800,i//4*800)) for i,(y,p) in enumerate(((-30,0),(-60,0),(35,0),(65,0),(-30,25),(30,-20),(110,0),(180,0)))]; W.save('/tmp/r2/angles.jpg',quality=92)
else:
    W=Image.new('RGB',(3240,3012),(255,240,222)); d=ImageDraw.Draw(W); z=140-(np.arange(1080)-540)/3
    for i,(v,n) in enumerate((('front','正面'),('side','横'),('back','後ろ（設定画を左右反転）'))):
        y=M.cam(v)['yaw']; G=S(y); q,A,B,ov=M.over(G,v); ov[(z<8)[:,None]&(A>0)&(B==0)]=255; print(v,q); k=(0,40,1080,984)   # あご先まで。首から下はマフラーで隠れる
        for j,im in enumerate((M.art(v),V.Scene(G).shot(**M.cam(v),light=V.follow(y)),Image.fromarray(ov))): W.paste(im.crop(k),(i*1080,80+j*974))
        d.text((i*1080+540,40),n,fill=(50,30,30),font=F(48),anchor='mm')
    for j,n in enumerate(('設定画','3Dモデル','重ねた差　赤：設定画だけ　青：モデルだけ　橙・緑：線や塗りの違い')): d.text((24,100+j*974),n,fill=(50,30,30),font=F(40),stroke_width=4,stroke_fill=(255,255,255))
    W.save('/tmp/r2/match.jpg',quality=92)
